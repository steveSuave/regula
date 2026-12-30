import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/ck_measure.dart';
import '../geo_object.dart';

/// The live distance between two points, displayed as canvas text at
/// their midpoint. Undefined while either point is (point–line distance
/// is deferred, per DECISIONS).
///
/// Reads the parents' projective views; where the value comes from then
/// depends on the geometry (Phase 124). Euclidean distance is *parabolic*
/// — the absolute degenerates and the cross-ratio that would define it is
/// identically 1 — so it is computed in the chart, which is the only
/// place it exists, not as an optimization. Hyperbolic and elliptic
/// distance are genuine projective invariants and come from
/// [distanceBetween]. A parent that is complex or at infinity leaves the
/// measurement undefined either way; the anchor stays a chart quantity,
/// because it is where the label is drawn rather than something measured.
class DistanceMeasurement extends GeoMeasurement {
  DistanceMeasurement({
    required super.id,
    required this.point1,
    required this.point2,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point1;
  final GeoPoint point2;

  double? _value;
  Vec2? _anchor;
  Vec3? _spaceAnchor;

  @override
  double? get value => _value;

  @override
  Vec2? get anchor => _anchor;

  /// The midpoint in space (intent 004, milestone 4), when the two
  /// points have no common value in a sheet: one is lifted, or they
  /// were built in different planes. The distance is then the distance
  /// in space, which is the one a planar reading tends to as a lifted
  /// point comes back.
  @override
  Vec3? get spaceAnchor => _spaceAnchor;

  /// Whether the two points have no common value in the sheet. A planar
  /// degeneracy (a complex or infinite point) is not this: it stays
  /// undefined, as it always was.
  bool get _offSheet =>
      !sheet.exists || point1.projPoint == null || point2.projPoint == null;

  @override
  List<GeoObject> get parents => [point1, point2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _spaceAnchor = null;
    if (_offSheet) {
      _value = null;
      _anchor = null;
      final s1 = point1.spacePosition;
      final s2 = point2.spacePosition;
      if (absolute.isEuclidean && s1 != null && s2 != null) {
        _value = s1.distanceTo(s2);
        _spaceAnchor = (s1 + s2) * 0.5;
      }
      return;
    }
    final p1 = point1.projPoint?.toVec2();
    final p2 = point2.projPoint?.toVec2();
    if (p1 == null || p2 == null) {
      _value = null;
      _anchor = null;
      return;
    }
    // Euclidean distance is parabolic — not a cross-ratio, so the chart
    // is not a shortcut here but the only place it exists (DECISIONS §"Angle
    // unifies, distance does not"). A proper absolute measures
    // projectively instead, off the same parents' homogeneous values.
    _value = distanceKindOf(absolute) == MeasureKind.parabolic
        ? p1.distanceTo(p2)
        : distanceBetween(absolute, point1.projPoint!, point2.projPoint!);
    _anchor = kernelOrigin.toWorld(p1.lerp(p2, 0.5));
  }
}
