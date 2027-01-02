import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/active_plane_provider.dart';
import '../../application/providers/construction_provider.dart';
import '../../application/providers/space_view_provider.dart';
import '../../application/providers/tool_provider.dart';
import '../../domain/construction/objects/face_plane.dart';
import '../../domain/tools/plane_scope.dart';

/// Says which plane the tools are working in, and returns to the base
/// plane on a tap (intent 004, milestone 2).
///
/// A tap with a tool lands in the active plane, so the active plane is
/// the one piece of state a user must never have to guess. It is said
/// twice: the plane's patch is outlined in the selection colour, and
/// this chip names it. The chip is shown only while the active plane is
/// not the base plane, which is where every document starts and needs no
/// announcement. It is a 48 px target, and on a phone it is the way
/// back. `ViewControls` places it.
class ActivePlaneChip extends ConsumerWidget {
  const ActivePlaneChip({super.key});

  /// Its two icons and the padding around them. Narrower than this there
  /// is no chip; between this and its full width the name is cut short.
  static const double _minWidth = 86;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(spaceViewProvider)) {
      return const SizedBox.shrink();
    }
    final plane = activePlaneOf(
      ref.watch(activePlaneProvider),
      ref.watch(constructionProvider).construction.objects,
      pending: ref.read(activePlaneProvider.notifier).pending,
    );
    if (plane == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final name = plane.attributes.name;
    // A face is named by its solid: its own plane is scaffolding and
    // has no name.
    final label = switch (plane) {
      FacePlane(:final solid) =>
        solid.attributes.name.isEmpty
            ? 'In a face'
            : 'In a face of ${solid.attributes.name}',
      _ => name.isEmpty ? 'In a plane' : 'In plane $name',
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _minWidth) {
          return const SizedBox.shrink();
        }
        return Tooltip(
          message: 'Back to the base plane',
          child: Material(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => ref.read(activePlaneProvider.notifier).set(null),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.layers_outlined,
                        size: 20,
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge!.copyWith(
                            color: theme.colorScheme.onTertiaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.close,
                        size: 18,
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Says why a tap was turned away (intent 004, milestone 2): the tapped
/// object does not lie in the active plane by construction, so a tool
/// that builds in that plane cannot take it. In the 3D view also why a
/// tool ignored a tap, and that what it built cannot be seen yet (intent
/// 018), and that a tool took a point from behind a solid. Shown until the
/// next tap that goes through, or a change of tool.
///
/// A refusal with no reason reads as a broken tool. This one has a rule
/// behind it that the user can act on: work in a plane that holds the
/// object, or build the plane through it.
class ScopeRefusalHint extends ConsumerWidget {
  const ScopeRefusalHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The tool state's revision bumps on every refusal and every input
    // that clears one.
    ref.watch(toolProvider);
    final notifier = ref.read(toolProvider.notifier);
    final refusal = notifier.lastRefusal;
    final hidden = notifier.tookHidden;
    if (refusal == null && hidden == null) {
      return const SizedBox.shrink();
    }
    final name = hidden?.attributes.name ?? '';
    final base =
        !ref.watch(spaceViewProvider) ||
        activePlaneOf(
              ref.watch(activePlaneProvider),
              ref.watch(constructionProvider).construction.objects,
              pending: ref.read(activePlaneProvider.notifier).pending,
            ) ==
            null;
    final theme = Theme.of(context);
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: theme.colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                [
                  if (hidden != null)
                    'Took ${name.isEmpty ? 'a point' : name}, which is hidden '
                        'behind a solid',
                  if (refusal != null) _reason(refusal, base: base),
                ].join('\n'),
                style: theme.textTheme.labelMedium!.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _reason(
    ScopeRefusal refusal, {
    required bool base,
  }) => switch (refusal) {
    ScopeRefusal.notInPlane =>
      base
          ? 'That is not in the base plane, where this tool is '
                'working'
          : 'That is not in the active plane by construction',
    ScopeRefusal.planeEdgeOn =>
      base
          ? 'The base plane is seen edge-on from here: turn the '
                'view to place something in it'
          : 'The active plane is seen edge-on from here: turn '
                'the view to place something in it',
    ScopeRefusal.notAWholeCircle =>
      'A cone or a cylinder stands on a whole circle: not an '
          'arc, a sector or another conic',
    ScopeRefusal.cannotCombine => 'Intersection cannot combine those two',
    ScopeRefusal.noCommonPlane =>
      'Those two are not in one plane by construction, so they '
          'have no intersection',
    ScopeRefusal.alreadyThere => 'That is already in the figure',
    ScopeRefusal.notAnArea => 'Area takes a polygon, a circle or a flat face',
    ScopeRefusal.wantsPlaneAndSolid => 'Section takes a plane and a solid',
    ScopeRefusal.wantsPlane => 'Now tap a plane',
    ScopeRefusal.wantsLine => 'Now tap a line, a segment or an edge',
    ScopeRefusal.wantsSolid => 'Now tap a solid',
    ScopeRefusal.notUsable => 'This tool cannot use that',
    ScopeRefusal.wantsPoint => 'Now tap a point, or empty space',
    ScopeRefusal.staysInPlane =>
      'That is drawn in a plane and is in none as the figure stands: '
          'it has no image',
    ScopeRefusal.transformInPlane =>
      'Reflect in a line works on what is in the active plane. For '
          'a solid, a sphere or a plane use Reflect in a plane, in '
          'the Space menu',
    ScopeRefusal.rotateInPlane =>
      'Rotate about a point works on what is in the active plane. '
          'For a solid, a sphere or a plane use Rotate about a line, '
          'in the Space menu',
    ScopeRefusal.notOnSphere =>
      'Tap a point that is on the sphere by construction: one it is '
          'drawn through, or one on a line or a circle that meets it',
    ScopeRefusal.notOneSphere => 'An arc needs two points of one sphere',
    ScopeRefusal.notOnSide =>
      'Tap the curved side of a cone or a cylinder, or a point placed on '
          'one',
    ScopeRefusal.wantsFlatSolid => 'Tap a pyramid, a prism or a part of one',
    ScopeRefusal.noSphereAround =>
      'No sphere goes through every corner of that solid',
    ScopeRefusal.noSphereInside =>
      'No sphere touches every face of that solid from inside',
    ScopeRefusal.nothingToShow =>
      'Built, but there is nothing to show in this position',
  };
}
