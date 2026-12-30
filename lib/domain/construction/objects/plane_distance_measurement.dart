import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';

/// The distance between two planes (intent 017): the gap between them
/// when they are parallel, and 0 when they meet.
///
/// Parallel is parallel to rounding (`directionRoundingBand`), so the
/// opposite faces of a cube are, and two planes anyone tilted are not.
/// The gap is read at the second plane's anchor, a face's middle, and
/// its [witness] is the perpendicular from there to the first plane.
///
/// Planes that meet are at distance 0 along a whole line: the value
/// hangs on that line, near the two planes' anchors, and there is no
/// witness. Two planes a hair from parallel meet far away, and that is
/// where their 0 is printed.
class PlaneDistanceMeasurement extends GeoMeasurement {
  PlaneDistanceMeasurement({
    required super.id,
    required this.plane1,
    required this.plane2,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPlane plane1;
  final GeoPlane plane2;

  double? _value;
  Vec3? _spaceAnchor;
  (Vec3, Vec3)? _witness;

  @override
  double? get value => _value;

  /// Never in a sheet: the text hangs from [spaceAnchor].
  @override
  Vec2? get anchor => null;

  @override
  Vec3? get spaceAnchor => _spaceAnchor;

  @override
  (Vec3, Vec3)? get witness => _witness;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [plane1, plane2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _value = null;
    _spaceAnchor = null;
    _witness = null;
    final p = plane1.frame;
    final q = plane2.frame;
    if (!absolute.isEuclidean || p == null || q == null) {
      return;
    }
    final at1 = plane1.labelAnchor ?? p.origin;
    final at2 = plane2.labelAnchor ?? q.origin;
    final gap = planeGap(p, q, at2);
    if (gap != null) {
      _value = gap.distance;
      _witness = (gap.onQ, gap.onP);
      _spaceAnchor = (gap.onQ + gap.onP) * 0.5;
      return;
    }
    final shared = planesCommonPoint(p, q, (at1 + at2) * 0.5);
    if (shared == null) {
      return;
    }
    _value = 0;
    _spaceAnchor = shared;
  }
}
