import '../projective/space/space_transform.dart';
import 'geo_object.dart';
import 'incidence.dart';
import 'space_incidence.dart';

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

  /// The map as the figure stands, or null while a parent it is read
  /// from has no place in space, or the signature is not one a kind
  /// would give (see [isWellFormed]).
  SpaceTransform? get spaceTransform {
    if (!isWellFormed) {
      return null;
    }
    switch (kind) {
      case SpaceTransformKind.translation:
        final from = (parents[0] as GeoPoint).spacePosition;
        final to = (parents[1] as GeoPoint).spacePosition;
        return from == null || to == null
            ? null
            : SpaceTransform.translation(to - from);
      case SpaceTransformKind.pointReflection:
        final c = (parents[0] as GeoPoint).spacePosition;
        return c == null ? null : SpaceTransform.pointReflection(c);
      case SpaceTransformKind.homothety:
        final c = (parents[0] as GeoPoint).spacePosition;
        return c == null ? null : SpaceTransform.homothety(c, number!);
      case SpaceTransformKind.planeReflection:
        final frame = (parents[0] as GeoPlane).frame;
        return frame == null
            ? null
            : SpaceTransform.reflection(frame.origin, frame.normal);
      case SpaceTransformKind.axisRotation:
        final line = (parents[0] as GeoLine).spaceLine;
        final on = line?.anchor;
        final along = line?.direction.normalizedOrNull;
        return on == null || along == null
            ? null
            : SpaceTransform.rotation(on, along, number!);
    }
  }

  /// Whether the map turns a right hand into a left one, read off the
  /// signature and not off the figure: a reflection in a plane or in a
  /// point, and a homothety of negative ratio (intent 021).
  ///
  /// An `ImagePlane`'s frame is the source's with its two axes carried,
  /// so its normal is the source's normal carried by such a map and
  /// then turned over: what was on the side a plane's normal points to
  /// is, in the image, on the other side of the image plane's.
  bool get reversesOrientation => switch (kind) {
    SpaceTransformKind.pointReflection ||
    SpaceTransformKind.planeReflection => true,
    SpaceTransformKind.homothety => (number ?? 1) < 0,
    SpaceTransformKind.translation || SpaceTransformKind.axisRotation => false,
  };

  /// Whether the parents and the number are what [kind] takes: two
  /// points for a translation; a point for a point reflection; a point
  /// and a finite ratio for a homothety; a plane for a reflection in
  /// one; a line and a finite angle for a rotation.
  bool get isWellFormed => switch (kind) {
    SpaceTransformKind.translation =>
      parents.length == 2 &&
          parents[0] is GeoPoint &&
          parents[1] is GeoPoint &&
          number == null,
    SpaceTransformKind.pointReflection =>
      parents.length == 1 && parents[0] is GeoPoint && number == null,
    SpaceTransformKind.homothety =>
      parents.length == 1 &&
          parents[0] is GeoPoint &&
          (number?.isFinite ?? false),
    SpaceTransformKind.planeReflection =>
      parents.length == 1 && parents[0] is GeoPlane && number == null,
    SpaceTransformKind.axisRotation =>
      parents.length == 1 &&
          parents[0] is GeoLine &&
          (number?.isFinite ?? false),
  };

  /// How many parents [kind] reads its map from.
  static int parentCountOf(SpaceTransformKind kind) =>
      kind == SpaceTransformKind.translation ? 2 : 1;

  /// Whether the map holds [point] in place **by construction**: it is
  /// the centre of a point reflection or a homothety, it lies in the
  /// mirror plane, or it is on the axis. Parent ties only, so true
  /// through every drag; a point that only happens to be there is moved
  /// like any other. A translation holds nothing.
  bool holdsInPlace(GeoPoint point) => switch (kind) {
    SpaceTransformKind.translation => false,
    SpaceTransformKind.pointReflection ||
    SpaceTransformKind.homothety => identical(point, parents[0]),
    SpaceTransformKind.planeReflection => liesIn(point, parents[0] as GeoPlane),
    SpaceTransformKind.axisRotation => structurallyIncident(
      parents[0] as GeoLine,
      point,
    ),
  };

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
