/// A triangle on a sphere: three corners joined by the shorter arcs of
/// great circles (intent 031, stage B). A view struct, like `Sphere3`:
/// what is read of it is computed from the three directions and never
/// stored.
library;

import 'dart:math' as math;

import '../../math/vec3.dart';

class SphereTriangle {
  const SphereTriangle._(this.centre, this.radius, this.a, this.b, this.c);

  /// The triangle on the sphere about [centre] of [radius] whose corners
  /// are in the directions of [a], [b] and [c] from the centre, or null
  /// when it has no inside: the radius is not a positive number, a corner
  /// is at the centre, or the three are **exactly** on one great circle.
  /// Near that the triangle is real: a sliver, or nearly a hemisphere.
  static SphereTriangle? of({
    required Vec3 centre,
    required double radius,
    required Vec3 a,
    required Vec3 b,
    required Vec3 c,
  }) {
    final ua = a.normalizedOrNull;
    final ub = b.normalizedOrNull;
    final uc = c.normalizedOrNull;
    if (ua == null || ub == null || uc == null || !(radius > 0)) {
      return null;
    }
    if (!radius.isFinite || ua.dot(ub.cross(uc)) == 0) {
      return null;
    }
    return SphereTriangle._(centre, radius, ua, ub, uc);
  }

  final Vec3 centre;
  final double radius;

  /// The corners, as unit directions from the centre.
  final Vec3 a;
  final Vec3 b;
  final Vec3 c;

  List<Vec3> get corners => [a, b, c];

  /// Which way round the corners run, seen from outside: 1 or -1.
  double get _turn => a.dot(b.cross(c)) < 0 ? -1 : 1;

  /// The angle excess, the three angles less a half turn: between 0 and
  /// a full turn. No angle is computed on the way, so a thin triangle
  /// loses nothing.
  double get excess =>
      2 *
      math.atan2(a.dot(b.cross(c)).abs(), 1 + a.dot(b) + b.dot(c) + c.dot(a));

  /// The excess times the squared radius.
  double get area => excess * radius * radius;

  /// The angle at corner [index] (0, 1 or 2), between the tangents there
  /// of the two sides that meet in it.
  double angleAt(int index) {
    final at = corners[index];
    final p = corners[(index + 1) % 3];
    final q = corners[(index + 2) % 3];
    final tp = p - at * at.dot(p);
    final tq = q - at * at.dot(q);
    return math.atan2(tp.cross(tq).norm, tp.dot(tq));
  }

  /// Whether the point of the sphere in [direction] from the centre is in
  /// the triangle, its sides included: on the third corner's side of each
  /// side's plane.
  bool contains(Vec3 direction) {
    final turn = _turn;
    return turn * direction.dot(a.cross(b)) >= 0 &&
        turn * direction.dot(b.cross(c)) >= 0 &&
        turn * direction.dot(c.cross(a)) >= 0;
  }

  /// The corner nearest to [direction], as an index.
  int nearestCorner(Vec3 direction) {
    var best = 0;
    for (var i = 1; i < 3; i++) {
      if (direction.dot(corners[i]) > direction.dot(corners[best])) {
        best = i;
      }
    }
    return best;
  }

  /// The part of the triangle that faces [towards], a direction: the
  /// points of it with `(point − centre) · towards ≥ 0`. The triangle
  /// cut by the great circle square to [towards].
  ///
  /// Handed over as points of space along its edge, in order, close
  /// enough together that the chords between them are the edge to a
  /// fraction of a pixel (one every [step] radians at most). Empty when
  /// no part of the triangle faces that way.
  ///
  /// Both the sides and the cut are great circles, and a triangle whose
  /// sides are shorter arcs is within a half sphere, so the part is a
  /// region with at most four corners whose edges are shorter arcs too.
  List<Vec3> partFacing(Vec3 towards, {double step = math.pi / 90}) {
    final view = towards.normalizedOrNull;
    if (view == null) {
      return const [];
    }
    final kept = <Vec3>[];
    final all = corners;
    for (var i = 0; i < 3; i++) {
      final from = all[i];
      final to = all[(i + 1) % 3];
      final fromIn = from.dot(view) >= 0;
      final toIn = to.dot(view) >= 0;
      if (fromIn) {
        kept.add(from);
      }
      if (fromIn != toIn) {
        // Where the side's great circle meets the cut: two opposite
        // places, and the one between the two ends is the one nearer to
        // both.
        final meet = from.cross(to).cross(view).normalizedOrNull;
        if (meet != null) {
          kept.add(meet.dot(from + to) < 0 ? -meet : meet);
        }
      }
    }
    if (kept.length < 3) {
      return const [];
    }
    return [
      for (var i = 0; i < kept.length; i++)
        ..._along(kept[i], kept[(i + 1) % kept.length], step),
    ];
  }

  /// Side [index] (0, 1 or 2), from corner [index] to the next, as
  /// points of space along it, both ends included, one every [step]
  /// radians at most.
  List<Vec3> side(int index, {double step = math.pi / 90}) {
    final to = corners[(index + 1) % 3];
    return [..._along(corners[index], to, step), centre + to * radius];
  }

  /// The middle of the region, a point of the sphere: where its name
  /// and its area are written.
  Vec3 get middle => centre + ((a + b + c).normalizedOrNull ?? a) * radius;

  /// The points of space along the shorter arc from the direction [from]
  /// to the direction [to], the first included and the last left out.
  List<Vec3> _along(Vec3 from, Vec3 to, double step) {
    final normal = from.cross(to);
    final between = math.atan2(normal.norm, from.dot(to));
    final across = normal.cross(from).normalizedOrNull;
    if (across == null) {
      return [centre + from * radius];
    }
    final count = math.max(1, (between / step).ceil());
    return [
      for (var k = 0; k < count; k++)
        centre +
            (from * math.cos(between * k / count) +
                    across * math.sin(between * k / count)) *
                radius,
    ];
  }
}
