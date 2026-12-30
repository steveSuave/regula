import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/experimental_prover_provider.dart';
import '../../application/providers/proof_walk_provider.dart';
import 'proof_panel.dart';

/// The proof panel where there is no room to dock it: a panel over the
/// bottom of the canvas (intent 014, requirements 17 and 18).
///
/// **Not a route.** Until intent 014 this was a modal bottom sheet, and
/// a modal route takes every touch on what is behind it, scrim or no
/// scrim: a reader could not drag a point of the figure a proof was
/// talking about. This is a child of the canvas's own stack. It covers
/// the part of the canvas under it and nothing else, so the figure
/// above it pans, zooms and drags as it does with no proof open.
///
/// Three ways to make room for the figure, smallest last:
///
/// - **Drag the content**, by touch, or **the handle**, by touch or
///   mouse, between [minSize] and [maxSize] of the canvas. A mouse does
///   not drag a scrollable, which is why the handle is there: a narrow
///   desktop window gets this sheet too.
/// - **The strip**, while a proof is walked: the step being read, why
///   it holds, previous, next, and a button back to the whole proof.
/// - **Close**, which turns the prover off (intent 007: the prover is
///   on exactly while its panel is open). The system's back gesture
///   does the same, as it did when this was a route.
///
/// The editor does not build it while a question is being built: that
/// bar is filled by tapping the figure and takes this one's place, and
/// this comes back when the question is asked or the builder closed.
class ProofSheet extends ConsumerStatefulWidget {
  const ProofSheet({super.key});

  /// Half the canvas at first: the figure stays visible and the proof
  /// is read beside it.
  static const double initialSize = 0.5;

  /// A tuck, not a dismissal: enough left to grab and to read the
  /// header.
  static const double minSize = 0.25;

  /// Short of the whole canvas, so the figure never quite goes.
  static const double maxSize = 0.95;

  /// The bar at the top that resizes the sheet when dragged.
  static const Key handleKey = ValueKey<String>('proof-sheet-handle');

  static const double handleHeight = 32;

  @override
  ConsumerState<ProofSheet> createState() => _ProofSheetState();
}

class _ProofSheetState extends ConsumerState<ProofSheet> {
  final DraggableScrollableController _controller =
      DraggableScrollableController();

  /// One panel across the sheet and the strip: it holds which proof is
  /// open, and must not be made again when the reader shrinks it.
  final GlobalKey _panelKey = GlobalKey(debugLabel: 'proof panel');

  /// Whether the reader asked for the strip. It shows only while a
  /// proof is open.
  bool _strip = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() => ref.read(experimentalProverProvider.notifier).set(false);

  void _setStrip(bool strip) => setState(() => _strip = strip);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final walking = ref.watch(proofWalkProvider.select((walk) => walk != null));
    // Leaving the proof leaves the strip: the next proof opens whole.
    ref.listen<ProofWalk?>(proofWalkProvider, (_, next) {
      if (next == null) _strip = false;
    });

    // Opaque to touches over its whole rectangle, padding included: a
    // tap between two rows must not reach the canvas under the sheet.
    Widget surface(Widget child) => Listener(
      behavior: HitTestBehavior.opaque,
      child: Material(
        elevation: 8,
        color: theme.colorScheme.surfaceContainerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(top: false, child: child),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: _strip && walking
          ? Align(
              alignment: Alignment.bottomCenter,
              child: surface(
                ProofPanel(key: _panelKey, strip: true, onStrip: _setStrip),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) => DraggableScrollableSheet(
                controller: _controller,
                initialChildSize: ProofSheet.initialSize,
                minChildSize: ProofSheet.minSize,
                maxChildSize: ProofSheet.maxSize,
                builder: (context, scroll) => surface(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _handle(theme, constraints.maxHeight),
                      Expanded(
                        child: ProofPanel(
                          key: _panelKey,
                          scrollController: scroll,
                          onStrip: _setStrip,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  /// The bar that resizes the sheet, with the close button at its end.
  /// [available] is the height the sheet's size is a fraction of.
  Widget _handle(ThemeData theme, double available) => MouseRegion(
    cursor: SystemMouseCursors.resizeRow,
    child: GestureDetector(
      key: ProofSheet.handleKey,
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (details) {
        if (!_controller.isAttached || available <= 0) return;
        _controller.jumpTo(
          (_controller.size - details.delta.dy / available).clamp(
            ProofSheet.minSize,
            ProofSheet.maxSize,
          ),
        );
      },
      child: SizedBox(
        height: ProofSheet.handleHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.4,
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Close the proof',
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: const Icon(Icons.close),
                onPressed: _close,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
