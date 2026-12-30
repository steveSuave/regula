import 'carriers.dart';
import 'fact.dart';
import 'fact_database.dart';
import 'obvious.dart';
import 'predicate.dart';

/// What the derived list shows for one selection (intent 014,
/// requirements 7 to 10).
class ListedGoals {
  ListedGoals._({
    required List<Fact> mostSteps,
    required Map<PredicateKind, List<Fact>> byKind,
    required List<Fact> obviousAndRepeated,
  }) : mostSteps = List.unmodifiable(mostSteps),
       byKind = Map.unmodifiable(byKind),
       obviousAndRepeated = List.unmodifiable(obviousAndRepeated);

  /// Up to [DerivedListing.mostStepsCount] results whose proofs have at
  /// least two steps, most steps first. Empty when there is none.
  final List<Fact> mostSteps;

  /// Every listed result, the ones in [mostSteps] included, by kind in
  /// `PredicateKind`'s order, and inside a kind most steps first. Kinds
  /// with nothing are absent.
  final Map<PredicateKind, List<Fact>> byKind;

  /// The obvious facts and the repeats, in the order they were derived.
  final List<Fact> obviousAndRepeated;

  /// How many results stand outside [obviousAndRepeated].
  int get listedCount =>
      byKind.values.fold(0, (count, facts) => count + facts.length);

  bool get isEmpty => listedCount == 0 && obviousAndRepeated.isEmpty;
}

/// The derived facts of one run, sorted into what is worth reading and
/// what is not (intent 014, stage 2).
///
/// Built once per run and asked once per selection: which facts are
/// obvious and how long each proof is do not depend on the selection,
/// and are worked out on first use and kept.
///
/// **Display, not derivation.** Nothing is removed from the database,
/// every fact here still has its proof, and a fact in the folded group
/// is one tap further away, not gone.
class DerivedListing {
  DerivedListing({
    required this.database,
    required this.carriers,
    required this.obvious,
  });

  /// How many results the top section holds at most.
  static const int mostStepsCount = 5;

  final FactDatabase database;

  /// The run's incidence closure: what "the same lines" means for a
  /// repeat.
  final CarrierIndex carriers;

  final ObviousIndex obvious;

  final Map<Fact, bool> _obvious = {};
  final Map<Fact, int> _length = {};

  /// Whether [fact] only restates what the tools were told.
  bool isObvious(Fact fact) => _obvious[fact] ??= obvious.isObvious(fact);

  /// How long the proof of [fact] is to a reader: the derived facts it
  /// rests on, itself included, less the obvious ones, which a proof
  /// folds away (requirement 11; `FoldedProof.length` is the same
  /// number, read off a proof).
  ///
  /// Walked over the stored derivations rather than read off a `Proof`,
  /// which also re-derives each arithmetic step's chase: the list needs
  /// this for every fact of the run.
  int lengthOf(Fact fact) => _length[fact] ??= () {
    final seen = <Fact>{fact};
    final pending = [fact];
    var count = 0;
    while (pending.isNotEmpty) {
      final next = pending.removeLast();
      final derivation = database.derivationOf(next);
      if (derivation == null || derivation.isHypothesis) continue;
      if (identical(next, fact) || next == fact || !isObvious(next)) count++;
      for (final premise in derivation.premises) {
        if (seen.add(premise)) pending.add(premise);
      }
    }
    return count;
  }();

  /// The derived facts that mention a selected object, or all of them
  /// with nothing selected, sorted for the list.
  ///
  /// **The selection filters first, repeats are found second**
  /// (requirement 9), so selecting the points of a spelling that would
  /// otherwise be the hidden repeat shows that spelling.
  ListedGoals view({Set<String> selectedIds = const {}}) {
    final goals = [
      for (final fact in database.facts)
        if (!(database.derivationOf(fact)?.isHypothesis ?? true))
          if (selectedIds.isEmpty ||
              fact.points.any((point) => selectedIds.contains(point.id)))
            fact,
    ];
    final folded = <Fact>{};
    // Of the facts that relate the same lines, the one shown is the one
    // with the shortest proof, the earlier on a tie.
    final shown = <String, Fact>{};
    for (final fact in goals) {
      if (isObvious(fact)) {
        folded.add(fact);
        continue;
      }
      final key = carriers.sameLinesKey(fact);
      if (key == null) continue;
      final rival = shown[key];
      if (rival == null) {
        shown[key] = fact;
      } else if (lengthOf(fact) < lengthOf(rival)) {
        shown[key] = fact;
        folded.add(rival);
      } else {
        folded.add(fact);
      }
    }

    final listed = [
      for (final fact in goals)
        if (!folded.contains(fact)) fact,
    ];
    // Stable, so facts of equal length stay in the order derived.
    List<Fact> longestFirst(Iterable<Fact> facts) {
      final indexed = facts.indexed.toList()
        ..sort((a, b) {
          final byLength = lengthOf(b.$2).compareTo(lengthOf(a.$2));
          return byLength != 0 ? byLength : a.$1.compareTo(b.$1);
        });
      return [for (final (_, fact) in indexed) fact];
    }

    final byKind = <PredicateKind, List<Fact>>{};
    for (final kind in PredicateKind.values) {
      final ofKind = longestFirst(listed.where((fact) => fact.kind == kind));
      if (ofKind.isNotEmpty) byKind[kind] = ofKind;
    }
    return ListedGoals._(
      mostSteps: longestFirst(listed.where((fact) => lengthOf(fact) >= 2))
          .take(mostStepsCount)
          .toList(),
      byKind: byKind,
      obviousAndRepeated: [
        for (final fact in goals)
          if (folded.contains(fact)) fact,
      ],
    );
  }
}
