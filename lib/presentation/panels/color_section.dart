import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/attribute_session_provider.dart';
import '../../application/providers/recent_colors_provider.dart';
import '../../domain/construction/geo_object.dart';
import '../../domain/tools/attribute_session.dart';
import 'color_picker.dart';

/// The six hues the inspector offers, as (name, ARGB). Kept to the value
/// from before there were shades: they are in people's documents.
const paletteHues = <(String, int)>[
  ('Red', 0xFFE53935),
  ('Orange', 0xFFFB8C00),
  ('Green', 0xFF43A047),
  ('Blue', 0xFF1E88E5),
  ('Purple', 0xFF8E24AA),
  ('Gray', 0xFF616161),
];

/// The rows of the palette, lightest first: how each is called, and how
/// far its lightness goes from the hue's own towards white (above 0) or
/// black (below 0).
const _shades = <(String, double)>[
  ('Lighter', 0.65),
  ('Light', 0.35),
  ('', 0),
  ('Dark', -0.3),
  ('Darker', -0.55),
];

/// Every swatch, row by row, as (tooltip, ARGB).
final List<(String, int)> palette = [
  for (final (shade, towards) in _shades)
    for (final (name, argb) in paletteHues)
      (
        shade.isEmpty ? name : '$shade ${name.toLowerCase()}',
        _shaded(argb, towards),
      ),
];

int _shaded(int argb, double towards) {
  if (towards == 0) {
    return argb;
  }
  final hsl = HSLColor.fromColor(Color(argb));
  final lightness = towards > 0
      ? hsl.lightness + (1 - hsl.lightness) * towards
      : hsl.lightness * (1 + towards);
  return hsl.withLightness(lightness).toColor().toARGB32();
}

/// The selection's colour: Auto, the palette, the recent custom colours,
/// and a picker behind the Custom button (intent 008).
///
/// Auto is null — inherit the theme's colour, the one choice that adapts
/// to light and dark. A swatch is ringed only when the whole selection
/// has exactly its colour, and Custom when that colour is no swatch.
class ColorSection extends ConsumerStatefulWidget {
  const ColorSection({
    required ValueKey<String> super.key,
    required this.objects,
    required this.onPick,
    this.fadeWhileStyling = false,
  });

  final List<GeoObject> objects;

  /// A swatch was tapped: one command.
  final ValueChanged<int?> onPick;

  /// Whether the swatches fade while the picker is dragged; see
  /// `AttributesInspector.fadeWhileStyling`.
  final bool fadeWhileStyling;

  @override
  ConsumerState<ColorSection> createState() => _ColorSectionState();
}

