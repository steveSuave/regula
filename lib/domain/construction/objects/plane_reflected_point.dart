import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../../projective/space/space_transform.dart';
import '../geo_object.dart';
import '../space_image.dart';

/// The mirror image of [point] in the plane [mirror] (intent 026).
///
/// A point of space with no sheet: the image of a point of a plane is in
/// no plane the figure names until one is built through it. It has a
/// place in space and no planar value.
///
/// Defined whenever both parents are. A point in the mirror is its own
/// image, which is no degeneracy; a point a hair off it is imaged a hair
/// to the other side.
class PlaneReflectedPoint extends GeoPoint implements SpaceImage {
  PlaneReflectedPoint({
    required super.id,
    required this.point,
    required this.mirror,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point;
  final GeoPlane mirror;

  Vec3? _at;

  @override
  ProjPoint? get projPoint => null;

  @override
  Vec2? get position => null;

  @override
  Sheet get sheet => Sheet.none;

  @override
  Vec3? get spacePosition => _at;

  @override
  Point3? get spacePoint => switch (_at) {
    null => null,
    final at => Point3.lift(at),
  };

  @override
  GeoPoint get imageOf => point;

  @override
  SpaceTransform? get spaceTransform => transformSignature.spaceTransform;

  @override
  TransformSignature get transformSignature =>
      TransformSignature(SpaceTransformKind.planeReflection, [mirror]);

  @override
  List<GeoObject> get parents => [point, mirror];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final p = point.spacePosition;
    final map = spaceTransform;
    final image = p == null || map == null || !absolute.isEuclidean
        ? null
        : map.apply(p);
    _at =
        image != null &&
            image.x.isFinite &&
            image.y.isFinite &&
            image.z.isFinite
        ? image
        : null;
  }
}
