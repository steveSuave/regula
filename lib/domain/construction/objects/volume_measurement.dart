import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../geo_object.dart';

/// The volume of a solid (intent 004, milestone 4), shown at the mean
/// of its vertices. The number is the solid's own (`GeoSolid.volume`);
/// this is where it is printed. Undefined while the solid is.
class VolumeMeasurement extends GeoMeasurement {
  VolumeMeasurement({
    required super.id,
    required this.solid,
    super.attributes,
  }) {
    recompute();
  }

  final GeoSolid solid;

  double? _value;
  Vec3? _spaceAnchor;

  @override
  double? get value => _value;

  /// Never in a sheet: the text hangs from [spaceAnchor].
  @override
  Vec2? get anchor => null;

  @override
  Vec3? get spaceAnchor => _spaceAnchor;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _value = null;
    _spaceAnchor = null;
    final vertices = solid.spaceVertices;
    final volume = solid.volume;
    if (!absolute.isEuclidean || vertices == null || volume == null) {
      return;
    }
    _value = volume;
    _spaceAnchor =
        vertices.reduce((sum, vertex) => sum + vertex) /
        vertices.length.toDouble();
  }
}
