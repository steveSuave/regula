import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/proj_point.dart';
import '../../projective/proj_transform.dart';
import '../../projective/space/point3.dart';
import '../../projective/space/space_transform.dart';
import '../geo_object.dart';
import '../space_image.dart';

/// The reflection of [point] about [center] (a half-turn: the center is
/// the midpoint of the point and its image).
///
/// Defined whenever both parents are — a point coinciding with the center
/// reflects to itself.
///
/// Migrated (Phase 108): [ProjTransform.pointReflection] on the parents'
/// projective views. A half-turn fixes every point at infinity, so a
/// parent at infinity is its own image, marked as such: [projPoint] real,
/// [position] null.
///
/// In space since intent 026: a point or a centre with no value in the
/// common sheet sends the kind to its parents' places in space.
class CentralReflectionPoint extends GeoPoint implements SpaceImage {
  CentralReflectionPoint({
    required super.id,
    required this.point,
    required this.center,
    super.attributes,
  }) {
    recompute();
  }

  final GeoPoint point;
  final GeoPoint center;

  ProjPoint? _point;

  @override
  ProjPoint? get projPoint => _point;

  @override
  Vec2? get position => worldPoint(_point);

  /// Whether the two points have no common value in one sheet, so the
  /// image is taken in space (intent 026), by `TranslatedPoint`'s gate.
  /// A planar degeneracy is not this: it stays undefined, as it was.
  bool get _offSheet =>
      !sheet.exists || point.projPoint == null || center.projPoint == null;

  @override
  GeoPoint get imageOf => point;

  @override
  SpaceTransform? get spaceTransform => switch (center.spacePosition) {
    null => null,
    final c => SpaceTransform.pointReflection(c),
  };

  @override
  TransformSignature get transformSignature =>
      TransformSignature(SpaceTransformKind.pointReflection, [center]);

  /// Needs no plane: while the two points share no value in a sheet,
  /// the image is taken in space. Euclidean, as a document with space
  /// content is.
  @override
  Vec3? get spacePosition {
    if (!_offSheet) {
      return super.spacePosition;
    }
    final p = point.spacePosition;
    final map = spaceTransform;
    return p == null || map == null ? null : map.apply(p);
  }

  @override
  Point3? get spacePoint {
    if (!_offSheet) {
      return super.spacePoint;
    }
    final at = spacePosition;
    return at == null ? null : Point3.lift(at);
  }

  @override
  List<GeoObject> get parents => [point, center];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    final p = point.projPoint;
    final c = center.projPoint;
    if (p == null || c == null || !sheet.exists) {
      _point = null;
      return;
    }
    final image = ProjTransform.pointReflection(c, absolute).apply(p);
    _point = image.isZero ? null : image.wPositive;
  }
}
