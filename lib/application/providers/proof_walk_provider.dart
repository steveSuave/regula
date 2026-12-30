import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'proof_walk_provider.g.dart';

/// Where a reader is in the proof that is open (intent 014,
/// requirement 12): the numbers of its visible steps, in order, and the
/// number of the step being read.
///
/// Numbers are the certificate's, so [steps] has gaps where steps are
/// folded. [current] may be a number that is not in [steps]: a folded
/// step opened in place and tapped is being read too, and next and
/// previous then move to the visible steps around it.
class ProofWalk {
  ProofWalk({required List<int> steps, this.current})
    : steps = List.unmodifiable(steps);

  final List<int> steps;
  final int? current;

  /// The visible step after [current], or the first when none is being
  /// read; null at the end.
  int? get next {
    final from = current;
    for (final number in steps) {
      if (from == null || number > from) return number;
    }
    return null;
  }

  /// The visible step before [current]; null at the start, and when no
  /// step is being read.
  int? get previous {
    final from = current;
    if (from == null) return null;
    for (final number in steps.reversed) {
      if (number < from) return number;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is ProofWalk &&
      other.current == current &&
      other.steps.length == steps.length &&
      Iterable<int>.generate(
        steps.length,
      ).every((i) => other.steps[i] == steps[i]);

  @override
  int get hashCode => Object.hash(Object.hashAll(steps), current);

  @override
  String toString() => 'ProofWalk($current of $steps)';
}

/// The walk through the open proof, or null while no proof is open.
///
/// A provider and not the panel's own state because the keys `.` and
/// `,` are the editor's (`AppAction.nextProofStep`), and the editor and
/// the panel share no ancestor worth threading a callback through. It
/// is `proofHighlightProvider`'s shape for the same reason, and the
/// panel derives that one from this: the step being read is what is
/// drawn.
///
/// Null is how the keys know to do nothing: they are live only while a
/// proof is open. View state: never saved, never undoable.
@Riverpod(keepAlive: true, name: 'proofWalkProvider')
class ProofWalkNotifier extends _$ProofWalkNotifier {
  @override
  ProofWalk? build() => null;

  /// A proof was opened, with these visible [steps]; [current] is the
  /// step it opens on.
  void open(List<int> steps, {int? current}) {
    state = ProofWalk(steps: steps, current: current);
  }

  /// The proof was left.
  void close() {
    // Scheduled from the panel's `dispose`, like the highlight's clear.
    if (!ref.mounted) return;
    if (state == null) return;
    state = null;
  }

  /// Reads step [number], or none. Nothing happens with no proof open.
  void read(int? number) {
    final walk = state;
    if (walk == null || walk.current == number) return;
    state = ProofWalk(steps: walk.steps, current: number);
  }

  /// Moves to the next visible step. False when there is none, or no
  /// proof is open.
  bool next() => _moveTo(state?.next);

  /// Moves to the previous visible step, likewise.
  bool previous() => _moveTo(state?.previous);

  bool _moveTo(int? number) {
    if (number == null) return false;
    read(number);
    return true;
  }
}
