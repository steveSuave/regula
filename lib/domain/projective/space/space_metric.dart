/// The Euclidean constructions of space: perpendiculars and parallels.
///
/// Join and meet (`Point3.join`, `Line3.joinPoint`, `Plane3.meet`,
/// `Line3.meetPlane`) are projective and need no metric. These four do:
/// they read a plane's normal or a line's direction as a direction of
/// Euclidean space, which is why space objects need a Euclidean document.
library;

import 'dart:math' as math;

import '../../math/vec3.dart';
import '../tolerances.dart';
import 'line3.dart';
import 'plane3.dart';
import 'plane_frame.dart';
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

/// How far from parallel two directions may be, as the sine of the
/// angle between them, and still be parallel to the distances of space
/// (intent 017): the kernel's own tolerance for two points being one
/// point, asked of two points at infinity.
///
/// **Why a distance cannot ask for exactly parallel.** The edges of a
/// cube are parallel on paper, and in the machine to within the
/// rounding of the rotations and translations that made its corners.
/// One bit off, an exact test sends the reader to a common
/// perpendicular some 10¹⁶ away, and the number that comes back from
/// there is noise: on `main` before this, 2 to 8 of the 18 pairs of
/// parallel edges of a tool-built cube read 0, or more than the gap.
/// The choice inside the band is between the gap and noise, not
/// between the gap and the truth.
///
/// **What it covers.** Measured on tool-built cubes of sizes 10⁻² to
/// 10³, in the base plane and in tilted planes, the sine between
/// directions that are parallel on paper is at most about 2·10⁻¹⁶
/// times the positions' size over the solid's, and 3·10⁻¹⁰ at a ratio
/// of 10⁶. So the band holds a solid out to a million times its own
/// size from the origin. Beyond that the positions themselves have
/// fewer than ten digits left for the solid, and it fails as
/// everything there does.
///
/// **What it does not cover.** Anything drawn or dragged: the smallest
/// angle a drag can leave between two lines is a pixel over the line's
/// length on screen, 10⁻⁴ at best, five orders above this. Outside the
/// band nothing is rounded, and two lines a hair from parallel are as
/// close as they really get.
const double directionRoundingBand = projectiveEpsilon;

/// Whether the directions [u] and [v] are parallel to rounding
/// ([directionRoundingBand]), in either sense. False when either is
/// zero.
bool parallelToRounding(Vec3 u, Vec3 v) {
  final scale = u.normSquared * v.normSquared;
  return scale > 0 &&
      u.cross(v).normSquared <=
          directionRoundingBand * directionRoundingBand * scale;
}

/// Whether the direction [direction] is square to [normal] to rounding
/// ([directionRoundingBand]): a line along it is parallel to a plane
/// with that normal. False when either is zero.
bool squareToRounding(Vec3 direction, Vec3 normal) {
  final scale = direction.normSquared * normal.normSquared;
  if (!(scale > 0)) {
    return false;
  }
  final across = direction.dot(normal);
  return across * across <=
      directionRoundingBand * directionRoundingBand * scale;
}

