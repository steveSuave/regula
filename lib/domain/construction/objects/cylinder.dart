import 'dart:math' as math;

import '../../math/round_shape.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';
import 'cone.dart';

/// The cylinder over the circle [base] whose far end is centred at
/// [top] (intent 004, milestone 5).
///
/// The base is a whole circle lying in a sheet (`baseDiscOf`); the far
/// end is its copy moved to [top], parallel to it. Over the centre the
/// cylinder is right, anywhere else oblique, and with [top] in the
/// base's plane it is flat.
///
/// Two flat faces. The near end, face 0, is the sheet the base circle
/// was drawn in ([faceSheet]). The far end, face [farEnd], is no sheet
/// until a `FacePlane` makes it one, and the Cylinder tool makes it at
/// once, because the far circle (`SolidEndCircle`) is drawn there.
class Cylinder extends GeoRoundSolid {
  Cylinder({
    required super.id,
    required this.base,
    required this.top,
    super.attributes,
  }) {
    recompute();
  }

  /// The index of the far end among the faces.
  static const int farEnd = 1;

  final GeoCircle base;
  final GeoPoint top;

  CylinderShape? _shape;

  @override
  CylinderShape? get shape => _shape;

  /// The base times the height, the height being [top]'s distance from
  /// the base plane: true of an oblique cylinder too.
  @override
  double? get volume => switch (_shape) {
    null => null,
    final solid => math.pi * solid.radius * solid.radius * solid.height.abs(),
  };

  /// The side, right or oblique (`cylinderLateralArea`), from the far
  /// end's height over the base plane and how far it leans along it.
  @override
  double? get lateralArea => switch (_shape) {
    null => null,
    final solid => cylinderLateralArea(solid.radius, solid.height, solid.lean),
  };

  /// The side and the two ends.
  @override
  double? get surfaceArea => switch ((lateralArea, _shape)) {
    (final side?, final solid?) =>
      side + 2 * math.pi * solid.radius * solid.radius,
    _ => null,
  };

  @override
  Vec3? get spaceCentre => switch (_shape) {
    null => null,
    final solid => solid.centre + solid.rise * 0.5,
  };

  @override
  int get faceCount => 2;

  /// The far end's coordinates start at its centre and run along the
  /// base sheet's own axes, so a point of the far circle and the point
  /// of the base under it have the same angle.
  @override
  PlaneFrame? faceFrame(int index) => switch (_shape) {
    final solid? when index == 0 => PlaneFrame(solid.centre, solid.u, solid.v),
    final solid? when index == farEnd => PlaneFrame(
      solid.far,
      solid.u,
      solid.v,
    ),
    _ => null,
  };

  @override
  Vec3? faceAnchor(int index) => switch (index) {
    0 => _shape?.centre,
    farEnd => _shape?.far,
    _ => null,
  };

  @override
  Sheet? faceSheet(int index) => index == 0 ? base.sheet : null;

  @override
  List<GeoObject> get parents => [base, top];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _shape = null;
    final disc = baseDiscOf(base);
    final far = top.spacePosition;
    if (disc == null || far == null || !absolute.isEuclidean) {
      return;
    }
    _shape = CylinderShape(
      disc.centre,
      disc.u,
      disc.v,
      disc.radius,
      far - disc.centre,
    );
  }
}
