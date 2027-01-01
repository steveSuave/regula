import 'dart:math' as math;

import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../complex.dart';
import '../conic_matrix.dart';
import 'pivoted_solve.dart';
import 'plane_frame.dart';
import 'section.dart' show sectionMergeEpsilon;
import 'space_metric.dart' show vectorArea;

/// What two spheres share: see [Sphere3.meetSphere].
typedef SphereMeet = ({PlaneFrame frame, double radiusSquared});

/// A sphere of space: a centre and a squared radius (intent 004,
/// milestone 5).
///
/// Real, like the rest of the space kernel. The squared radius is what
/// is carried because it is what every meet reads, and because a plane's
/// cut of a sphere has a squared radius of its own that may be negative
/// (see [sectionIn]).
class Sphere3 {
  const Sphere3(this.centre, this.radiusSquared);

  /// The sphere about [centre] through [through].
  Sphere3.through(this.centre, Vec3 through)
    : radiusSquared = (through - centre).normSquared;

  /// The sphere through all of [points], four or more, or null when there
  /// is none (intent 019).
  ///
  /// Two questions are asked, both at the scale of rounding,
  /// [sectionMergeEpsilon] of the coordinates' extent, as `sectionLoops`
  /// asks when two cuts are one corner. Are the points in one plane? Then
  /// they have no sphere; a hair out of it they have a very large one.
  /// And are the points past the fourth on the sphere of the others?
  ///
  /// The four are chosen to be the farthest apart (`pivotedSolve`), so an
  /// error in one of them reaches the others unmagnified however flat the
  /// figure is, and what is asked of the others is their distance from the
  /// surface. The harness of intent 019 put true figures at 3e-15 of the
  /// extent.
  static Sphere3? throughPoints(List<Vec3> points) {
    if (points.length < 4) {
      return null;
    }
    final slack = sectionMergeEpsilon * _extent(points);
    // From the first point a, the centre a + o has 2 (p − a) · o = |p − a|²
    // for every other point p.
    final from = points.first;
    final arms = [for (final point in points.skip(1)) point - from];
    final solution = pivotedSolve(
      [
        for (final arm in arms) [arm.x, arm.y, arm.z],
      ],
      [for (final arm in arms) arm.normSquared / 2],
      flat: slack,
    );
    if (solution == null) {
      return null;
    }
    final offset = Vec3(solution[0], solution[1], solution[2]);
    final radius = offset.norm;
    for (final arm in arms) {
      // The point's distance from the surface: its power over the sum of
      // the two lengths whose difference it is.
      final power = arm.normSquared - 2 * arm.dot(offset);
      if (power.abs() > slack * ((arm - offset).norm + radius)) {
        return null;
      }
    }
    return Sphere3(from + offset, offset.normSquared);
  }

