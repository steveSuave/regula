import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../geo_object.dart';
import 'cone.dart';
import 'point_on_side.dart';

/// An end of the line of the side through a point glued to a cone or a
/// cylinder (intent 030, stage B): where that line meets the base rim,
/// or with [far] the far rim of a cylinder. A point of space with no
/// sheet.
///
/// It reads the glued point's angle, so it goes round the rim as that
/// point goes round the side, and stays where it is while the point
/// moves along its line. At a cone's apex the line is the one at the
/// angle the point keeps there.
///
/// A cone's line of the side ends at its apex, which is a point already:
/// there is no far end of one to make.
class SideLineEnd extends GeoPoint {
  SideLineEnd({
    required super.id,
    required this.point,
    required this.far,
    super.attributes,
  }) {
    if (far && point.solid is Cone) {
      throw ArgumentError('A line of a cone\'s side ends at its apex');
    }
    recompute();
  }

  final PointOnSide point;

  /// Whether this is the end on a cylinder's far rim, not on the base.
  final bool far;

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
  List<GeoObject> get parents => [point];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _position = null;
    final side = point.shape;
    if (side == null) {
      return;
    }
    final at = side.sidePoint(point.parameter.angle, far ? 1 : 0);
    if (at.x.isFinite && at.y.isFinite && at.z.isFinite) {
      _position = at;
    }
  }
}
