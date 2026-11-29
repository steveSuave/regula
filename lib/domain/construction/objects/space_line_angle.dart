import '../../math/space_angle_geometry.dart';
import '../../projective/absolute.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';

/// The angle between two lines of space, skew or not (intent 004,
/// milestone 4): the angle between their directions, in (0, π/2].
///
/// It is marked the way a textbook marks the angle between skew lines:
/// at the point of [line1] nearest [line2], between [line1] and the
/// parallel to [line2] through that point. When the lines meet, that
/// point is where they meet, so one rule draws both cases and nothing
/// asks whether the lines are coplanar.
///
/// A line has no sense, so the arms are signed to make the angle acute;
/// there is no wedge to choose, which is why this is not `LineAngle`,
/// whose stored choice among four wedges means something only in a
/// sheet. Undefined while the lines are exactly parallel (there is no
/// nearest point and no wedge, as `LineAngle` has none for parallels)
/// or either has no finite carrier in space.
class SpaceLineAngle extends GeoAngle {
  SpaceLineAngle({
    required super.id,
    required this.line1,
    required this.line2,
    super.attributes,
  }) {
    recompute();
  }

  final GeoLine line1;
  final GeoLine line2;

  SpaceAngleGeometry? _space;

  /// Never in a sheet: the marker is drawn from [spaceAngle].
  @override
  Null get angle => null;

  @override
  SpaceAngleGeometry? get spaceAngle => _space;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [line1, line2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _space = null;
    final l = line1.spaceLine;
    final m = line2.spaceLine;
    if (!absolute.isEuclidean || l == null || m == null) {
      return;
    }
    final d1 = l.direction;
    var d2 = m.direction;
    if (d1.cross(d2).isZero) {
      return;
    }
    final feet = commonPerpendicular(l, m);
    if (feet == null) {
      return;
    }
    if (d1.dot(d2) < 0) {
      d2 = -d2;
    }
    _space = SpaceAngleGeometry.betweenDirections(feet.foot1, d1, d2);
  }
}
