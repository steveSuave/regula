/// What is drawn on the figure for a statement being read (intent 014,
/// requirement 1), as data.
///
/// A pure function from a statement and the positions of its points to
/// marks, in the notation of a geometry book: ticks on equal lengths,
/// arcs in equal angles, arrowheads on parallels, a square at a right
/// angle. A mark needs no object under it; the segment, line or circle
/// it stands on is part of the mark, so "AB is parallel to CD" draws
/// both lines whether or not the figure has them.
///
/// Geometry is in world coordinates and goes through the figure's own
/// viewport, so marks lie in the sheet when the camera is tilted. Only
/// decorations (tick length, arc radius, arrowheads, the reach of a
/// stub) are sizes on screen, and those are the painter's
/// (`proof_marks_painter.dart`).
///
/// A part whose points have no position in this frame is left out, and
/// the rest is still drawn (requirement 5).
library;

import 'dart:math' as math;

import '../../domain/construction/geo_object.dart';
import '../../domain/math/vec2.dart';
import '../../domain/prover/angle_reading.dart';
import '../../domain/prover/fact_naming.dart';
import '../../domain/prover/predicate.dart';

/// One mark, and the side of the relation it belongs to: the two sides
/// are drawn in two colours, the sentence's own (requirement 2).
sealed class ProofMark {
  const ProofMark(this.side);

  final StatementSide side;
}

/// A straight stroke between two points.
final class StrokeMark extends ProofMark {
  const StrokeMark(
    super.side,
    this.from,
    this.to, {
    this.ticks = 0,
    this.arrow = false,
    this.dashed = false,
    this.overshoot = false,
    this.shared = false,
  });

  final Vec2 from;
  final Vec2 to;

  /// Equal-length ticks across its middle.
  final int ticks;

  /// An arrowhead at its middle, pointing from [from] to [to].
  final bool arrow;

  final bool dashed;

  /// Whether it runs a little past both ends: a line through points,
  /// not a segment between them.
  final bool overshoot;

  /// Whether a stroke of the other side lies under it, end to end: the
  /// common arm of two angles, the common side of two triangles. It is
  /// then drawn in long dashes, so that both colours show.
  final bool shared;
}

/// A short dashed ray from [origin] towards [toward], of a length fixed
/// on screen: an arm of an angle where the figure has no line.
final class StubMark extends ProofMark {
  const StubMark(super.side, this.origin, this.toward);

  final Vec2 origin;
  final Vec2 toward;
}

/// A circle.
final class CircleMark extends ProofMark {
  const CircleMark(super.side, this.centre, this.radius);

  final Vec2 centre;
  final double radius;
}

/// [count] arcs in the angle at [vertex] between the rays towards
/// [toward1] and [toward2]: the sector smaller than a half turn.
final class ArcMark extends ProofMark {
  const ArcMark(
    super.side,
    this.vertex,
    this.toward1,
    this.toward2, {
    this.count = 1,
  });

  final Vec2 vertex;
  final Vec2 toward1;
  final Vec2 toward2;
  final int count;
}

/// A right-angle square at [vertex], along the rays towards [toward1]
/// and [toward2].
final class SquareMark extends ProofMark {
  const SquareMark(super.side, this.vertex, this.toward1, this.toward2);

  final Vec2 vertex;
  final Vec2 toward1;
  final Vec2 toward2;
}

