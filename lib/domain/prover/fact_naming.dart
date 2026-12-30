import '../construction/geo_object.dart';
import '../math/rational.dart';
import 'angle_reading.dart';
import 'fact.dart';
import 'predicate.dart';

/// How a fact is spelled for a reader, in one place.
///
/// This lives apart from `proof.dart` for an import-graph reason rather
/// than a conceptual one: `angle_chase.dart` names points too, and
/// `proof.dart` reads chases, so leaving these there would make the two
/// files mutually dependent. `proof.dart` re-exports them, so every
/// existing caller keeps its import.

/// A fact written for a reader: the kind, and each point by the name the
/// figure gives it, falling back to its id where it has none.
String describeFact(Fact fact) =>
    '${fact.kind.name}(${fact.points.map(describePoint).join(', ')}'
    '${fact.value == null ? '' : '; ${fact.value}'})';

/// A point's user-facing name, or its id when it is unnamed.
String describePoint(GeoPoint point) =>
    point.attributes.name.isEmpty ? point.id : point.attributes.name;

/// A kind's display name, as a heading over facts of that kind.
///
/// The display-name table the vocabulary does not have: `PredicateKind`
/// names its members for the rule set (`coll`, `eqangle`), and a reader
/// grouping the derived list wants "Collinear points". Lives beside
/// [readFact] for the same reason: what a list *says* should be readable
/// without a widget tree.
///
/// Exhaustive over a closed enum, deliberately — the argument written
/// at `stepReason`: a kind added without a label is a build error here,
/// where a string table would quietly fall behind. Header order in a
/// grouped list is `PredicateKind.values`' own, so it is fixed by the
/// declaration and never by the data.
String predicateKindLabel(PredicateKind kind) => switch (kind) {
  PredicateKind.coll => 'Collinear points',
  PredicateKind.para => 'Parallel lines',
  PredicateKind.perp => 'Perpendicular lines',
  PredicateKind.cong => 'Equal lengths',
  PredicateKind.cyclic => 'Concyclic points',
  PredicateKind.eqangle => 'Equal angles',
  PredicateKind.eqratio => 'Equal ratios',
  PredicateKind.midp => 'Midpoints',
  PredicateKind.simtri => 'Similar triangles',
  PredicateKind.contri => 'Congruent triangles',
  PredicateKind.aconst => 'Stated angles',
  PredicateKind.rconst => 'Stated ratios',
  PredicateKind.lconst => 'Stated lengths',
};

/// A fact as a sentence — the prose renderer, beside [describeFact] and
/// deliberately not replacing it.
///
/// [describeFact] is what `Proof.render()` prints and what the
/// certificate tests read; making *it* prose would churn those
/// expectations and lose which spelling was actually derived. Prose is a
/// second renderer with a different job: the row a user reads.
///
/// Each kind gets its honest reading — `cong` is "equal in length", not
/// "AB = CD", which reads as the points coinciding. `eqangle` is the one
/// that can lie: it relates four *lines* mod π, so a three-point angle
/// name exists only when the two lines of a pair share a point. The
/// shared-vertex case is detected per pair and spelled three-point;
/// otherwise the pair is spelled as the lines it is
/// ("the angle from AB to CD"), because naming "angle ABC" for a
/// non-incident pair would be inventing a point.
///
/// What "equal" and "similar" claim is deliberately plain: `eqangle` is
/// read mod π and `simtri`/`contri` are orientation-free (M-P1), so the
/// sentence says marginally more than the fact does. The convention is
/// stated once, as [factReadingConvention], rather than hedged on every
/// line — a decision, not a default (Phase 157).
///
/// The segment separator is `angle_chase.dart`'s rule, not a second one
/// that could drift from it: decided once per fact, `AB` when every
/// name is a single character, `A,B` otherwise — "angle p17p3p9" would
/// run three names into one.
String readFact(Fact fact) => joinParts(readParts(spellFact(fact)));

/// [readFact] for a predicate *as spelled* (Phase 162).
///
/// A fact reads in a chosen order because it *is* its orbit — every
/// spelling is the same statement. A question is one spelling the user
/// chose, and for `eqangle` the choice is visible: the transpose
/// symmetry turns `∠(BC,CE) = ∠(BD,DC)` into `∠(EC,DC) = ∠(BC,DB)`,
/// the same directed statement mod π, whose three-point prose names
/// other angles. Re-spelling before reading would hand the user a
/// sentence they did not ask.
String readPredicate(Predicate predicate) => joinParts(readParts(predicate));

/// The spelling a fact is read in (intent 014).
///
/// The fact's own canonical order for every kind but `eqangle`, whose
/// spelling is chosen so that the two angles it names are equal in size
/// on the figure, or failing that add up to 180° (`AngleReading.choose`).
/// A reader that keeps a statement on screen through a drag calls this
/// once and reads the result with [readParts] each frame, so the names
/// stay while the wording follows the figure.
Predicate spellFact(Fact fact) => fact.kind == PredicateKind.eqangle
    ? Predicate(PredicateKind.eqangle, AngleReading.choose(fact.points).points)
    : fact.statement;

/// Which side of a relation a piece of a sentence names.
///
/// The figure draws the two sides of a relation in two colours, and the
/// sentence carries the same two (intent 014, requirement 2). A
/// statement with one side uses [first].
enum StatementSide { first, second, none }

/// One piece of a sentence, and the side it names.
typedef SentencePart = ({String text, StatementSide side});

/// The sentence [parts] make.
String joinParts(Iterable<SentencePart> parts) =>
    parts.map((part) => part.text).join();