/// The common perpendicular of two lines of space: its foot on each and
/// its length, which is the distance between the lines.
///
/// Lines that meet have both feet where they meet and distance 0.
/// Lines **parallel to rounding** ([parallelToRounding]) have no one
/// common perpendicular; the gap between them is read at [l]'s anchor.
/// Lines a hair from parallel, outside that band, are not that case:
/// their common perpendicular is far away, and the distance there can
/// be much smaller than the gap where they are drawn. That is the
/// truth about them and it is what this answers (near-degenerate input
/// gives real, faraway geometry). Null when either is not a finite
/// line.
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
  if (parallelToRounding(d1, d2)) {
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

/// The foot of the perpendicular from [p] to [l]: the point of the line
/// nearest [p]. Null when [l] is not a finite line.
Vec3? footOnLine(Vec3 p, Line3 l) {
  final on = l.anchor;
  if (on == null) {
    return null;
  }
  final d = l.direction;
  final foot = on + d * ((p - on).dot(d) / d.normSquared);
  return _finite(foot) ? foot : null;
}

/// The gap between two planes that are parallel to rounding
/// ([parallelToRounding] of their normals): the perpendicular from
/// [from], a point of [q], to its foot [onP] on [p], and its length.
/// Null when the planes are not parallel: they meet, and are at
/// distance 0 along a whole line ([planesCommonPoint]).
({Vec3 onP, Vec3 onQ, double distance})? planeGap(
  PlaneFrame p,
  PlaneFrame q,
  Vec3 from,
) {
  if (!parallelToRounding(p.normal, q.normal)) {
    return null;
  }
  final height = p.heightOf(from);
  return (onP: from - p.normal * height, onQ: from, distance: height.abs());
}

/// The point nearest [near] of the line two planes share, or null when
/// they share no finite line: where a distance of 0 between two planes
/// that meet is printed.
Vec3? planesCommonPoint(PlaneFrame p, PlaneFrame q, Vec3 near) =>
    footOnLine(near, p.plane.meet(q.plane));

/// The gap between a line and a plane it is parallel to, to rounding
/// ([squareToRounding]): the perpendicular from [from], a point of the
/// line, to its foot on the plane, and its length. Null when the line
/// is not parallel to the plane: it meets it, and is at distance 0
/// there.
({Vec3 onLine, Vec3 onPlane, double distance})? linePlaneGap(
  Line3 l,
  PlaneFrame p,
  Vec3 from,
) {
  if (!squareToRounding(l.direction, p.normal)) {
    return null;
  }
  final height = p.heightOf(from);
  return (
    onLine: from,
    onPlane: from - p.normal * height,
    distance: height.abs(),
  );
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

/// The area of the curved side of a cylinder, right or oblique (intent
/// 017): of base radius [radius], with its far end [height] above the
/// base plane and [lean] to the side along it.
///
/// The side is swept by a segment equal to the axis as its foot goes
/// round the rim, so the area is `r · ∫₀^2π √(h² + d² cos² t) dt`,
/// which is `4 r √(h² + d²) · E(k)` with `k² = d² ⁄ (h² + d²)`: the
/// complete elliptic integral of the second kind, taken by the
/// arithmetic-geometric mean and exact to rounding. Upright that is
/// `2π r h`; flat, with the far end in the base's plane, `4 r d`, the
/// strip the rim sweeps there and back.
double cylinderLateralArea(double radius, double height, double lean) {
  final h = height.abs();
  final d = lean.abs();
  final slant = math.sqrt(h * h + d * d);
  if (slant == 0) {
    return 0;
  }
  if (h == 0) {
    return 4 * radius * d;
  }
  // Gauss's iteration from (1, k′) with c₀ = k: K = π ⁄ 2a, and
  // E = K · (1 − Σ 2ⁿ⁻¹ cₙ²).
  var a = 1.0;
  var b = h / slant;
  var c = d / slant;
  var sum = c * c / 2;
  var weight = 1.0;
  for (var i = 0; i < 40 && c.abs() > 1e-17 * a; i++) {
    final mean = (a + b) / 2;
    c = (a - b) / 2;
    b = math.sqrt(a * b);
    a = mean;
    sum += weight * c * c;
    weight *= 2;
  }
  return 4 * radius * slant * (math.pi / (2 * a)) * (1 - sum);
}

/// How many points [coneLateralArea] stops doubling at. A cone nearly
/// flat with its apex outside its base has an integrand with two
/// near-corners, and there this many points leave an error of about
/// 10⁻⁹ of the area; everywhere else the sum has converged to rounding
/// long before.
const int coneLateralAreaCap = 1 << 14;

/// The area of the curved side of a cone, right or oblique (intent
/// 017): of base radius [radius], with its apex [height] above the
/// base plane and [lean] to the side of the base's centre along it.
///
/// The side is the triangles from the apex to the rim, so the area is
/// `(r ⁄ 2) · ∫₀^2π √(h² + (r − d cos t)²) dt`. Upright that is
/// `π r √(r² + h²)`. Leaning it is no one standard integral, and is
/// summed: the integrand is smooth and periodic, so the trapezoid rule
/// converges geometrically, and the points are doubled until two sums
/// agree to rounding or [coneLateralAreaCap] is reached. A flat cone,
/// its apex in the base's plane, has corners in the integrand and a
/// closed form instead: the disc, plus what the apex adds when it is
/// outside it.
double coneLateralArea(double radius, double height, double lean) {
  final r = radius;
  final h = height.abs();
  final d = lean.abs();
  if (h == 0) {
    if (d <= r) {
      return math.pi * r * r;
    }
    final alpha = math.acos(r / d);
    return r * (2 * d * math.sin(alpha) + r * (math.pi - 2 * alpha));
  }
  if (d == 0) {
    return math.pi * r * math.sqrt(r * r + h * h);
  }
  double f(double t) {
    final across = r - d * math.cos(t);
    return math.sqrt(h * h + across * across);
  }

  // The integrand is even about t = 0, so half the turn is summed, at
  // midpoints: for a periodic integrand the midpoint and the trapezoid
  // sums are the same rule, shifted.
  double sumAt(int n) {
    var total = 0.0;
    final step = math.pi / n;
    for (var i = 0; i < n; i++) {
      total += f((i + 0.5) * step);
    }
    return total * step * 2;
  }

  var n = 32;
  var integral = sumAt(n);
  while (n < coneLateralAreaCap) {
    n *= 2;
    final finer = sumAt(n);
    final settled = (finer - integral).abs() <= 1e-13 * finer;
    integral = finer;
    if (settled) {
      break;
    }
  }
  return r / 2 * integral;
}
