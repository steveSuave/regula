import '../../projective/absolute.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The sphere with the segment from [point1] to [point2] as a diameter
/// (intent 019). None while the two are one point.
class DiameterSphere extends GeoSphere {
  DiameterSphere({
    required super.id,
    required this.point1,
    required this.point2,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point1;
  final GeoPoint point2;

  Sphere3? _sphere;

  @override
  Sphere3? get sphere3 => _sphere;

  @override
  List<GeoObject> get parents => [point1, point2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _sphere = null;
    final a = point1.spacePosition;
    final b = point2.spacePosition;
    if (a != null && b != null) {
      _sphere = GeoSphere.orNone(Sphere3((a + b) / 2, (b - a).normSquared / 4));
    }
  }
}
