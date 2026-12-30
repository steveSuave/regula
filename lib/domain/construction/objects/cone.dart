import 'dart:math' as math;

import '../../math/round_shape.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';

/// The disc a round solid stands on: [base]'s circle carried from its
/// sheet into space, or null when [base] is not a whole circle lying in
/// a sheet.
///
/// An arc and a sector are not a whole turn, a conic that is no circle
/// has no radius, and a circle with no sheet (through a lifted point)
/// is not in a plane the solid could stand on. None of them is a base.
({Vec3 centre, Vec3 u, Vec3 v, double radius})? baseDiscOf(GeoCircle base) {
  if (base.angularExtent != null) {
    return null;
  }
  final circle = base.circle;
  final frame = base.sheet.frame;
  if (circle == null || frame == null) {
    return null;
  }
  final centre = frame.lift(circle.center);
  if (!(circle.radius > 0) ||
      !circle.radius.isFinite ||
      !centre.x.isFinite ||
      !centre.y.isFinite ||
      !centre.z.isFinite) {
    return null;
  }
  return (centre: centre, u: frame.u, v: frame.v, radius: circle.radius);
}

/// The cone over the circle [base] to [apex] (intent 004, milestone 5).
///
/// The base is a whole circle lying in a sheet ([baseDiscOf]); the apex
/// is any point of space. Over the centre the cone is right, anywhere
/// else it is oblique, and in the base's own plane it is flat: volume
/// zero, and still drawn, as a flat pyramid is.
///
/// Its one flat face is its base, which is the sheet the circle was
/// drawn in ([faceSheet]): working on a cone's base is working where
/// its circle is.
class Cone extends GeoRoundSolid {
  Cone({
    required super.id,
    required this.base,
    required this.apex,
    super.attributes,
  }) {
    recompute();
  }

  final GeoCircle base;
  final GeoPoint apex;

  ConeShape? _shape;

  @override
  ConeShape? get shape => _shape;

  /// A third of the base times the height, the height being the apex's
  /// distance from the base plane: true of an oblique cone too.
  @override
  double? get volume => switch (_shape) {
    null => null,
    final cone => math.pi * cone.radius * cone.radius * cone.height.abs() / 3,
  };

  /// The side, right or oblique (`coneLateralArea`), from the apex's
  /// height over the base plane and how far it leans along it.
  @override
  double? get lateralArea => switch (_shape) {
    null => null,
    final cone => coneLateralArea(cone.radius, cone.height, cone.lean),
  };

  /// The side and the base.
  @override
  double? get surfaceArea => switch ((lateralArea, _shape)) {
    (final side?, final cone?) => side + math.pi * cone.radius * cone.radius,
    _ => null,
  };

  /// The centroid: a quarter of the way from the base to the apex.
  @override
  Vec3? get spaceCentre => switch (_shape) {
    null => null,
    final cone => cone.centre + cone.rise * 0.25,
  };

  @override
  int get faceCount => 1;

  @override
  PlaneFrame? faceFrame(int index) => switch (_shape) {
    final cone? when index == 0 => PlaneFrame(cone.centre, cone.u, cone.v),
    _ => null,
  };

  @override
  Vec3? faceAnchor(int index) => index == 0 ? _shape?.centre : null;

  @override
  Sheet? faceSheet(int index) => index == 0 ? base.sheet : null;

  @override
  List<GeoObject> get parents => [base, apex];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _shape = null;
    final disc = baseDiscOf(base);
    final top = apex.spacePosition;
    if (disc == null || top == null || !absolute.isEuclidean) {
      return;
    }
    _shape = ConeShape(
      disc.centre,
      disc.u,
      disc.v,
      disc.radius,
      top - disc.centre,
    );
  }
}
