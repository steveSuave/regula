import '../../math/round_shape.dart';
import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../../projective/space/side_parameter.dart';
import '../geo_object.dart';
import 'cone.dart';
import 'cylinder.dart';

/// A point glued to the side of a cone or a cylinder, which a drag moves
/// over it (intent 030, DECISIONS §"A point on a cone or a cylinder is
/// glued by an angle and a share of the height"). A point of space with
/// no sheet, and the sibling of `PointOnSphere`.
///
/// The point keeps a fixed [parameter]: its angle round the axis, which
/// is the base circle's own, and its share of the way from the base to
/// the far end. So it rides along when the solid is moved, turned, made
/// taller, wider or oblique, on the same line of the side.
///
/// At a cone's apex every angle is the same point. The stored angle is
/// kept there, and says which line of the side the point is on.
///
/// Nothing is continued: space is real, and [recompute] is a pure
/// function of the solid's shape and the parameter.
class PointOnSide extends GeoPoint {
  PointOnSide({
    required super.id,
    required this.solid,
    required this.parameter,
    super.attributes,
  }) {
    if (solid is! Cone && solid is! Cylinder) {
      throw ArgumentError('PointOnSide requires a cone or a cylinder');
    }
    recompute();
  }

  /// A [Cone] or a [Cylinder] (enforced in the constructor).
  final GeoRoundSolid solid;

  /// Where on the side. Mutated only by `Construction.setPointOnSide`
  /// (via commands, and the drag's preview), so every change goes through
  /// dependent recomputation.
  SideParameter parameter;

  /// The solid's shape, or null while it has none.
  DiscSolidShape? get shape => switch (solid.shape) {
    final DiscSolidShape shape => shape,
    _ => null,
  };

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
  List<GeoObject> get parents => [solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _position = null;
    final side = shape;
    if (side == null) {
      return;
    }
    final at = side.sidePoint(parameter.angle, parameter.along);
    if (at.x.isFinite && at.y.isFinite && at.z.isFinite) {
      _position = at;
    }
  }
}
