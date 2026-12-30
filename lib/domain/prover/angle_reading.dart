import 'dart:math' as math;

import '../construction/geo_object.dart';
import 'fact.dart';
import 'predicate.dart';

/// An angle named by three points: a vertex and a point on each arm.
typedef NamedAngle = ({GeoPoint vertex, GeoPoint arm1, GeoPoint arm2});

/// The angle the lines `ab` and `cd` name three-point, when the two
/// pairs share exactly one point, which is then the vertex; else null.
///
/// Exactly one: a pair sharing both points is one line twice, and two
/// pairs sharing none have no point to stand at, so naming "angle ABC"
/// there would be inventing one.
NamedAngle? namedAngle(GeoPoint a, GeoPoint b, GeoPoint c, GeoPoint d) {
  final shared = [
    for (final x in [a, b])
      for (final y in [c, d])
        if (identical(x, y)) x,
  ];
  if (shared.length != 1) return null;
  final vertex = shared.single;
  return (
    vertex: vertex,
    arm1: identical(a, vertex) ? b : a,
    arm2: identical(c, vertex) ? d : c,
  );
}

/// The size of [angle] in the figure as it stands, in `[0, π]`, or null
/// when a point has no position or an arm has no length.
double? angleSize(NamedAngle angle) {
  final v = angle.vertex.position;
  final a = angle.arm1.position;
  final b = angle.arm2.position;
  if (v == null || a == null || b == null) return null;
  final u = a - v;
  final w = b - v;
  if (u.normSquared == 0 || w.normSquared == 0) return null;
  return math.acos(
    ((u.x * w.x + u.y * w.y) / (u.norm * w.norm)).clamp(-1.0, 1.0),
  );
}

/// What an `eqangle` says about the two angles its spelling names, by
/// size, in the figure as it stands (intent 014, "Angles").
enum AngleRelation {
  /// Both sides are three-point angles of the same size.
  equal,

  /// Both sides are three-point angles, and they add up to 180°.
  supplementary,

  /// A side is not a three-point angle: the statement is about the turn
  /// from one line to another, which has the same size on both sides.
  directed,
}

/// One spelling of an `eqangle`, and what it says by size.
///
/// `eqangle` relates four lines mod π: turning from the first to the
/// second is the same turn as from the third to the fourth. Its 128
/// spellings are one fact, but the three-point angles they name are not
/// one pair of angles: a spelling may name two angles of equal size,
/// another two that add up to 180°. A sentence or a pair of arcs that
/// said "equal" over the second kind would be false on the figure, so
/// the spelling is *chosen* ([AngleReading.choose]) and what it says is
/// *read* ([relationNow]).
///
/// The spelling is fixed for the life of the reading, so the names in a
/// sentence do not jump during a drag. The relation is read from the
/// figure each time, because a drag can carry a point across a line and
/// turn equal into adding up to 180°.
class AngleReading {
  AngleReading._(this.points)
    : first = namedAngle(points[0], points[1], points[2], points[3]),
      second = namedAngle(points[4], points[5], points[6], points[7]);

  /// [points] read as spelled: eight points, lines `01`, `23`, `45`,
  /// `67`. For a question, whose spelling is the user's.
  factory AngleReading.spelled(List<GeoPoint> points) {
    if (points.length != PredicateKind.eqangle.arity) {
      throw ArgumentError.value(points, 'points', 'eqangle takes 8 points');
    }
    return AngleReading._(List.unmodifiable(points));
  }

  /// The spelling to read the fact over [points] in. In order:
  ///
  /// 1. the first spelling that names two three-point angles equal in
  ///    size now;
  /// 2. else the first that names two three-point angles, which then add
  ///    up to 180°;
  /// 3. else [points] as given.
  ///
  /// "First" is in [orbitArguments]' order, which starts at [points]
  /// themselves, so a fact that already reads true keeps its spelling.
  /// Without positions nothing can be preferred, and [points] stand.
  factory AngleReading.choose(List<GeoPoint> points) {
    final given = AngleReading.spelled(points);
    AngleReading? supplementary;
    for (final form in orbitArguments(PredicateKind.eqangle, points)) {
      final reading = AngleReading._(form);
      if (!reading.isThreePoint) continue;
      final a = angleSize(reading.first!);
      final b = angleSize(reading.second!);
      if (a == null || b == null) continue;
      if ((a - b).abs() < _sizeTolerance) return reading;
      supplementary ??= reading;
    }
    return supplementary ?? given;
  }

  /// How close two sizes must be to count as equal when a spelling is
  /// chosen. Sizes of a true `eqangle` differ by rounding or by a whole
  /// supplement, so this only has to separate those two.
  static const double _sizeTolerance = 1e-6;

  /// The eight points as spelled.
  final List<GeoPoint> points;

  /// The first side as a three-point angle, when it is one.
  final NamedAngle? first;

  /// The second side as a three-point angle, when it is one.
  final NamedAngle? second;

  /// Whether both sides are three-point angles.
  bool get isThreePoint => first != null && second != null;

  /// What this spelling says by size in the figure as it stands, or null
  /// when both sides are three-point and a size cannot be read.
  ///
  /// Two three-point angles of a true `eqangle` are equal or add up to
  /// 180°; the nearer of the two is answered, so no frame of a drag is
  /// left without a reading.
  AngleRelation? relationNow() {
    if (!isThreePoint) return AngleRelation.directed;
    final a = angleSize(first!);
    final b = angleSize(second!);
    if (a == null || b == null) return null;
    return (a - b).abs() <= (a + b - math.pi).abs()
        ? AngleRelation.equal
        : AngleRelation.supplementary;
  }
}
