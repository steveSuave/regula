import '../construction/geo_object.dart';
import 'carriers.dart';
import 'fact.dart';
import 'fact_database.dart';
import 'hypotheses.dart';
import 'predicate.dart';

/// Which derived facts only restate what the tools were told (intent
/// 014, requirement 6).
///
/// The prover derives "A, D, B are collinear" and "AD and DB are equal
/// in length" when D was built as the midpoint of AB, and the same
/// perpendicular pair of lines again under every pair of points that
/// names them. Those are true, and proofs cite them, so the engine
/// keeps deriving them; a reader does not need them listed. On the
/// seven fixtures 127 of 217 derived facts are of this kind or repeats.
///
/// A fact is obvious when:
///
/// - it is **trivial**: a line related to itself (`CarrierIndex.isTrivial`
///   over the run);
/// - it is `coll` or `cyclic`, and the points are on one line, or one
///   circle, **by the givens**, counting each given midpoint as on its
///   segment;
/// - it is `para`, `perp` or `eqangle`, and its lines are those of a
///   given of the same kind, named by other points;
/// - it is `cong`, and it follows from the equal lengths that **one**
///   object states, by "both equal to the same length", a given
///   midpoint stating its two halves.
///
/// **Which points share a line is read from the givens, never from what
/// the run derived.** A collinearity that took a theorem must not hide
/// what follows from it. And an equality of lengths that needs two
/// objects stays listed: that is how two circles prove a triangle
/// equilateral.
///
/// This is decided by what a fact says, not by which rule reached it
/// first, and it names no tool, so a new tool needs no entry here.
/// Display, not derivation: nothing is removed from the database.
class ObviousIndex {
  ObviousIndex._(this._run, this._given, this._givenLines, this._stated);

  /// Reads [database], the run over [objects], whose incidence closure
  /// is [carriers].
  factory ObviousIndex.of({
    required Iterable<GeoObject> objects,
    required FactDatabase database,
    required CarrierIndex carriers,
  }) {
    final all = List<GeoObject>.of(objects);
    final givens = [
      for (final fact in database.facts)
        if (database.derivationOf(fact)?.isHypothesis ?? false) fact,
    ];
    final given = CarrierIndex.over([
      ...givens,
      for (final fact in givens)
        if (fact.kind == PredicateKind.midp)
          Fact(PredicateKind.coll, fact.points),
    ]);

    // What each object states alone. A point states its own; any other
    // object is read together with the points, which is how a circle
    // comes to state that its radii are equal, less what the points
    // state without it.
    Set<Fact> lengths(Iterable<GeoObject> some) => {
      for (final stated in hypotheses(some))
        if (stated.kind == PredicateKind.cong)
          Fact.of(stated)
        else if (stated.kind == PredicateKind.midp)
          Fact(PredicateKind.cong, [
            stated.points[0],
            stated.points[1],
            stated.points[0],
            stated.points[2],
          ]),
    };
    final points = all.whereType<GeoPoint>().toList();
    final ofPoints = lengths(points);
    final stated = [
      for (final object in all)
        object is GeoPoint
            ? lengths([object])
            : lengths([...points, object]).difference(ofPoints),
    ].where((set) => set.isNotEmpty).toList();

    return ObviousIndex._(carriers, given, {
      for (final fact in givens) ?given.sameLinesKey(fact),
    }, stated);
  }

  final CarrierIndex _run;
  final CarrierIndex _given;
  final Set<String> _givenLines;
  final List<Set<Fact>> _stated;

  /// Whether [fact] only restates what the tools were told.
  bool isObvious(Fact fact) {
    if (_run.isTrivial(fact)) return true;
    final p = fact.points;
    switch (fact.kind) {
      case PredicateKind.coll:
        return _distinct(p) && _given.sameLine(p[0], p[1], p[1], p[2]);
      case PredicateKind.cyclic:
        return _distinct(p) &&
            _given.circleThrough(p[0], p[1], p[2]) ==
                _given.circleThrough(p[1], p[2], p[3]);
      case PredicateKind.cong:
        return _stated.any((lengths) => _chained(fact, lengths));
      case PredicateKind.para || PredicateKind.perp || PredicateKind.eqangle:
        return _givenLines.contains(_given.sameLinesKey(fact));
      default:
        return false;
    }
  }

  static bool _distinct(List<GeoPoint> points) =>
      {for (final point in points) point.id}.length == points.length;

  static String _segment(GeoPoint a, GeoPoint b) =>
      a.id.compareTo(b.id) <= 0 ? '${a.id}|${b.id}' : '${b.id}|${a.id}';

  /// Whether [fact] follows from [lengths] by "both equal to the same
  /// length".
  static bool _chained(Fact fact, Set<Fact> lengths) {
    final p = fact.points;
    final reached = {_segment(p[0], p[1])};
    for (var grew = true; grew;) {
      grew = false;
      for (final equal in lengths) {
        final q = equal.points;
        final x = _segment(q[0], q[1]);
        final y = _segment(q[2], q[3]);
        if (reached.contains(x) != reached.contains(y)) {
          reached
            ..add(x)
            ..add(y);
          grew = true;
        }
      }
    }
    return reached.contains(_segment(p[2], p[3]));
  }
}
