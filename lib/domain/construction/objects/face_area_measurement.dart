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
    if (face < 0 || face >= solid.faceCount) {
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
    final loops = solid.faceLoops(face);
    if (!absolute.isEuclidean || loops.isEmpty) {
      return;
    }
    // A face of a part can be left in several loops (intent 021): its
    // area is theirs together, and the text hangs from all its corners.
    var area = 0.0;
    var sum = Vec3.zero;
    var count = 0;
    for (final loop in loops) {
      area += vectorArea(loop).norm;
      for (final corner in loop) {
        sum += corner;
        count++;
      }
    }
    _value = area;
    _spaceAnchor = sum / count.toDouble();
  }
}
