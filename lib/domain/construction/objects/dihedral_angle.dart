import '../../math/space_angle_geometry.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';
import '../object_attributes.dart';

/// The dihedral angle between two planes (intent 004, milestone 4): the
/// angle of one of the four wedges they open along their common line,
/// in (0, π).
///
/// [side1] and [side2] (each +1 or −1) say which wedge: the half of
/// each plane on that side of the common line, in the sense
/// `dihedralArms` gives the signs. They are stored and saved. A plane's
/// normal is part of what its kind is, so the pair names the same wedge
/// through every drag that does not take the planes through parallel.
///
/// The marker stands on the common line at the foot of the midpoint of
/// the two planes' anchors — for two faces of a solid that share an
/// edge, on that edge — with an arm in each plane, square to the line.
/// Undefined while the planes are parallel or one is undefined.
class DihedralAngle extends GeoAngle {
  DihedralAngle({
    required super.id,
    required this.plane1,
    required this.plane2,
    this.side1 = 1,
    this.side2 = 1,
    super.attributes,
  }) {
    if (side1.abs() != 1 || side2.abs() != 1) {
      throw ArgumentError('side1/side2 must be +1 or -1');
    }
    recompute();
  }

  /// The wedge that holds [towards1] in [plane1] and [towards2] in
  /// [plane2]: where each plane was tapped, or a face's own centre for
  /// the wedge a solid fills. A null takes the plane's anchor. While
  /// the planes have no common line the sides are +1 and the angle
  /// appears, on those, when they do.
  factory DihedralAngle.near({
    required String id,
    required GeoPlane plane1,
    required GeoPlane plane2,
    Vec3? towards1,
    Vec3? towards2,
    ObjectAttributes? attributes,
  }) {
    var s1 = 1;
    var s2 = 1;
    final p = plane1.spacePlane;
    final q = plane2.spacePlane;
    final on = p == null || q == null ? null : p.meet(q).anchor;
    final arms = p == null || q == null ? null : dihedralArms(p, q, 1, 1);
    if (on != null && arms != null) {
      final t1 = towards1 ?? plane1.labelAnchor;
      final t2 = towards2 ?? plane2.labelAnchor;
      if (t1 != null && (t1 - on).dot(arms.arm1) < 0) {
        s1 = -1;
      }
      if (t2 != null && (t2 - on).dot(arms.arm2) < 0) {
        s2 = -1;
      }
    }
    return DihedralAngle(
      id: id,
      plane1: plane1,
      plane2: plane2,
      side1: s1,
      side2: s2,
      attributes: attributes,
    );
  }

  final GeoPlane plane1;
  final GeoPlane plane2;

  /// Which half of each plane, across the common line, the wedge opens
  /// between: +1 or −1.
  final int side1;
  final int side2;

  SpaceAngleGeometry? _space;

  /// Never in a sheet: the marker is drawn from [spaceAngle].
  @override
  Null get angle => null;

  @override
  SpaceAngleGeometry? get spaceAngle => _space;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [plane1, plane2];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _space = null;
    final p = plane1.spacePlane;
    final q = plane2.spacePlane;
    if (!absolute.isEuclidean || p == null || q == null) {
      return;
    }
    final arms = dihedralArms(p, q, side1, side2);
    final common = p.meet(q);
    final on = common.anchor;
    final along = common.direction.normalizedOrNull;
    final a1 = plane1.labelAnchor;
    final a2 = plane2.labelAnchor;
    if (arms == null ||
        on == null ||
        along == null ||
        a1 == null ||
        a2 == null) {
      return;
    }
    final between = (a1 + a2) * 0.5;
    _space = SpaceAngleGeometry(
      on + along * (between - on).dot(along),
      arms.arm1,
      arms.arm2,
    );
  }
}
