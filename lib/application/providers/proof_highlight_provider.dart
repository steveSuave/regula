import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/prover/proof_reading.dart';

part 'proof_highlight_provider.g.dart';

/// The statement being read in the proof panel, or null (DECISIONS
/// §M-P4, and §"A statement being read is drawn on the figure").
///
/// A provider rather than widget state because it crosses two widgets
/// that share no ancestor worth threading it through: the proof panel
/// says which statement is being read, the canvas draws it. That is
/// [selectionProvider]'s shape, and for the same reason.
///
/// It carries the statement as spelled and the statements it cites, not
/// a set of ids (intent 014): "angles ABC and DEF are equal" cannot be
/// drawn from six dots, which do not say which make which angle.
///
/// **Not the selection, and deliberately separate.** The user may have a
/// selection while reading a proof, and the two mean different things —
/// one is what a command would act on, the other is what a sentence is
/// about. Folding them together would make a proof step silently
/// retarget the next tool.
///
/// View state: never persisted, never undoable, and cleared whenever the
/// reader stops looking at a statement.
@Riverpod(keepAlive: true, name: 'proofHighlightProvider')
class ProofHighlightNotifier extends _$ProofHighlightNotifier {
  @override
  ProofReading? build() => null;

  /// Reads exactly [reading] — a statement at a time, so this replaces
  /// rather than accumulates.
  void show(ProofReading reading) {
    if (identical(reading, state)) return;
    state = reading;
  }

  void clear() {
    // The proof panel schedules this from its `dispose`, and a panel can
    // be torn down together with its container — an app closing, a test
    // ending — in which case there is nothing left to clear.
    if (!ref.mounted) return;
    if (state == null) return;
    state = null;
  }
}