/// [predicate] as a sentence in pieces, read as spelled.
///
/// An `eqangle` over two three-point angles is read against the figure
/// as it stands: "are equal", or "add up to 180°" when that is what
/// holds (`AngleReading.relationNow`).
List<SentencePart> readParts(Predicate predicate) {
  final kind = predicate.kind;
  final points = predicate.points;
  final names = points.map(describePoint).toList();
  final separator = names.every((name) => name.length == 1) ? '' : ',';
  String seg(int i) => '${names[i]}$separator${names[i + 1]}';
  String tri(int i) =>
      '${names[i]}$separator${names[i + 1]}$separator${names[i + 2]}';
  SentencePart a(String text) => (text: text, side: StatementSide.first);
  SentencePart b(String text) => (text: text, side: StatementSide.second);
  SentencePart w(String text) => (text: text, side: StatementSide.none);
  return switch (kind) {
    PredicateKind.coll => [
      a('${names[0]}, ${names[1]}, ${names[2]}'),
      w(' are collinear'),
    ],
    PredicateKind.para => [a(seg(0)), w(' is parallel to '), b(seg(2))],
    PredicateKind.perp => [a(seg(0)), w(' is perpendicular to '), b(seg(2))],
    PredicateKind.cong => [
      a(seg(0)),
      w(' and '),
      b(seg(2)),
      w(' are equal in length'),
    ],
    PredicateKind.cyclic => [a(names.join(', ')), w(' lie on a circle')],
    PredicateKind.midp => [a(names[0]), w(' is the midpoint of '), a(seg(1))],
    PredicateKind.eqratio => [
      a('${seg(0)} : ${seg(2)}'),
      w(' = '),
      b('${seg(4)} : ${seg(6)}'),
    ],
    PredicateKind.simtri => [
      w('triangles '),
      a(tri(0)),
      w(' and '),
      b(tri(3)),
      w(' are similar'),
    ],
    PredicateKind.contri => [
      w('triangles '),
      a(tri(0)),
      w(' and '),
      b(tri(3)),
      w(' are congruent'),
    ],
    PredicateKind.eqangle => _readEqangle(points, names, separator),
    PredicateKind.aconst => [
      w('the angle from '),
      a('${seg(0)} to ${seg(2)}'),
      w(' is ${_multipleOfPi(predicate.value!)}'),
    ],
    PredicateKind.rconst => [
      a('${seg(0)} : ${seg(2)}'),
      w(' = ${predicate.value}'),
    ],
    PredicateKind.lconst => [a(seg(0)), w(' has length ${predicate.value}')],
  };
}

/// A stated angle's value — a rational in units of π, in `[0, 1)` — as
/// the multiple of π a reader expects: `1/2` is `π/2`, `2/3` is `2π/3`,
/// zero is `0`.
String _multipleOfPi(Rational value) {
  if (value.isZero) return '0';
  final n = value.numerator == BigInt.one ? '' : '${value.numerator}';
  return '$nπ/${value.denominator}';
}

/// The convention [readFact]'s plain wording leaves implicit, to be
/// stated once where facts are read rather than repeated on every line:
/// similarity and congruence do not distinguish mirror images.
///
/// It used to speak for angles too, compared as lines mod π. An angle
/// sentence now says what holds by size on the figure (intent 014), so
/// there is nothing left to warn about.
const String factReadingConvention =
    'Similar and congruent triangles may be mirror images.';

List<SentencePart> _readEqangle(
  List<GeoPoint> points,
  List<String> names,
  String separator,
) {
  final first = _anglePhrase(points, names, separator, 0);
  final second = _anglePhrase(points, names, separator, 4);
  SentencePart a(String text) => (text: text, side: StatementSide.first);
  SentencePart b(String text) => (text: text, side: StatementSide.second);
  SentencePart w(String text) => (text: text, side: StatementSide.none);
  if (first.threePoint && second.threePoint) {
    final supplementary =
        AngleReading.spelled(points).relationNow() ==
        AngleRelation.supplementary;
    return [
      w('angles '),
      a(first.text),
      w(' and '),
      b(second.text),
      w(supplementary ? ' add up to 180°' : ' are equal'),
    ];
  }
  List<SentencePart> phrase(
    ({String text, bool threePoint}) half,
    SentencePart Function(String) side,
  ) => [w(half.threePoint ? 'angle ' : 'the angle from '), side(half.text)];
  return [...phrase(first, a), w(' equals '), ...phrase(second, b)];
}

/// One half of an `eqangle` — the pair of lines at [offset] — as either
/// a three-point angle name (when the lines share exactly one point,
/// which is then the vertex) or the two lines themselves.
///
/// Exactly one: a pair sharing both points is one line twice, and there
/// is no angle there to name three-point.
({String text, bool threePoint}) _anglePhrase(
  List<GeoPoint> points,
  List<String> names,
  String separator,
  int offset,
) {
  final shared = <(int, int)>[
    for (var i = offset; i < offset + 2; i++)
      for (var j = offset + 2; j < offset + 4; j++)
        if (identical(points[i], points[j])) (i, j),
  ];
  if (shared.length == 1) {
    final (i, j) = shared.single;
    final arm1 = names[i == offset ? offset + 1 : offset];
    final arm2 = names[j == offset + 2 ? offset + 3 : offset + 2];
    return (
      text: '$arm1$separator${names[i]}$separator$arm2',
      threePoint: true,
    );
  }
  final line1 = '${names[offset]}$separator${names[offset + 1]}';
  final line2 = '${names[offset + 2]}$separator${names[offset + 3]}';
  return (text: '$line1 to $line2', threePoint: false);
}
