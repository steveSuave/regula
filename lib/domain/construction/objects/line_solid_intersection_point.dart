import '../../math/round_shape.dart';
import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../geo_object.dart';
import 'cone.dart';
import 'cylinder.dart';

/// One of the two points where a line meets a cone or a cylinder (intent
/// 015): where it goes in, or where it comes out. A point of space with
/// no sheet, and the sibling of `LineSphereIntersectionPoint`.
///
/// **The branch is the line's own direction**, by the same rule as a
/// sphere's: [branch] 0 is the meet at the smaller parameter in the
/// line's `spaceParameterFrame`, 1 the one at the larger. A meet may pass
/// from the side to an end while the line is dragged; it is the same
/// meet, since the solid is convex and the line has one stretch inside.
///
/// The meet is with the line's carrier. A line in the surface, along the
/// side or across an end, meets the solid at the two ends of its stretch
/// there. A line that misses the solid or only touches it has no meet,
/// and gets it back when it returns ([DiscSolidShape.meetLine]).
class LineSolidIntersectionPoint extends GeoPoint {
  LineSolidIntersectionPoint({
    required super.id,
    required this.line,
    required this.solid,
    required this.branch,
    super.attributes,
  }) {
    if (branch != 0 && branch != 1) {
      throw ArgumentError.value(branch, 'branch', 'must be 0 or 1');
    }
    if (solid is! Cone && solid is! Cylinder) {
      throw ArgumentError(
        'LineSolidIntersectionPoint requires a cone or a cylinder',
      );
    }
    recompute();
  }

  final GeoLine line;

  /// A [Cone] or a [Cylinder] (enforced in the constructor).
  final GeoRoundSolid solid;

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
  List<GeoObject> get parents => [line, solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _position = null;
    final frame = line.spaceParameterFrame;
    final shape = solid.shape;
    if (frame == null || shape is! DiscSolidShape) {
      return;
    }
    final direction = frame.direction.normalizedOrNull;
    if (direction == null) {
      return;
    }
    final meets = shape.meetLine(frame.origin, direction);
    if (meets == null) {
      return;
    }
    final at = frame.origin + direction * (branch == 0 ? meets.$1 : meets.$2);
    if (at.x.isFinite && at.y.isFinite && at.z.isFinite) {
      _position = at;
    }
  }
}
