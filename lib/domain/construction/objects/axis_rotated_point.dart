import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../../projective/space/space_transform.dart';
import '../geo_object.dart';
import '../space_image.dart';

/// [point] turned by [angle] about the line [axis] (intent 026).
///
/// A point of space with no sheet. [angle] is in radians about the
/// line's own direction by the right-hand rule: looking against that
/// direction, with it pointing at the viewer, a positive angle turns
/// anticlockwise. The tool reads which way the viewer saw the line when
/// it was tapped and stores the sign that follows, so the camera has no
/// say afterwards.
///
/// Defined whenever both parents are. A line whose two points coincide
/// has no direction and the image is undefined; a line a hair long has
/// one, and the turn about it is a real turn. A point on the axis is its
/// own image, which is no degeneracy.
class AxisRotatedPoint extends GeoPoint implements SpaceImage {
  AxisRotatedPoint({
    required super.id,
    required this.point,
    required this.axis,
    required this.angle,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point;
  final GeoLine axis;
  final double angle;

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
      TransformSignature(SpaceTransformKind.axisRotation, [axis], angle);

  @override
  List<GeoObject> get parents => [point, axis];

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
