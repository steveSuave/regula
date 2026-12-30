import 'dart:math' as math;

import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../complex.dart';
import '../conic_matrix.dart';
import 'plane_frame.dart';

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

  @override
  String toString() => 'Sphere3($centre, r² = $radiusSquared)';
}
