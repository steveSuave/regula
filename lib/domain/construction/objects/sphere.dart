import '../../math/round_shape.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';

/// The sphere about [centre] through [through] (intent 004, milestone
/// 5): any two points of space.
///
/// Defined while both have positions in space and are not the same
/// point, exactly: a sphere through a point a hair from its centre is a
/// small sphere, and only the coincident pair is none.
///
/// A sphere has no flat face, so nothing about it is a plane to work
/// in. What reaches it is a line, in two points, and a plane, in a
/// circle.
class Sphere extends GeoRoundSolid {
  Sphere({
    required super.id,
    required this.centre,
    required this.through,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint centre;
  final GeoPoint through;

  Sphere3? _sphere;

  /// The kernel's value; null while undefined.
  Sphere3? get sphere3 => _sphere;

  @override
  RoundShape? get shape => switch (_sphere) {
    null => null,
    final sphere => SphereShape(sphere.centre, sphere.radius),
  };

  @override
  double? get volume => _sphere?.volume;

  /// 4πr², and all of it is side.
  @override
  double? get surfaceArea => _sphere?.surfaceArea;

  @override
  double? get lateralArea => surfaceArea;

  @override
  Vec3? get spaceCentre => _sphere?.centre;

  @override
  int get faceCount => 0;

  @override
  PlaneFrame? faceFrame(int index) => null;

  @override
  Vec3? faceAnchor(int index) => null;

  @override
  List<GeoObject> get parents => [centre, through];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _sphere = null;
    final at = centre.spacePosition;
    final on = through.spacePosition;
    if (at == null || on == null) {
      return;
    }
    final sphere = Sphere3.through(at, on);
    if (sphere.radiusSquared > 0 && sphere.radiusSquared.isFinite) {
      _sphere = sphere;
    }
  }
}
