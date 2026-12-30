import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/proof_highlight_provider.dart';

/// `pumpAndSettle`, for an editor that may have a proof open.
///
/// A proof opens on a step being read (intent 014), and the canvas
/// pulses for as long as one is, so nothing settles then
/// (DECISIONS §"A proof is walked, and its reasons are sentences").
/// This pumps until no frame is scheduled, as `pumpAndSettle` does, and
/// once a statement is being read lets the finite animations run out
/// and leaves the pulse running.
Future<void> settleReading(
  WidgetTester tester,
  ProviderContainer container,
) async {
  await tester.pump();
  var whileReading = 0;
  for (var i = 0; i < 6000 && tester.binding.hasScheduledFrame; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (container.read(proofHighlightProvider) != null &&
        ++whileReading >= 12) {
      return;
    }
  }
}
