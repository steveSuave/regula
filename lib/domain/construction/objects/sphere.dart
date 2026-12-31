import '../../projective/absolute.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The sphere about [centre] through [through] (intent 004, milestone
/// 5): any two points of space.
///
/// Defined while both have positions in space and are not the same
/// point, exactly: a sphere through a point a hair from its centre is a
/// small sphere, and only the coincident pair is none.
///
/// What reaches it is a line, in two points, and a plane, in a circle;
/// both take any [GeoSphere].
class Sphere extends GeoSphere {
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

  @override
  Sphere3? get sphere3 => _sphere;

  @override
  List<GeoObject> get parents => [centre, through];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final at = centre.spacePosition;
    final on = through.spacePosition;
    _sphere = at == null || on == null
        ? null
        : GeoSphere.orNone(Sphere3.through(at, on));
  }
}
