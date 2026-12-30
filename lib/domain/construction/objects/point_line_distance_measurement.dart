import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';

/// The distance from a point to a line (intent 017): the length of the
/// perpendicular from the point to its foot on the line.
///
/// The line is its carrier, as for `LineDistanceMeasurement`: the foot
/// of a segment can lie off what is drawn, and the witness shows where.
/// A point on the line reads 0 and stays defined.
///
/// **In a sheet first.** When the point and the line share a sheet and
/// both have values there, the measurement is of that sheet: [anchor]
/// and [sheetWitness] are in its coordinates and the planar painter
/// draws them, so a planar document has this measurement too. Otherwise
/// it is read in space, by `DistanceMeasurement`'s gate, and hangs from
/// [spaceAnchor] with a [witness]. The number is the same distance
/// either way, so it does not jump as a point leaves its plane.
class PointLineDistanceMeasurement extends GeoMeasurement {
  PointLineDistanceMeasurement({
    required super.id,
    required this.point,
    required this.line,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point;
  final GeoLine line;

  double? _value;
  (Vec3, Vec3)? _witness;
  (Vec2, Vec2)? _sheetWitness;

  @override
  double? get value => _value;

  @override
  Vec2? get anchor => switch (_sheetWitness) {
    (final from, final to) => from.lerp(to, 0.5),
    null => null,
  };

  @override
  Vec3? get spaceAnchor => switch (_witness) {
    (final from, final to) => (from + to) * 0.5,
    null => null,
  };

  @override
  (Vec3, Vec3)? get witness => _witness;

  @override
  (Vec2, Vec2)? get sheetWitness => _sheetWitness;

  @override
  List<GeoObject> get parents => [point, line];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _value = null;
    _witness = null;
    _sheetWitness = null;
    final p = point.spacePosition;
    final l = line.spaceLine;
    if (!absolute.isEuclidean || p == null || l == null) {
      return;
    }
    final foot = footOnLine(p, l);
    if (foot == null) {
      return;
    }
    _value = p.distanceTo(foot);
    final frame = sheetFrame;
    if (frame != null && point.projPoint != null && line.projLine != null) {
      _sheetWitness = (frame.pull(p), frame.pull(foot));
    } else {
      _witness = (p, foot);
    }
  }
}
