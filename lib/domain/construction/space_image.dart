import '../projective/space/space_transform.dart';
import 'geo_object.dart';

/// A point that is the image of another under a similarity of space
/// (intent 026): what the five kinds of transform point have in common.
///
/// [spaceTransform] is the map as the figure stands, read from the
/// kind's own parents, and [imageOf] the point it is applied to. An
/// `ImagePlane` carries a plane's frame by the same map, and `liesIn`
/// asks [sameTransformAs] to know that an image point is in an image
/// plane without measuring anything.
abstract interface class SpaceImage implements GeoPoint {
  /// The point this is the image of.
  GeoPoint get imageOf;

  /// The map, or null while a parent it is read from has no place in
  /// space.
  SpaceTransform? get spaceTransform;

  /// What names the map: the kind of transform, the parents it is read
  /// from, in order, and its angle or ratio. Two images with equal
  /// signatures are images under one map through every drag.
  TransformSignature get transformSignature;
}

/// The kinds of similarity a figure is transformed by in space.
enum SpaceTransformKind {
  translation,
  pointReflection,
  homothety,
  planeReflection,
  axisRotation,
}

/// What names a transform by structure: see
/// [SpaceImage.transformSignature]. Equal when the kind is the same, the
/// parents are the same objects in the same order, and the number is the
/// same number.
class TransformSignature {
  const TransformSignature(this.kind, this.parents, [this.number]);

  final SpaceTransformKind kind;
  final List<GeoObject> parents;

  /// The angle of a rotation in radians, the ratio of a homothety; null
  /// for the kinds that have no number.
  final double? number;

  @override
  bool operator ==(Object other) {
    if (other is! TransformSignature ||
        other.kind != kind ||
        other.number != number ||
        other.parents.length != parents.length) {
      return false;
    }
    for (var i = 0; i < parents.length; i++) {
      if (!identical(other.parents[i], parents[i])) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(kind, number, Object.hashAll(parents.map(identityHashCode)));
}
