import '../construction/geo_object.dart';
import 'fact.dart';
import 'fact_naming.dart';
import 'predicate.dart';

/// A statement being read, and the statements it rests on (intent 014).
///
/// What the proof panel tells the canvas: the statement to draw in full,
/// as it is spelled in the panel's sentence, and the statements the step
/// cites, drawn faintly. View state, like the set of ids it replaces:
/// never an object, never saved, never undoable.
///
/// Compared by identity. A reading is made when a row or a step is
/// tapped and kept while it is read, so that its spelling, and with it
/// the names in the sentence and the arcs on the figure, do not change
/// under a drag.
class ProofReading {
  ProofReading({required this.statement, Iterable<Predicate> cited = const []})
    : cited = List.unmodifiable(cited);

  /// [fact] in the spelling it is read in ([spellFact]), over the
  /// [cited] facts in theirs.
  factory ProofReading.ofFact(Fact fact, {Iterable<Fact> cited = const []}) =>
      ProofReading(statement: spellFact(fact), cited: cited.map(spellFact));

  /// The statement drawn in full, as spelled.
  final Predicate statement;

  /// The statements it cites, drawn faintly.
  final List<Predicate> cited;

  /// Every point a mark of this reading stands on, each once.
  List<GeoPoint> get points {
    final seen = <GeoPoint>{};
    return [
      for (final predicate in [statement, ...cited])
        for (final point in predicate.points)
          if (seen.add(point)) point,
    ];
  }

  /// The ids of the points [statement] names: what gets a halo.
  Set<String> get statementPointIds => {
    for (final point in statement.points) point.id,
  };

  /// The points of this reading that the figure does not show, to be
  /// drawn as ghosts while it is read: a hidden point, a point that is
  /// scaffolding of another object, and a point the prover invented,
  /// which is in no construction. [inFigure] answers whether an object
  /// is the document's own.
  List<GeoPoint> ghosts(bool Function(GeoObject) inFigure) => [
    for (final point in points)
      if (!inFigure(point) || !point.attributes.visible || point.isInternal)
        point,
  ];

  /// Brings the points that are in no construction up to date with
  /// their parents.
  ///
  /// An invented point is wired to the document's objects but is not one
  /// of them, so nothing recomputes it when they move. Called once per
  /// frame while the reading is shown; it writes only to objects the
  /// construction does not hold.
  void refreshDetached(bool Function(GeoObject) inFigure) {
    for (final point in points) {
      if (!inFigure(point)) point.recompute();
    }
  }
}
