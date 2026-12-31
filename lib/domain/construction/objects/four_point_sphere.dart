import '../../projective/absolute.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The sphere through four points of space (intent 019).
///
/// Four points in one plane have none, and that is asked at the scale of
/// rounding and nowhere above it (`Sphere3.throughPoints`): four points
/// nearly in one plane have a very large sphere, which is what they have.
/// It holds no choice, so a point dragged through the plane of the others
/// loses the sphere for that place only.
class FourPointSphere extends GeoSphere {
  FourPointSphere({
    required super.id,
    required this.point1,
    required this.point2,
    required this.point3,
    required this.point4,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point1;
  final GeoPoint point2;
  final GeoPoint point3;
  final GeoPoint point4;

  /// The four, in the order given.
  List<GeoPoint> get points => [point1, point2, point3, point4];

  Sphere3? _sphere;

  @override
  Sphere3? get sphere3 => _sphere;

  @override
  List<GeoObject> get parents => points;

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _sphere = null;
    final at = [for (final point in points) ?point.spacePosition];
    if (at.length == 4) {
      _sphere = GeoSphere.orNone(Sphere3.throughPoints(at));
    }
  }
}
