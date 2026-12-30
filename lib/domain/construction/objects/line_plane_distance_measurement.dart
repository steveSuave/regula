import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';

/// The distance between a line and a plane (intent 017): the gap when
/// the line is parallel to the plane, and 0 when it meets it.
///
/// Parallel is parallel to rounding (`directionRoundingBand`), so an
/// edge of a cube and the face opposite are. The gap is read at the
/// middle of what the line draws — a segment's midpoint, a ray's
/// origin — or, for a whole line, at the point of it nearest the
/// plane's anchor; its [witness] is the perpendicular from there to
/// the plane. A line in the plane reads 0 with a witness of no length.
///
/// A line that meets the plane is at distance 0 where it meets it: the
/// value hangs there, with no witness. The line is its carrier, so the
/// meet can lie off a drawn segment.
class LinePlaneDistanceMeasurement extends GeoMeasurement {
  LinePlaneDistanceMeasurement({
    required super.id,
    required this.line,
    required this.plane,
    super.attributes,
  }) {
    recompute();
  }

  final GeoLine line;
  final GeoPlane plane;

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
  List<GeoObject> get parents => [line, plane];

  /// Where on the line its distance is shown.
  Vec3? _from(Vec3 planeAnchor) {
    final frame = line.spaceParameterFrame;
    if (frame == null) {
      return null;
    }
    final t = switch (line.spaceParameterExtent) {
      (final min?, final max?) => (min + max) / 2,
      (final end?, null) || (null, final end?) => end,
      _ => (planeAnchor - frame.origin).dot(frame.direction),
    };
    return frame.origin + frame.direction * t;
  }

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _value = null;
    _spaceAnchor = null;
    _witness = null;
    final l = line.spaceLine;
    final p = plane.frame;
    if (!absolute.isEuclidean || l == null || p == null) {
      return;
    }
    final from = _from(plane.labelAnchor ?? p.origin);
    if (from == null) {
      return;
    }
    final gap = linePlaneGap(l, p, from);
    if (gap != null) {
      _value = gap.distance;
      _witness = (gap.onLine, gap.onPlane);
      _spaceAnchor = (gap.onLine + gap.onPlane) * 0.5;
      return;
    }
    final meet = l.meetPlane(p.plane).toVec3();
    if (meet == null) {
      return;
    }
    _value = 0;
    _spaceAnchor = meet;
  }
}