/// The marks of [statement], read as spelled, in the figure as it
/// stands.
List<ProofMark> proofMarks(Predicate statement) {
  final points = statement.points;
  final at = [for (final point in points) point.position];
  const first = StatementSide.first;
  const second = StatementSide.second;
  final marks = <ProofMark>[];

  void stroke(
    StatementSide side,
    int i,
    int j, {
    int ticks = 0,
    bool dashed = false,
  }) {
    final a = at[i], b = at[j];
    if (a == null || b == null) return;
    marks.add(StrokeMark(side, a, b, ticks: ticks, dashed: dashed));
  }

  void arc(StatementSide side, int vertex, int i, int j, int count) {
    final v = at[vertex], a = at[i], b = at[j];
    if (v == null || a == null || b == null) return;
    marks.add(ArcMark(side, v, a, b, count: count));
  }

  switch (statement.kind) {
    case PredicateKind.coll:
      final known = [for (final p in at) ?p];
      final ends = _extremes(known);
      if (ends != null) {
        marks.add(StrokeMark(first, ends.$1, ends.$2, overshoot: true));
      }
    case PredicateKind.para:
      final a = at[0], b = at[1];
      var c = at[2], d = at[3];
      if (a != null && b != null) {
        marks.add(StrokeMark(first, a, b, arrow: true));
      }
      if (c != null && d != null) {
        // Both arrowheads point the same way along the common direction.
        if (a != null && b != null && (b - a).dot(d - c) < 0) {
          (c, d) = (d, c);
        }
        marks.add(StrokeMark(second, c, d, arrow: true));
      }
    case PredicateKind.perp:
      stroke(first, 0, 1);
      stroke(second, 2, 3);
      final a = at[0], b = at[1], c = at[2], d = at[3];
      if (a != null && b != null && c != null && d != null) {
        final x = _meet(a, b, c, d);
        if (x != null) {
          _reach(marks, first, a, b, x);
          _reach(marks, second, c, d, x);
          marks.add(SquareMark(first, x, _farther(x, a, b), _farther(x, c, d)));
        }
      }
    case PredicateKind.cong:
      stroke(first, 0, 1, ticks: 1);
      stroke(second, 2, 3, ticks: 1);
    case PredicateKind.cyclic:
      final circle = _circleThrough([for (final p in at) ?p]);
      if (circle != null) {
        marks.add(CircleMark(first, circle.centre, circle.radius));
      }
    case PredicateKind.midp:
      stroke(first, 1, 0, ticks: 1);
      stroke(first, 0, 2, ticks: 1);
    case PredicateKind.eqratio:
      stroke(first, 0, 1, ticks: 1);
      stroke(first, 2, 3, ticks: 1, dashed: true);
      stroke(second, 4, 5, ticks: 2);
      stroke(second, 6, 7, ticks: 2, dashed: true);
    case PredicateKind.simtri:
      for (final (side, o) in [(first, 0), (second, 3)]) {
        stroke(side, o, o + 1);
        stroke(side, o + 1, o + 2);
        stroke(side, o + 2, o);
        arc(side, o, o + 1, o + 2, 1);
        arc(side, o + 1, o, o + 2, 2);
        arc(side, o + 2, o, o + 1, 3);
      }
    case PredicateKind.contri:
      for (final (side, o) in [(first, 0), (second, 3)]) {
        stroke(side, o, o + 1, ticks: 1);
        stroke(side, o + 1, o + 2, ticks: 2);
        stroke(side, o + 2, o, ticks: 3);
      }
    case PredicateKind.eqangle:
      _eqangle(marks, points, at);
    case PredicateKind.aconst:
      _turn(marks, first, at, 0, 1);
    case PredicateKind.rconst:
      stroke(first, 0, 1);
      stroke(first, 2, 3, dashed: true);
    case PredicateKind.lconst:
      stroke(first, 0, 1);
  }
  return _markShared(marks);
}

/// [marks] with each second-side stroke that lies on a first-side one
/// marked [StrokeMark.shared].
List<ProofMark> _markShared(List<ProofMark> marks) {
  bool same(StrokeMark a, StrokeMark b) =>
      (a.from == b.from && a.to == b.to) || (a.from == b.to && a.to == b.from);
  final firsts = [
    for (final mark in marks)
      if (mark is StrokeMark && mark.side == StatementSide.first) mark,
  ];
  return [
    for (final mark in marks)
      if (mark is StrokeMark &&
          mark.side == StatementSide.second &&
          firsts.any((other) => same(mark, other)))
        StrokeMark(
          mark.side,
          mark.from,
          mark.to,
          ticks: mark.ticks,
          arrow: mark.arrow,
          dashed: mark.dashed,
          overshoot: mark.overshoot,
          shared: true,
        )
      else
        mark,
  ];
}

/// An `eqangle`, under the three cases of the spec's "Angles".
///
/// Two three-point angles are drawn as themselves: both arms and an arc
/// in each, matching when they are equal in size now, one arc against
/// two when they add up to 180°. The relation is read each frame, so a
/// point dragged across a line changes the arcs with the sentence.
///
/// Otherwise each side is the turn from its first line to its second,
/// drawn where the two lines cross: the sector swept anticlockwise from
/// the first to the second has the same size on both sides, so the two
/// arcs are honest whichever points name the lines.
void _eqangle(List<ProofMark> marks, List<GeoPoint> points, List<Vec2?> at) {
  const first = StatementSide.first;
  const second = StatementSide.second;
  final reading = AngleReading.spelled(points);
  if (!reading.isThreePoint) {
    _turn(marks, first, at, 0, 1);
    _turn(marks, second, at, 4, 1);
    return;
  }
  final relation = reading.relationNow();
  for (final (side, angle, count) in [
    (first, reading.first!, 1),
    (second, reading.second!, relation == AngleRelation.supplementary ? 2 : 1),
  ]) {
    final v = angle.vertex.position;
    final a = angle.arm1.position;
    final b = angle.arm2.position;
    if (v == null) continue;
    if (a != null) marks.add(StrokeMark(side, v, a));
    if (b != null) marks.add(StrokeMark(side, v, b));
    if (a != null && b != null && relation != null) {
      marks.add(ArcMark(side, v, a, b, count: count));
    }
  }
}

