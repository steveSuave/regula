import 'dart:math' as math;

import '../../math/circle_eq.dart';
import '../../math/vec2.dart';
import '../../projective/absolute.dart';
import '../../projective/complex.dart';
import '../../projective/conic_matrix.dart';
import '../geo_object.dart';
import 'sphere_meet_plane.dart';

/// The circle two spheres meet in (intent 019), on the sheet of the plane
/// they share, about its origin.
///
/// **Total, as a plane's cut of a sphere is** (`SphereSectionCircle`).
/// The squared radius is a real number for any two spheres with two
/// centres, negative while they do not meet, and the conic carries it. So
/// a line of the plane keeps its two meets with this circle through the
/// places where the spheres are apart. [circle], what is drawn and glued
/// to, is there while the squared radius is positive: spheres that only
/// touch have no circle.
class SphereMeetCircle extends GeoCircle {
  SphereMeetCircle({required super.id, required this.plane, super.attributes}) {
    recompute();
  }

  final SphereMeetPlane plane;

  ConicMatrix? _conic;
  CircleEq? _circle;

  @override
  ConicMatrix? get conic => _conic;

  @override
  CircleEq? get circle => _circle;

  @override
  Sheet get sheet => Sheet.of(plane);

  /// A circle with no real points has nothing to draw, whatever its
  /// conic classifies as.
  @override
  bool get isDefined => _circle != null;

  @override
  List<GeoObject> get parents => [plane];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _conic = null;
    _circle = null;
    final meet = plane.meet;
    if (meet == null || !absolute.isEuclidean) {
      return;
    }
    _conic = ConicMatrix(
      Complex.one,
      Complex.zero,
      Complex.one,
      Complex.zero,
      Complex.zero,
      Complex(-meet.radiusSquared),
    );
    if (meet.radiusSquared > 0) {
      _circle = CircleEq(Vec2.zero, math.sqrt(meet.radiusSquared));
    }
  }
}