  /// The sphere that touches every face of the solid with these
  /// [vertices] and [loops] from inside, or null when there is none
  /// (intent 019).
  ///
  /// Each face says one linear thing of the centre and the radius: the
  /// centre's height over the face, on the side of the solid, is the
  /// radius. Four faces are solved, chosen as [throughPoints] chooses
  /// corners, and the rest are asked, at the same scale: how far each is
  /// from touching.
  ///
  /// **Inside is where the other corners are**, so no face needs an
  /// outward side. A face with corners on both sides of it belongs to a
  /// solid with a dent, and that has no such sphere: two of its faces
  /// would touch it past the edge they share. A solid with all its corners
  /// in one plane has none either. In a convex solid the sphere, being on
  /// the inner side of every face, touches each within the face itself.
  static Sphere3? insideFaces(List<Vec3> vertices, List<List<int>> loops) {
    if (vertices.length < 4 || loops.length < 4) {
      return null;
    }
    final slack = sectionMergeEpsilon * _extent(vertices);
    final from = vertices.first;
    final rows = <List<double>>[];
    final values = <double>[];
    for (final loop in loops) {
      final corners = [for (final i in loop) vertices[i] - from];
      final across = vectorArea(corners).normalizedOrNull;
      if (across == null) {
        return null;
      }
      final middle =
          corners.reduce((sum, corner) => sum + corner) /
          corners.length.toDouble();
      var low = 0.0;
      var high = 0.0;
      for (final vertex in vertices) {
        final height = (vertex - from - middle).dot(across);
        low = math.min(low, height);
        high = math.max(high, height);
      }
      final inward = high >= -low ? across : -across;
      if (math.min(high, -low) > slack || math.max(high, -low) <= slack) {
        return null;
      }
      // inward · (o − middle) = r, with o the centre from the first corner.
      rows.add([inward.x, inward.y, inward.z, -1]);
      values.add(inward.dot(middle));
    }
    final solution = pivotedSolve(rows, values, flat: sectionMergeEpsilon);
    if (solution == null) {
      return null;
    }
    final offset = Vec3(solution[0], solution[1], solution[2]);
    final radius = solution[3];
    if (!(radius > slack)) {
      return null;
    }
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final height =
          row[0] * offset.x + row[1] * offset.y + row[2] * offset.z - values[i];
      if ((height - radius).abs() > slack) {
        return null;
      }
    }
    return Sphere3(from + offset, radius * radius);
  }

  static double _extent(Iterable<Vec3> points) => points.fold(
    0,
    (extent, p) =>
        math.max(extent, math.max(p.x.abs(), math.max(p.y.abs(), p.z.abs()))),
  );

  final Vec3 centre;
  final double radiusSquared;

  double get radius => math.sqrt(radiusSquared);

  /// The volume enclosed: 4⁄3 π r³.
  double get volume => 4 / 3 * math.pi * radiusSquared * radius;

  /// The area of the surface: 4π r².
  double get surfaceArea => 4 * math.pi * radiusSquared;

  /// Where the line through [origin] along the unit [direction] meets
  /// the sphere: the two parameters `t`, the smaller first, with the
  /// points at `origin + direction · t`.
  ///
  /// Null when the line misses: space is real, and a line that misses
  /// has no meet. A tangent line has the two equal, which is one point
  /// twice and a value.
  (double, double)? meetLine(Vec3 origin, Vec3 direction) {
    final from = origin - centre;
    // |from + d t|² = r², with |d| = 1: t² + 2 b t + c = 0.
    final b = from.dot(direction);
    // The squared distance from the centre to the line, taken off the
    // perpendicular part, not as |from|² − b²: far from the origin of the
    // parameter that difference loses every digit.
    final across = from - direction * b;
    final discriminant = radiusSquared - across.normSquared;
    if (discriminant < 0 || discriminant.isNaN) {
      return null;
    }
    final root = math.sqrt(discriminant);
    return (-b - root, -b + root);
  }

  /// The point of the sphere a pointer is on (intent 022): the pointer
  /// is the line through [origin] along the unit [towardsViewer], which
  /// is what a pointer is in a view with no perspective.
  ///
  /// Where the line meets the sphere there are two points, and [near]
  /// picks the one on the viewer's side or the other. Where it misses,
  /// the answer is the point of the outline nearest the line. The two
  /// agree on the outline, so a point dragged across it does not jump,
  /// and a point dragged off the sphere and back is on the side it left.
  ///
  /// Null for a sphere of no radius, and for a line through the centre
  /// of one that it cannot meet, which is no line at all.
  Vec3? pointUnder(Vec3 origin, Vec3 towardsViewer, {required bool near}) {
    if (!(radiusSquared > 0)) {
      return null;
    }
    final from = origin - centre;
    final across = from - towardsViewer * from.dot(towardsViewer);
    final inside = radiusSquared - across.normSquared;
    if (inside >= 0) {
      final depth = math.sqrt(inside);
      return centre + across + towardsViewer * (near ? depth : -depth);
    }
    final outward = across.normalizedOrNull;
    return outward == null ? null : centre + outward * radius;
  }

  /// The centre of the cut by [frame]'s plane, in the plane's
  /// coordinates, and its squared radius `r² − d²`, with `d` the
  /// centre's height over the plane.
  ///
  /// **Total.** A plane that misses the sphere cuts it in a circle of
  /// negative squared radius: no real points, and a real number all the
  /// same.
  ({Vec2 centre, double radiusSquared}) sectionOf(PlaneFrame frame) {
    final height = frame.heightOf(centre);
    return (
      centre: frame.pull(centre),
      radiusSquared: radiusSquared - height * height,
    );
  }

  /// The cut by [frame]'s plane as a conic of the plane's own
  /// coordinates: `x² + y² − 2ax − 2by + (a² + b² − ρ²) = 0`.
  ///
  /// The planar kernel is complex and carries a circle with no real
  /// points as it carries any conic, so a line of the plane has its two
  /// meets with this one whether or not the plane reaches the sphere —
  /// the standing rule, that the projective value is total and only its
  /// projection is nullable.
  ConicMatrix sectionIn(PlaneFrame frame) {
    final cut = sectionOf(frame);
    final a = cut.centre.x;
    final b = cut.centre.y;
    return ConicMatrix(
      Complex.one,
      Complex.zero,
      Complex.one,
      Complex(-a),
      Complex(-b),
      Complex(a * a + b * b - cut.radiusSquared),
    );
  }

  /// Where this sphere and [other] meet: the plane they share and the
  /// squared radius of the circle in it, about the frame's origin (intent
  /// 019). Null when the two have one centre.
  ///
  /// **Total**, as [sectionOf] is: spheres that do not meet share a plane
  /// all the same, and the squared radius is negative. The normal runs
  /// from this centre to the other's.
  ///
  /// **It is read from the smaller sphere.** The larger one's part is a
  /// difference of squares of its radius: at a radius of 1e6 beside one of
  /// a few units that leaves two digits of the squared radius, and at 1e9
  /// none.
  SphereMeet? meetSphere(Sphere3 other) {
    final between = other.centre - centre;
    final apart = between.norm;
    if (!(apart > 0) || !apart.isFinite) {
      return null;
    }
    final fromThis = radiusSquared <= other.radiusSquared;
    final small = fromThis ? this : other;
    final large = fromThis ? other : this;
    final r = small.radius;
    final toLarge = between / (fromThis ? apart : -apart);
    // How far the plane is from the smaller centre, towards the larger.
    final along =
        ((apart - large.radius) * (apart + large.radius) +
            small.radiusSquared) /
        (2 * apart);
    final frame = PlaneFrame.horizontal(
      small.centre + toLarge * along,
      between,
    );
    if (frame == null || !along.isFinite) {
      return null;
    }
    return (frame: frame, radiusSquared: (r - along) * (r + along));
  }

  @override
  String toString() => 'Sphere3($centre, r² = $radiusSquared)';
}
