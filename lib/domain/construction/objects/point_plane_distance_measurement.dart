import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../geo_object.dart';

/// The distance from a point to a plane (intent 004, milestone 4): the
/// length of the perpendicular from the point to its foot.
///
/// Its [witness] is that perpendicular, and the value hangs at its
/// middle. A point in the plane reads 0 and stays defined. Undefined
/// while the point has no finite position in space or the plane is
/// undefined.
class PointPlaneDistanceMeasurement extends GeoMeasurement {
  PointPlaneDistanceMeasurement({
    required super.id,
    required this.point,
    required this.plane,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point;
  final GeoPlane plane;

  double? _value;
  (Vec3, Vec3)? _witness;

  @override
  double? get value => _value;

  /// Never in a sheet: the text hangs from [spaceAnchor].
  @override
  Vec2? get anchor => null;

  @override
  Vec3? get spaceAnchor => switch (_witness) {
    (final from, final to) => (from + to) * 0.5,
    null => null,
  };

  @override
  (Vec3, Vec3)? get witness => _witness;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [point, plane];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _value = null;
    _witness = null;
    final p = point.spacePosition;
    final frame = plane.frame;
    if (!absolute.isEuclidean || p == null || frame == null) {
      return;
    }
    final height = frame.heightOf(p);
    _value = height.abs();
    _witness = (p, p - frame.normal * height);
  }
}
