/// The Euclidean constructions of space: perpendiculars and parallels.
///
/// Join and meet (`Point3.join`, `Line3.joinPoint`, `Plane3.meet`,
/// `Line3.meetPlane`) are projective and need no metric. These four do:
/// they read a plane's normal or a line's direction as a direction of
/// Euclidean space, which is why space objects need a Euclidean document.
library;

import 'dart:math' as math;

import '../../math/vec3.dart';
import 'line3.dart';
import 'plane3.dart';
import 'point3.dart';

/// The line through [p] perpendicular to [plane]. The zero line when
/// [plane] has no normal (the plane at infinity) or [p] is itself the
/// normal's point at infinity.
Line3 perpendicularLineToPlane(Point3 p, Plane3 plane) =>
    p.join(Point3.direction(plane.normal));

/// The line through [p] parallel to [line]. The zero line when [p] is
/// the line's own point at infinity.
Line3 parallelLineThrough(Point3 p, Line3 line) => p.join(line.directionPoint);

/// The midpoint of two points: the affine midpoint of two finite points,
/// and the point at infinity itself when one of them is at infinity (the
/// affine limit, as the planar `midpointOf` answers).
Point3 midpoint3(Point3 a, Point3 b) {
  final sum = a.xyz * b.w + b.xyz * a.w;
  return Point3(sum.x, sum.y, sum.z, 2 * a.w * b.w);
}

/// The plane through [p] perpendicular to [line]. The zero plane when
/// [line] has no direction and [p] is at infinity.
Plane3 perpendicularPlaneToLine(Point3 p, Line3 line) {
  final n = line.direction * p.w;
  return Plane3(n.x, n.y, n.z, -line.direction.dot(p.xyz));
}

/// The plane through [p] parallel to [plane].
Plane3 parallelPlaneThrough(Point3 p, Plane3 plane) {
  final n = plane.normal * p.w;
  return Plane3(n.x, n.y, n.z, -plane.normal.dot(p.xyz));
}

/// The angle between two vectors, in [0, π]; null when either is zero.
///
/// `atan2` of the cross and the dot, not `acos` of the cosine: `acos`
/// loses half its digits near 0 and π, and the readings of a figure are
/// asked for to more than that (intent 004, milestone 4).
double? angleBetween(Vec3 u, Vec3 v) {
  if (u.isZero || v.isZero) {
    return null;
  }
  return math.atan2(u.cross(v).norm, u.dot(v));
}

/// The angle between two lines of space, skew or not: the angle between
/// their directions, folded to [0, π/2] because a line has no sense.
/// Null when either is not a finite line.
double? lineLineAngle(Line3 l, Line3 m) {
  if (l.direction.isZero || m.direction.isZero) {
    return null;
  }
  return math.atan2(
    l.direction.cross(m.direction).norm,
    l.direction.dot(m.direction).abs(),
  );
}

/// The angle between a line and a plane: between the line and its foot
/// in the plane, in [0, π/2]. It is the complement of the angle between
/// the line and the normal. Null when either is not finite.
double? linePlaneAngle(Line3 l, Plane3 p) {
  final n = p.normal;
  if (l.direction.isZero || n.isZero) {
    return null;
  }
  return math.atan2(l.direction.dot(n).abs(), l.direction.cross(n).norm);
}

/// The two arms of a dihedral angle: unit vectors perpendicular to the
/// line the planes share, one in each plane, on the sides [s1] and [s2]
/// (each +1 or −1) of that line.
///
/// With `ℓ = n₁ × n₂` the direction of the common line, the arm in
/// plane *i* is `sᵢ · (nᵢ × ℓ)`, normalized. A plane's normal is part
/// of what the plane is, so a pair of signs names one of the four wedges
/// for as long as the planes are not parallel. Null when they are
/// parallel or equal, or either is not finite: there is no common line
/// to open a wedge on.
({Vec3 arm1, Vec3 arm2})? dihedralArms(Plane3 p, Plane3 q, int s1, int s2) {
  final along = p.normal.cross(q.normal);
  final a1 = p.normal.cross(along).normalizedOrNull;
  final a2 = q.normal.cross(along).normalizedOrNull;
  if (a1 == null || a2 == null) {
    return null;
  }
  return (arm1: a1 * s1.toDouble(), arm2: a2 * s2.toDouble());
}

/// The common perpendicular of two lines of space: its foot on each and
/// its length, which is the distance between the lines.
///
/// Lines that meet have both feet where they meet and distance 0.
/// **Exactly** parallel lines have no one common perpendicular; the gap
/// between them is read at [l]'s anchor. Lines a hair from parallel are
/// not that case: their common perpendicular is far away, and the
/// distance there can be much smaller than the gap where they are
/// drawn. That is the truth about them and it is what this answers
/// (near-degenerate input gives real, faraway geometry). Null when
/// either is not a finite line.
({Vec3 foot1, Vec3 foot2, double distance})? commonPerpendicular(
  Line3 l,
  Line3 m,
) {
  final p1 = l.anchor;
  final p2 = m.anchor;
  if (p1 == null || p2 == null) {
    return null;
  }
  final d1 = l.direction;
  final d2 = m.direction;
  final n = d1.cross(d2);
  final n2 = n.normSquared;
  final between = p2 - p1;
  if (n2 == 0) {
    final foot2 = p2 - d2 * (between.dot(d2) / d2.normSquared);
    return (foot1: p1, foot2: foot2, distance: p1.distanceTo(foot2));
  }
  final foot1 = p1 + d1 * (between.cross(d2).dot(n) / n2);
  final foot2 = p2 + d2 * (between.cross(d1).dot(n) / n2);
  if (!_finite(foot1) || !_finite(foot2)) {
    return null;
  }
  return (foot1: foot1, foot2: foot2, distance: foot1.distanceTo(foot2));
}

bool _finite(Vec3 p) => p.x.isFinite && p.y.isFinite && p.z.isFinite;

/// The vector area of a closed loop of points of space: half the sum of
/// the cross products of consecutive vertices, taken from the first
/// vertex so that a loop far from the origin loses no digits.
///
/// For a planar loop it is the loop's area times its unit normal, the
/// normal on the side the loop runs counter-clockwise from; its
/// magnitude is the area, and the shoelace sum is this in a plane's own
/// coordinates. For a loop that is not planar it is still a vector:
/// the magnitude is the area of the loop's shadow on the plane square
/// to it, which is the largest shadow the loop casts, and it goes
/// continuously to the area as the loop flattens. Nothing here asks
/// whether the loop is planar. Zero for fewer than three vertices.
Vec3 vectorArea(List<Vec3> loop) {
  var sum = Vec3.zero;
  if (loop.length < 3) {
    return sum;
  }
  final from = loop.first;
  for (var i = 1; i + 1 < loop.length; i++) {
    sum += (loop[i] - from).cross(loop[i + 1] - from);
  }
  return sum * 0.5;
}