/// The turn from the line through `at[o], at[o+1]` to the line through
/// `at[o+2], at[o+3]`: both lines as named, dashed on to where they
/// cross, and there [count] arcs in the sector swept anticlockwise from
/// the first to the second. Lines that do not cross get no arc.
void _turn(
  List<ProofMark> marks,
  StatementSide side,
  List<Vec2?> at,
  int o,
  int count,
) {
  final a = at[o], b = at[o + 1], c = at[o + 2], d = at[o + 3];
  if (a != null && b != null) marks.add(StrokeMark(side, a, b));
  if (c != null && d != null) marks.add(StrokeMark(side, c, d));
  if (a == null || b == null || c == null || d == null) return;
  final x = _meet(a, b, c, d);
  if (x == null) return;
  _reach(marks, side, a, b, x);
  _reach(marks, side, c, d, x);
  final from = _farther(x, a, b) - x;
  final along = d - c;
  if (from.normSquared == 0 || along.normSquared == 0) return;
  final u = from.normalized();
  var sweep = math.atan2(u.cross(along), u.dot(along));
  if (sweep < 0) sweep += math.pi;
  if (sweep < 1e-9 || math.pi - sweep < 1e-9) return;
  final v = u.rotated(sweep);
  // An arm of the sector the named points do not cover is dashed in.
  if (!_covers(x, v, c, d)) marks.add(StubMark(side, x, x + v));
  marks.add(ArcMark(side, x, x + u, x + v, count: count));
}

/// Whether the segment `cd` runs from [x] in the direction [v]: an end
/// of it lies on that side of [x].
bool _covers(Vec2 x, Vec2 v, Vec2 c, Vec2 d) {
  final reach = math.max((c - x).dot(v), (d - x).dot(v));
  return reach > 1e-9 * math.max(1, (d - c).norm);
}

/// A dashed stroke from the segment `ab` on to [x], when [x] is on its
/// line beyond one of its ends.
void _reach(List<ProofMark> marks, StatementSide side, Vec2 a, Vec2 b, Vec2 x) {
  final ab = b - a;
  final t = (x - a).dot(ab) / ab.normSquared;
  if (t < 0) marks.add(StrokeMark(side, a, x, dashed: true));
  if (t > 1) marks.add(StrokeMark(side, b, x, dashed: true));
}

/// Whichever of [a] and [b] is farther from [x].
Vec2 _farther(Vec2 x, Vec2 a, Vec2 b) =>
    (a - x).normSquared >= (b - x).normSquared ? a : b;

/// Where the lines `ab` and `cd` cross, or null when they are parallel
/// or one of them is no line.
Vec2? _meet(Vec2 a, Vec2 b, Vec2 c, Vec2 d) {
  final r = b - a;
  final s = d - c;
  final cross = r.cross(s);
  if (cross.abs() <= 1e-12 * r.norm * s.norm || cross == 0) return null;
  final t = (c - a).cross(s) / cross;
  return a + r * t;
}

/// The two of [points] farthest apart, or null with fewer than two
/// distinct ones.
(Vec2, Vec2)? _extremes(List<Vec2> points) {
  (Vec2, Vec2)? best;
  var span = 0.0;
  for (var i = 0; i < points.length; i++) {
    for (var j = i + 1; j < points.length; j++) {
      final d = points[i].squaredDistanceTo(points[j]);
      if (d > span) {
        span = d;
        best = (points[i], points[j]);
      }
    }
  }
  return best;
}

/// The circle through the first three of [points] that are not on one
/// line, or null when there is none.
({Vec2 centre, double radius})? _circleThrough(List<Vec2> points) {
  for (var i = 0; i < points.length; i++) {
    for (var j = i + 1; j < points.length; j++) {
      for (var k = j + 1; k < points.length; k++) {
        final a = points[i], b = points[j], c = points[k];
        final ab = b - a, ac = c - a;
        final cross = ab.cross(ac);
        if (cross.abs() <= 1e-12 * ab.norm * ac.norm || cross == 0) continue;
        final p = ab.normSquared, q = ac.normSquared;
        final centre =
            a +
            Vec2(
              (ac.y * p - ab.y * q) / (2 * cross),
              (ab.x * q - ac.x * p) / (2 * cross),
            );
        return (centre: centre, radius: centre.distanceTo(a));
      }
    }
  }
  return null;
}