class _ColorSectionState extends ConsumerState<ColorSection>
    with AutomaticKeepAliveClientMixin {
  static const double _cell = 36;
  static const double _dot = 28;

  bool _open = false;
  final _pickerKey = GlobalKey();

  /// The panel's list drops rows scrolled out of view; an open picker
  /// stays open.
  @override
  bool get wantKeepAlive => _open;

  /// The recent colours when the picker was opened for this selection.
  List<int> _recentsAtOpening = const [];

  AttributeSession? _session;
  int? _picked;

  /// Held for [dispose], where `ref` is no longer usable.
  AttributeSessionNotifier? _opened;

  List<String> get _ids => [for (final object in widget.objects) object.id];

  @override
  void didUpdateWidget(ColorSection old) {
    super.didUpdateWidget(old);
    if (!listEquals([for (final o in old.objects) o.id], _ids)) {
      _recentsAtOpening = ref.read(recentColorsProvider);
    }
  }

  @override
  void dispose() {
    final session = _session;
    final opened = _opened;
    if (session != null && opened != null) {
      scheduleMicrotask(() => opened.cancel(session));
    }
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _open = !_open;
      _recentsAtOpening = ref.read(recentColorsProvider);
    });
    updateKeepAlive();
    if (_open) {
      // It opens under the swatches, on a phone partly below the fold.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final picker = _pickerKey.currentContext;
        if (picker != null) {
          unawaited(
            Scrollable.ensureVisible(
              picker,
              duration: const Duration(milliseconds: 200),
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            ),
          );
        }
      });
    }
  }

  void _start() {
    _picked = null;
    final sessions = ref.read(attributeSessionProvider.notifier);
    _opened = sessions;
    _session = sessions.begin(widget.key!, _ids);
  }

  void _preview(int argb) {
    final session = _session;
    if (session == null) {
      return;
    }
    _picked = argb;
    ref
        .read(attributeSessionProvider.notifier)
        .update(
          session,
          (_, attributes) => attributes.copyWith(colorArgb: argb),
        );
  }

  void _end() {
    final session = _session;
    final picked = _picked;
    _session = null;
    if (session == null ||
        !ref.read(attributeSessionProvider.notifier).end(session)) {
      return;
    }
    if (picked != null && !palette.any((swatch) => swatch.$2 == picked)) {
      ref
          .read(recentColorsProvider.notifier)
          .record(picked, base: _recentsAtOpening);
    }
  }

  void _cancel() {
    final session = _session;
    _session = null;
    if (session != null) {
      ref.read(attributeSessionProvider.notifier).cancel(session);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = {
      for (final object in widget.objects) object.attributes.colorArgb,
    };
    final uniform = colors.length == 1;
    final current = widget.objects.first.attributes.colorArgb;
    final custom =
        uniform &&
        current != null &&
        !palette.any((swatch) => swatch.$2 == current);
    final recents = ref.watch(recentColorsProvider);
    final dragging =
        widget.fadeWhileStyling &&
        ref.watch(attributeSessionProvider) == widget.key;

    Widget swatch(String name, int? argb) => _Swatch(
      tooltip: name,
      color: Color(argb ?? scheme.primary.toARGB32()),
      ringed: uniform && argb == current,
      icon: argb == null ? Icons.format_color_reset : null,
      iconColor: scheme.onPrimary,
      onTap: () => widget.onPick(argb),
    );

    final swatches = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Color', style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Row(
          children: [
            swatch('Auto', null),
            _Swatch(
              tooltip: _open ? 'Close the color picker' : 'Custom color',
              color: custom ? Color(current) : scheme.surfaceContainerHighest,
              ringed: custom,
              icon: _open ? Icons.expand_less : Icons.colorize,
              iconColor: custom
                  ? (ThemeData.estimateBrightnessForColor(Color(current)) ==
                            Brightness.dark
                        ? Colors.white
                        : Colors.black)
                  : scheme.onSurface,
              onTap: _toggle,
            ),
          ],
        ),
        SizedBox(
          width: _cell * paletteHues.length,
          child: Wrap(
            children: [for (final (name, argb) in palette) swatch(name, argb)],
          ),
        ),
        if (recents.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Recent', style: theme.textTheme.bodySmall),
          Wrap(
            children: [
              for (final argb in recents) swatch('#${hexOf(argb)}', argb),
            ],
          ),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: dragging ? 0 : 1,
          child: swatches,
        ),
        if (_open)
          ColoredBox(
            key: _pickerKey,
            color: dragging ? scheme.surfaceContainerLow : Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ColorPicker(
                argb: current ?? scheme.primary.toARGB32(),
                onStart: _start,
                onChanged: _preview,
                onEnd: _end,
                onCancel: _cancel,
              ),
            ),
          ),
      ],
    );
  }
}

/// One tappable dot. Its whole cell takes the tap.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.tooltip,
    required this.color,
    required this.ringed,
    required this.onTap,
    this.icon,
    this.iconColor,
  });

  final String tooltip;
  final Color color;
  final bool ringed;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: _ColorSectionState._cell,
          child: Center(
            child: Container(
              width: _ColorSectionState._dot,
              height: _ColorSectionState._dot,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(
                  color: ringed ? scheme.onSurface : scheme.outlineVariant,
                  width: ringed ? 3 : 1,
                ),
              ),
              child: icon == null
                  ? null
                  : Icon(icon, size: 16, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}
