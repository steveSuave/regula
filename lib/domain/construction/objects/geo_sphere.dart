import '../../math/round_shape.dart';
import '../../math/vec3.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';

/// Any sphere, however it was given (intent 019): about a point through
/// another, on a diameter, of a stated radius, through four points.
///
/// Everything a reader asks of a sphere is read from [sphere3], so what
/// meets a sphere, cuts it, draws it or measures it takes this type and
/// has no say about how it was made. The concrete kind is asked only by
/// what must build it again (its image, its file) or name its parents.
///
/// A sphere has no flat face, so nothing about it is a plane to work in.
abstract class GeoSphere extends GeoRoundSolid {
  GeoSphere({required super.id, super.attributes});

  /// The kernel's value; null while undefined, and never of no radius.
  Sphere3? get sphere3;

  /// [sphere], or null when it is a point or has run out of the range of
  /// a double.
  static Sphere3? orNone(Sphere3? sphere) =>
      sphere != null &&
          sphere.radiusSquared > 0 &&
          sphere.radiusSquared.isFinite &&
          sphere.centre.normSquared.isFinite
      ? sphere
      : null;

  @override
  RoundShape? get shape => switch (sphere3) {
    null => null,
    final sphere => SphereShape(sphere.centre, sphere.radius),
  };

  @override
  double? get volume => sphere3?.volume;

  /// 4πr², and all of it is side.
  @override
  double? get surfaceArea => sphere3?.surfaceArea;

  @override
  double? get lateralArea => surfaceArea;

  @override
  Vec3? get spaceCentre => sphere3?.centre;

  @override
  int get faceCount => 0;

  @override
  PlaneFrame? faceFrame(int index) => null;

  @override
  Vec3? faceAnchor(int index) => null;
}
