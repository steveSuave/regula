import '../../projective/absolute.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The sphere about [centre] of a stated [radius] (intent 019): the
/// sphere sibling of `FixedRadiusCircle`, with the number given up front
/// and fixed for the object's lifetime.
class FixedRadiusSphere extends GeoSphere {
  /// Throws [ArgumentError] on a radius that is not a finite positive
  /// number, as `FixedRadiusCircle` does.
  FixedRadiusSphere({
    required super.id,
    required this.centre,
    required this.radius,
    super.attributes,
  }) {
    if (radius.isNaN || radius.isInfinite || radius <= 0) {
      throw ArgumentError.value(
        radius,
        'radius',
        'must be a finite positive number',
      );
    }
    recompute();
  }

  final GeoPoint centre;

  /// Radius in world units, fixed for the object's lifetime.
  final double radius;

  Sphere3? _sphere;

  @override
  Sphere3? get sphere3 => _sphere;

  @override
  List<GeoObject> get parents => [centre];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final at = centre.spacePosition;
    _sphere = at == null
        ? null
        : GeoSphere.orNone(Sphere3(at, radius * radius));
  }
}
