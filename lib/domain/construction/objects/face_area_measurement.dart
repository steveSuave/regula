import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/space/space_metric.dart';
import '../geo_object.dart';

/// The area of one face of a solid (intent 004, milestone 4), shown at
/// the face's centre.
///
/// A face is not an object: the solid owns it, and it is named here by
/// its index in `solid.faces`, as `FacePlane` names it. A face is flat
/// by construction, so the magnitude of its vector area is its area.
/// Undefined while the solid is.
class FaceAreaMeasurement extends GeoMeasurement {
  FaceAreaMeasurement({
    required super.id,
    required this.solid,
    required this.face,
    super.attributes,
  }) {
    if (face < 0 || face >= solid.faces.length) {
      throw ArgumentError.value(face, 'face', 'The solid has no such face');
    }
    recompute();
  }

  final GeoPolyhedron solid;

  /// The index of the face in `solid.faces`.
  final int face;

  double? _value;
  Vec3? _spaceAnchor;

  @override
  double? get value => _value;

  /// Never in a sheet: the text hangs from [spaceAnchor].
  @override
  Vec2? get anchor => null;

  @override
  Vec3? get spaceAnchor => _spaceAnchor;

  @override
  Sheet get sheet => Sheet.none;

  @override
  List<GeoObject> get parents => [solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _value = null;
    _spaceAnchor = null;
    final corners = solid.faceVertices(face);
    if (!absolute.isEuclidean || corners == null) {
      return;
    }
    _value = vectorArea(corners).norm;
    _spaceAnchor =
        corners.reduce((sum, corner) => sum + corner) /
        corners.length.toDouble();
  }
}
