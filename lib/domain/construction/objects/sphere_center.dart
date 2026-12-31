import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/point3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The centre of a sphere (intent 019): the space sibling of
/// `CircleCenter`. A point of space with no sheet, there while the sphere
/// is.
class SphereCenter extends GeoPoint {
  SphereCenter({required super.id, required this.sphere, super.attributes}) {
    recompute();
  }

  final GeoSphere sphere;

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
    _position = sphere.spaceCentre;
  }
}
