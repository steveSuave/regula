import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// One of the two points where a line meets a sphere (intent 004,
/// milestone 5). A point of space with no sheet.
///
/// **The branch is the line's own direction.** [branch] 0 is the meet at
/// the smaller parameter in the line's `spaceParameterFrame`, 1 the one
/// at the larger: the first and the second along the line. That frame is
/// what a glued point's stored number is measured in, so the two keep
/// their names exactly as well as a point glued to the line keeps its
/// place.
///
/// Nothing is continued, and nothing needs to be. Space is real: the two
/// meets are real or they are not there, and while they are there their
/// order along a directed line cannot change unless they pass through
/// each other, which is the tangent position, where they are one point.
/// In the plane two roots can change places on a detour through complex
/// values; a real line has no such detour.
///
/// The meet is with the line's carrier, as a line's meet with a plane
/// is. A line that misses the sphere has no meet, and gets it back when
/// it returns.
class LineSphereIntersectionPoint extends GeoPoint {
  LineSphereIntersectionPoint({
    required super.id,
    required this.line,
    required this.sphere,
    required this.branch,
    super.attributes,
  }) {
    if (branch != 0 && branch != 1) {
      throw ArgumentError.value(branch, 'branch', 'must be 0 or 1');
    }
    recompute();
  }

  final GeoLine line;
  final GeoSphere sphere;

  /// 0 for the first meet along the line, 1 for the second.
  final int branch;

  Vec3? _position;

  @override
  ProjPoint? get projPoint => null;

  @override
  Vec2? get position => null;

  @override
  Sheet get sheet => Sheet.none;

  @override
  Point3? get spacePoint => switch (_position) {
    null => null,
    final position => Point3.lift(position),
  };

  @override
  Vec3? get spacePosition => _position;

  @override
  List<GeoObject> get parents => [line, sphere];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _position = null;
    final frame = line.spaceParameterFrame;
    final ball = sphere.sphere3;
    if (frame == null || ball == null) {
      return;
    }
    final direction = frame.direction.normalizedOrNull;
    if (direction == null) {
      return;
    }
    final meets = ball.meetLine(frame.origin, direction);
    if (meets == null) {
      return;
    }
    final at = frame.origin + direction * (branch == 0 ? meets.$1 : meets.$2);
    if (at.x.isFinite && at.y.isFinite && at.z.isFinite) {
      _position = at;
    }
  }
}
