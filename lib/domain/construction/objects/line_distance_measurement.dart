import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';

/// The distance between two lines of space (intent 004, milestone 4):
/// the length of their common perpendicular.
///
/// Zero when the lines meet, the gap between them when they are exactly
/// parallel. Two lines a hair from parallel are neither: their common
/// perpendicular is far away and the distance there is as small as the
/// lines really get, which can be much less than the gap where they are
/// drawn (see `commonPerpendicular`). Its [witness] is the common
/// perpendicular itself, with the value at its middle.
///
/// The lines are whole lines: a segment or a ray is measured along its
/// carrier, so the feet need not lie on what is drawn.
class LineDistanceMeasurement extends GeoMeasurement {
  LineDistanceMeasurement({
    required super.id,
    required this.line1,
    required this.line2,
    super.attributes,
  }) {
    recompute();
  }

  final GeoLine line1;
  final GeoLine line2;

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
  List<GeoObject> get parents => [line1, line2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _value = null;
    _witness = null;
    final l = line1.spaceLine;
    final m = line2.spaceLine;
    if (!absolute.isEuclidean || l == null || m == null) {
      return;
    }
    final feet = commonPerpendicular(l, m);
    if (feet == null) {
      return;
    }
    _value = feet.distance;
    _witness = (feet.foot1, feet.foot2);
  }
}
