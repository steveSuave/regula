import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../../projective/space/sphere_parameter.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// A point glued to a sphere, which a drag moves over its surface
/// (intent 022, DECISIONS §"A point on a sphere is glued by one complex
/// number"). A point of space with no sheet.
///
/// The point keeps a fixed [parameter], its direction from the centre
/// against the world's axes, and is the centre plus the radius along it.
/// So it rides along when the sphere moves or grows, and keeps its
/// compass direction; it does not go round with a sphere whose through
/// point is carried round the centre, as a point glued to a line does
/// not stick to the points that defined the line.
///
/// It is the surface sibling of `PointOnObject`, and a kind of its own
/// because its stored number is complex. Nothing is continued: space is
/// real, and [recompute] is a pure function of the sphere and the
/// parameter.
class PointOnSphere extends GeoPoint {
  PointOnSphere({
    required super.id,
    required this.sphere,
    required this.parameter,
    super.attributes,
  }) {
    recompute();
  }

  /// The point of [sphere] nearest [position], which need not be on it:
  /// how a tap and a drag turn a place into a parameter.
  ///
  /// Throws [ArgumentError] while the sphere is undefined, or for its
  /// centre, which is near no point of it more than another.
  factory PointOnSphere.near({
    required String id,
    required GeoSphere sphere,
    required Vec3 position,
  }) => PointOnSphere(
    id: id,
    sphere: sphere,
    parameter:
        parameterNear(sphere, position) ??
        (throw ArgumentError('No point of the sphere is nearest')),
  );

  /// The parameter of the point of [sphere] nearest [position], or null
  /// when there is none: the sphere undefined, or [position] its centre.
  static SphereParameter? parameterNear(GeoSphere sphere, Vec3 position) =>
      switch (sphere.sphere3) {
        null => null,
        final ball => SphereParameter.ofDirection(position - ball.centre),
      };

  final GeoSphere sphere;

  /// Where on the sphere. Mutated only by `Construction.setPointOnSphere`
  /// (via commands, and the drag's preview), so every change goes through
  /// dependent recomputation.
  SphereParameter parameter;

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
  List<GeoObject> get parents => [sphere];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _position = null;
    final ball = sphere.sphere3;
    if (ball == null) {
      return;
    }
    final at = ball.centre + parameter.direction * ball.radius;
    if (at.x.isFinite && at.y.isFinite && at.z.isFinite) {
      _position = at;
    }
  }
}
