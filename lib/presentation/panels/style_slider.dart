import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/attribute_session_provider.dart';
import '../../domain/construction/geo_object.dart';
import '../../domain/construction/object_attributes.dart';
import '../../domain/tools/attribute_session.dart';

/// The numbers a [StyleSlider] offers: from [min] to [max] in steps of
/// [step], and, with an [offLabel], "off" below [min].
///
/// The steps are finer than the eye reads. They exist so that two
/// objects can be given the same value. A [StyleRange.count] is the
/// exception: its steps are the values, and the track marks each one.
class StyleRange {
  const StyleRange({
    required this.min,
    required this.max,
    required this.step,
    this.unit = 'px',
    this.offLabel,
  }) : isCount = false;

  /// Whole numbers from [min] to [max], each a stop on the track.
  const StyleRange.count({required this.min, required this.max, this.offLabel})
    : step = 1,
      unit = '',
      isCount = true;

  final double min;
  final double max;
  final double step;
  final String unit;

  /// What the far left is called, or null when the style has no off.
  final String? offLabel;

  /// Whether the values are counted and not measured.
  final bool isCount;

  /// Where the track starts: with an off, some room below [min], so that
  /// off is a stretch to slide into and not a single pixel. A count's off
  /// is a stop like the others, one step below [min].
  double get trackMin => offLabel == null
      ? min
      : isCount
      ? min - step
      : min - (max - min) * 0.08;

  /// The number of gaps between a count's stops; null for a measure, whose
  /// track is unmarked.
  int? get divisions => isCount ? ((max - trackMin) / step).round() : null;

  /// Where the thumb stands for [value], null being off. A stored value
  /// outside the range stands at the nearest end.
  double positionOf(double? value) =>
      value == null ? trackMin : value.clamp(min, max);

  /// The value at a thumb [position]; null is off.
  double? valueAt(double position) {
    if (offLabel != null && position < (trackMin + min) / 2) {
      return null;
    }
    // Through text, so 23 steps of 0.1 are 2.3 and not 2.3000000000000003.
    final snapped = (position / step).round() * step;
    return double.parse(snapped.clamp(min, max).toStringAsFixed(2));
  }

  /// The value one step [up] or down from [value]; off is the step below
  /// [min].
  double? stepFrom(double? value, {required bool up}) {
    if (value == null) {
      return up ? min : null;
    }
    if (!up && value <= min && offLabel != null) {
      return null;
    }
    return valueAt((value + (up ? step : -step)).clamp(min, max));
  }

  /// [value] as the row shows it.
  String format(double? value) {
    if (value == null) {
      return offLabel ?? '';
    }
    final digits = value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return unit.isEmpty ? digits : '$digits $unit';
  }
}

/// One size or count over (a slice of) the selection, as a labelled
/// slider with its number (intent 008).
///
/// The figure follows the thumb, and one slide is one command: the
/// gesture runs in an `AttributeSession`. The session opens on the first
/// real movement and not on touch-down, because a `Slider` reports a
/// touch-down as a change to the value it already has — which, over a
/// mixed selection or a stored value off the range, is a change.
///
/// A tap on the track does nothing, since a scroll of the panel may begin
/// there.
class StyleSlider extends ConsumerStatefulWidget {
  const StyleSlider({
    required ValueKey<String> super.key,
    required this.label,
    required this.range,
    required this.objects,
    required this.read,
    required this.write,
  });

  final String label;
  final StyleRange range;
  final List<GeoObject> objects;

  /// The value an object has, null being off.
  final double? Function(GeoObject object) read;

  /// The attributes an object gets for a value.
  final ObjectAttributes Function(
    GeoObject object,
    ObjectAttributes attributes,
    double? value,
  )
  write;

  @override
  ConsumerState<StyleSlider> createState() => _StyleSliderState();
}

class _StyleSliderState extends ConsumerState<StyleSlider> {
  AttributeSessionNotifier get _sessions =>
      ref.read(attributeSessionProvider.notifier);

  /// The thumb position the interaction began at; null when none has.
  double? _startedAt;

  /// Whether a finger or a button is down on the slider. Without one, a
  /// change is an arrow key or an accessibility action.
  bool _pointerDown = false;

  AttributeSession? _session;

  /// Held for [dispose], where `ref` is no longer usable.
  AttributeSessionNotifier? _opened;

  void _start(double position) {
    _startedAt = position;
    _session = null;
  }

  void _change(double position) {
    final startedAt = _startedAt;
    if (startedAt == null) {
      return;
    }
    // The start value comes back through the slider's own 0-to-1 scale,
    // so it is the same number only to rounding.
    final still =
        (position - startedAt).abs() <
        1e-6 * (widget.range.max - widget.range.trackMin);
    if (_session == null && still) {
      return;
    }
    // An arrow key's own increment is a twentieth of the track; here it
    // is one step.
    final value = !_pointerDown
        ? widget.range.stepFrom(
            widget.read(widget.objects.first),
            up: position > startedAt,
          )
        : widget.range.valueAt(position);
    final session = _session ??= (_opened = _sessions).begin(widget.key!, [
      for (final object in widget.objects) object.id,
    ]);
    _sessions.update(
      session,
      (object, attributes) => widget.write(object, attributes, value),
    );
  }

  void _end() {
    final session = _session;
    _startedAt = null;
    _session = null;
    if (session != null) {
      _sessions.end(session);
    }
  }

  @override
  void dispose() {
    // The panel closed under the finger. Not now: providers must not
    // change while the tree is being taken down.
    final session = _session;
    final opened = _opened;
    if (session != null && opened != null) {
      scheduleMicrotask(() => opened.cancel(session));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final range = widget.range;
    final values = {for (final object in widget.objects) widget.read(object)};
    final value = widget.read(widget.objects.first);
    final text = values.length == 1 ? range.format(value) : 'Mixed';
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(widget.label, style: theme.textTheme.bodyMedium),
            ),
            Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Listener(
          onPointerDown: (_) => _pointerDown = true,
          onPointerUp: (_) => _pointerDown = false,
          onPointerCancel: (_) => _pointerDown = false,
          child: SliderTheme(
            // The stock stops are a pixel wide and all but invisible.
            data: SliderTheme.of(context).copyWith(
              tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 3),
              activeTickMarkColor: theme.colorScheme.primary,
              inactiveTickMarkColor: theme.colorScheme.onSurfaceVariant,
            ),
            child: Slider(
              min: range.trackMin,
              max: range.max,
              divisions: range.divisions,
              value: range.positionOf(value),
              allowedInteraction: SliderInteraction.slideOnly,
              semanticFormatterCallback: (position) =>
                  '${widget.label} ${range.format(range.valueAt(position))}',
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              onChangeStart: _start,
              onChanged: _change,
              onChangeEnd: (_) => _end(),
            ),
          ),
        ),
      ],
    );
  }
}
