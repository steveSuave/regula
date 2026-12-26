import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/box_select_provider.dart';
import '../../application/providers/orbit_hint_provider.dart';
import '../../application/providers/space_view_provider.dart';
import '../../application/providers/viewport_provider.dart';
import 'active_plane_chip.dart';
import 'space_view.dart';
import 'twist_gate.dart';

/// The controls along the canvas's top edge (intent 009): the active
/// plane's chip at the left; the compass, the 2D | 3D switch and, in 3D,
/// the views under it at the right, with the Select button below them
/// (intent 018).
///
/// One widget lays them all out, so they cannot cover each other. **The
/// switch never moves**: it holds the corner, and whatever comes and goes
/// does so beside or below it. That is why the compass is to its left and
/// not under it, where turning 3D on would push it down.
///
/// The gaps between the parts take no pointer, so the canvas under them
/// still draws and drags.
class ViewControls extends ConsumerWidget {
  const ViewControls({
    required this.compact,
    required this.onSpaceView,
    required this.onView,
    required this.onStraighten,
    super.key,
  });

  /// Whether the views are one button that opens a menu, as on a phone,
  /// instead of a list.
  final bool compact;

  /// The half of the switch that was pressed: true for 3D.
  final ValueChanged<bool> onSpaceView;
  final ValueChanged<SpaceViewPreset> onView;
  final VoidCallback onStraighten;

  /// The side of a touch target, and the gap between two parts.
  static const double target = 48;
  static const double _gap = 8;
  static const double _switchWidth = 2 * target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spaceView = ref.watch(spaceViewProvider);
    return Positioned(
      top: 12,
      left: 12,
      right: 12,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // Panels docked in a small window can leave next to no canvas.
          if (width < _switchWidth) {
            return const SizedBox.shrink();
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ActivePlaneChip(),
                    ),
                  ),
                  if (width >= _switchWidth + 2 * _gap + target)
                    _Compass(onPressed: onStraighten),
                  _ViewSwitch(spaceView: spaceView, onChanged: onSpaceView),
                ],
              ),
              if (spaceView) ...[
                const SizedBox(height: _gap),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Not while the next drag is a box: it would not
                    // turn the figure.
                    if (ref.watch(orbitHintProvider) &&
                        !ref.watch(boxSelectProvider))
                      const Flexible(child: _OrbitHint()),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        compact ? _ViewsButton(onView) : _ViewsList(onView),
                        const SizedBox(height: _gap),
                        const _SelectButton(),
                      ],
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The raised surface every part here sits on.
class _Surface extends StatelessWidget {
  const _Surface({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHigh,
    elevation: 3,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

/// One labelled target, tinted while [selected].
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Ink(
        width: width,
        height: ViewControls.target,
        color: selected ? scheme.secondaryContainer : null,
        child: InkWell(
          onTap: onTap,
          child: Center(
            // Large system text shrinks to the target instead of
            // resizing it: a switch that grows is a switch that moves.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: theme.textTheme.labelLarge!.copyWith(
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.spaceView, required this.onChanged});

  final bool spaceView;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => _Surface(
    key: const ValueKey('view-switch'),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (label, tooltip, on) in const [
          ('2D', 'Plane view', false),
          ('3D', '3D view', true),
        ])
          Tooltip(
            message: tooltip,
            child: _Choice(
              label: label,
              width: ViewControls.target,
              selected: spaceView == on,
              onTap: () {
                if (spaceView != on) {
                  onChanged(on);
                }
              },
            ),
          ),
      ],
    ),
  );
}

/// The order the views are offered in: the one the 3D view opens in first.
const _views = [
  SpaceViewPreset.oblique,
  SpaceViewPreset.top,
  SpaceViewPreset.front,
  SpaceViewPreset.side,
];

/// The view the camera is exactly at, if any. Its own select, so that an
/// orbit rebuilds nothing here until it reaches or leaves one.
SpaceViewPreset? _watchCurrentView(WidgetRef ref) =>
    ref.watch(viewportProvider.select(viewAt));

class _ViewsList extends ConsumerWidget {
  const _ViewsList(this.onView);

  final ValueChanged<SpaceViewPreset> onView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = _watchCurrentView(ref);
    return _Surface(
      key: const ValueKey('views'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final view in _views)
            _Choice(
              label: view.label,
              width: ViewControls._switchWidth,
              selected: view == current,
              onTap: () => onView(view),
            ),
        ],
      ),
    );
  }
}

class _ViewsButton extends ConsumerWidget {
  const _ViewsButton(this.onView);

  final ValueChanged<SpaceViewPreset> onView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = _watchCurrentView(ref);
    final theme = Theme.of(context);
    return _Surface(
      key: const ValueKey('views'),
      child: PopupMenuButton<SpaceViewPreset>(
        tooltip: 'Views',
        position: PopupMenuPosition.under,
        popUpAnimationStyle: AnimationStyle.noAnimation,
        onSelected: onView,
        itemBuilder: (context) => [
          for (final view in _views)
            CheckedPopupMenuItem(
              value: view,
              checked: view == current,
              child: Text(view.label),
            ),
        ],
        child: SizedBox(
          width: ViewControls._switchWidth,
          height: ViewControls.target,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              // Always "Views", never the current one: the button would
              // change as the figure turns.
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Views', style: theme.textTheme.labelLarge),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Makes the next drag a selection box (intent 018). In 2D a drag on
/// empty canvas is one already; here it turns the figure, so a box has to
/// be asked for, and by something that a phone shows.
class _SelectButton extends ConsumerWidget {
  const _SelectButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Surface(
    key: const ValueKey('box-select'),
    child: Tooltip(
      message: 'Select with a box: drag across the figure',
      child: _Choice(
        label: 'Select',
        width: ViewControls._switchWidth,
        selected: ref.watch(boxSelectProvider),
        onTap: () => ref.read(boxSelectProvider.notifier).toggle(),
      ),
    ),
  );
}

/// Says how to turn the figure, beside the views, until the user has
/// done it once. It takes no pointer: a drag that starts on it turns the
/// figure, which is what it asks for.
class _OrbitHint extends StatelessWidget {
  const _OrbitHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.only(right: ViewControls._gap),
        child: Material(
          color: theme.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              'Drag empty space to turn the figure',
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The compass (Phase 43b; on the canvas since Phase 60): shown only
/// while the view is rotated, so it doubles as the "you are rotated"
/// indicator. A press levels the view and keeps pan and zoom, which
/// neither Reset nor Fit does. The needle turns with the content,
/// pointing where world-up points on screen, over a live readout.
///
/// It watches the rotation alone, so twist frames rebuild this one chip
/// instead of the whole screen.
class _Compass extends ConsumerWidget {
  const _Compass({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rotation = ref.watch(
      viewportProvider.select((state) => state.rotation),
    );
    if (rotation == 0) {
      return const SizedBox.shrink();
    }
    final degrees = (normalizeAngle(rotation) * 180 / math.pi).round();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ViewControls._gap),
      child: _Surface(
        key: const ValueKey('compass-button'),
        child: Tooltip(
          message: 'Straighten the view',
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: ViewControls.target,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Screen angles are clockwise-positive; world-up on
                    // screen sits at −rotation from straight up.
                    Transform.rotate(
                      angle: -rotation,
                      child: Icon(
                        Icons.navigation_outlined,
                        size: 26,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Text('$degrees°', style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
