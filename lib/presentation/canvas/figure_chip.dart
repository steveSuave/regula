import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/tool_provider.dart';
import '../../domain/tools/tool.dart';
import '../../domain/tools/transform_object_tool.dart';

/// Says what a transform is about to act on when that is the selection,
/// and drops it on a tap (intent 027).
///
/// A transform picked with something selected takes the selection as its
/// figure, and its first tap is already the mirror, the centre or the
/// vector. A selection can be minutes old, so the tool must not act on
/// one unannounced: this chip counts the figure before that tap, and says
/// how many of the selected objects have no image and are left out. Its
/// ✕ drops the figure and the selection with it, and the tool then takes
/// one object by a tap, as it does with nothing selected. It reads the
/// tool, which holds the figure, and not the selection. A 48 px target:
/// on a phone it is the only way to drop a figure.
class FigureChip extends ConsumerWidget {
  const FigureChip({super.key});

  /// The room kept for the 2D/3D switch at the top right, with its margin.
  static const double _viewControlsWidth = 120;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The whole tool state: the revision bumps when the figure is dropped.
    final tool = ref.watch(toolProvider).tool;
    if (tool is! TakesSelection || tool.figureSize == 0) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final color = theme.colorScheme.onTertiaryContainer;
    // Top left, and clear of the view controls in the other corner: at a
    // phone's width a centred chip with a second count ran under them.
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, _viewControlsWidth, 12),
        child: Tooltip(
          message: 'Drop the selection, and transform one object by a tap',
          child: Material(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => ref.read(toolProvider.notifier).cancelPartialInput(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label(tool),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge!.copyWith(
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.close, size: 18, color: color),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "Reflecting 7 objects · 2 have no image".
  static String label(TakesSelection tool) {
    final verb = switch (tool) {
      TransformObjectTool(:final transform) => switch (transform) {
        ObjectTransform.reflectAboutLine ||
        ObjectTransform.reflectAboutPoint ||
        ObjectTransform.reflectInPlane => 'Reflecting',
        ObjectTransform.rotate || ObjectTransform.rotateAboutLine => 'Rotating',
        ObjectTransform.translate => 'Translating',
        ObjectTransform.dilate => 'Dilating',
      },
      _ => 'Acting on',
    };
    final size = tool.figureSize;
    final out = tool.leftOut;
    return [
      '$verb $size ${size == 1 ? 'object' : 'objects'}',
      if (out > 0) '$out ${out == 1 ? 'has' : 'have'} no image',
    ].join(' · ');
  }
}
