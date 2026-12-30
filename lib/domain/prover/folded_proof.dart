import 'fact.dart';
import 'proof.dart';

/// A step of a proof as a reader sees it (intent 014, requirement 14).
class FoldedStep {
  FoldedStep({
    required this.step,
    required List<int> cites,
    required List<ProofStep> small,
  }) : cites = List.unmodifiable(cites),
       small = List.unmodifiable(small);

  /// The certificate's step, with the certificate's number.
  final ProofStep step;

  /// The visible steps this one rests on, by number, ascending: its own
  /// premises, with each folded premise replaced by what that one
  /// rested on.
  final List<int> cites;

  /// The folded steps under this one, in the certificate's order: what
  /// a "small steps" line opens.
  final List<ProofStep> small;
}

/// A [Proof] with the steps that say nothing new folded into the step
/// that uses them.
///
/// Of the steps before the goal in the proofs the seven fixtures list,
/// 48 of 83 only restate what the tools were told (`ObviousIndex`): a
/// line is itself, a midpoint is on its segment. A reader walking a
/// proof does not need to stop at each. Such a step is *folded*: left
/// out of the visible list, with the step that cited it citing in its
/// place whatever the folded step rested on.
///
/// **A view, and nothing else.** The proof is not changed, and nothing
/// here is checked by `Proof.verify()`, which goes on reading the
/// certificate. Numbers are the certificate's, so folding leaves gaps
/// and never renumbers (requirement 15): a number a reader sees is the
/// number `Proof.render()` prints.
///
/// Givens are never folded: they are what the figure was built to be,
/// and the reader is owed them. Nor is the goal, even when it is
/// obvious, since it is what was asked.
class FoldedProof {
  FoldedProof._(this.proof, this.steps);

  /// [proof] with every derived step but the goal folded when
  /// [isObvious] says so.
  factory FoldedProof.of(Proof proof, bool Function(Fact) isObvious) {
    final byNumber = {for (final step in proof.steps) step.number: step};
    final folded = {
      for (final step in proof.steps)
        if (!step.isGiven && step.fact != proof.goal && isObvious(step.fact))
          step.number,
    };
    return FoldedProof._(proof, [
      for (final step in proof.steps)
        if (!folded.contains(step.number))
          () {
            final cites = <int>{};
            final small = <int>{};
            final pending = [...step.premiseSteps];
            while (pending.isNotEmpty) {
              final number = pending.removeLast();
              if (!folded.contains(number)) {
                cites.add(number);
              } else if (small.add(number)) {
                pending.addAll(byNumber[number]!.premiseSteps);
              }
            }
            return FoldedStep(
              step: step,
              cites: cites.toList()..sort(),
              small: [
                for (final number in small.toList()..sort()) byNumber[number]!,
              ],
            );
          }(),
    ]);
  }

  /// The certificate this is a view of.
  final Proof proof;

  /// The visible steps, in the certificate's order.
  final List<FoldedStep> steps;

  /// How long the proof is to a reader: its visible derived steps, the
  /// goal among them (requirement 11).
  int get length => steps.where((folded) => !folded.step.isGiven).length;
}
