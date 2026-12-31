import 'dart:math' as math;

import '../../math/circle_eq.dart';
import '../../projective/absolute.dart';
import '../../projective/conic_matrix.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The circle a plane cuts a sphere in (intent 004, milestone 5): a
/// circle on the plane's sheet, in the plane's coordinates, so every
/// planar tool takes it as any circle drawn there.
///
/// **The conic is total and the circle is not.** The cut has its centre
/// at the foot of the sphere's centre and squared radius `r² − d²`,
/// which is a real number whatever the plane does. Past the sphere it
/// is negative: a conic with real coefficients and no real points, which
/// the planar kernel carries as it carries two circles that do not meet.
/// So a line of the plane keeps its two meets with this circle, complex
/// while the plane misses the sphere and real again when it returns,
/// and tracing follows them through. [circle], what is drawn and
/// glued to, exists only while the squared radius is positive: a plane
/// that touches the sphere cuts no circle.
class SphereSectionCircle extends GeoCircle {
  SphereSectionCircle({
    required super.id,
    required this.sphere,
    this.plane,
    super.attributes,
  }) {
    recompute();
  }

  /// The cutting plane, or null for the base plane.
  final GeoPlane? plane;
  final GeoSphere sphere;

  ConicMatrix? _conic;
  CircleEq? _circle;

  @override
  ConicMatrix? get conic => _conic;

  @override
  CircleEq? get circle => _circle;

  @override
  Sheet get sheet => switch (plane) {
    null => Sheet.base,
    final plane => Sheet.of(plane),
  };

  /// A circle with no real points has nothing to draw, whatever its
  /// conic classifies as.
  @override
  bool get isDefined => _circle != null;

  @override
  List<GeoObject> get parents => [?plane, sphere];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _conic = null;
    _circle = null;
    final frame = sheet.frame;
    final ball = sphere.sphere3;
    if (frame == null || ball == null || !absolute.isEuclidean) {
      return;
    }
    final cut = ball.sectionOf(frame);
    if (!cut.radiusSquared.isFinite ||
        !cut.centre.x.isFinite ||
        !cut.centre.y.isFinite) {
      return;
    }
    // The section is found in the sheet's coordinates, and the kernel
    // writes it beside its origin.
    _conic = kernelOrigin.conicToKernel(ball.sectionIn(frame));
    if (cut.radiusSquared > 0) {
      _circle = CircleEq(cut.centre, math.sqrt(cut.radiusSquared));
    }
  }
}
