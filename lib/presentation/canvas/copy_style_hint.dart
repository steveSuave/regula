import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/tool_provider.dart';
import '../../domain/tools/copy_style_tool.dart';

/// What the Copy style tool is waiting for, with a way out of it: the
/// tool is started from a panel, so no toolbar button is lit to say that
/// taps now restyle, and a phone has no Esc. Renders nothing for every
/// other tool.
class CopyStyleHint extends ConsumerWidget {
  const CopyStyleHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(
      toolProvider.select((state) => state.tool is CopyStyleTool),
    );
    if (!active) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          color: theme.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'Tap objects to style them',
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(toolProvider.notifier).deactivate(),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
