import '../../math/space_angle_geometry.dart';
import '../../projective/absolute.dart';
import '../geo_object.dart';

/// The angle between a line and a plane (intent 004, milestone 4): the
/// angle between the line and its foot in the plane, in (0, π/2].
///
/// Marked where the line meets the plane, between the line's direction
/// and that direction's projection into the plane. Undefined while the
/// line is parallel to the plane or lies in it: it meets the plane at
/// infinity, or everywhere, and a zero angle has no marker. A line
/// exactly perpendicular to the plane has no projection to run an arm
/// along; the arm is then the plane's own first axis, and the reading
/// is the right angle it is.
class LinePlaneAngle extends GeoAngle {
  LinePlaneAngle({
    required super.id,
    required this.line,
    required this.plane,
    super.attributes,
  }) {
    recompute();
  }

  final GeoLine line;
  final GeoPlane plane;

  SpaceAngleGeometry? _space;

  /// Never in a sheet: the marker is drawn from [spaceAngle].
  @override
  Null get angle => null;

  @override
  SpaceAngleGeometry? get spaceAngle => _space;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [line, plane];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _space = null;
    final l = line.spaceLine;
    final frame = plane.frame;
    if (!absolute.isEuclidean || l == null || frame == null) {
      return;
    }
    final vertex = l.meetPlane(frame.plane).toVec3();
    if (vertex == null) {
      return;
    }
    final n = frame.normal;
    final d = l.direction;
    final inPlane = d - n * d.dot(n);
    _space = SpaceAngleGeometry.betweenDirections(
      vertex,
      d,
      inPlane.isZero ? frame.u : inPlane,
    );
  }
}
