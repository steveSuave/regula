import '../../projective/absolute.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The sphere inside a solid: touching every face of it (intent 019).
///
/// A tetrahedron always has one. Any other solid has one when one sphere
/// touches all its faces as the figure stands, asked at the scale of
/// rounding (`Sphere3.insideFaces`), so it comes and goes with the solid's
/// shape. **Not by construction**: a box pulled into a cube has one by no
/// theorem about how it was made.
class InscribedSphere extends GeoSphere {
  InscribedSphere({required super.id, required this.solid, super.attributes}) {
    recompute();
  }

  /// A pyramid, a prism or a part of one.
  final GeoPolyhedron solid;

  Sphere3? _sphere;

  @override
  Sphere3? get sphere3 => _sphere;

  @override
  List<GeoObject> get parents => [solid];

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    _sphere = null;
    final vertices = solid.spaceVertices;
    if (vertices != null) {
      _sphere = GeoSphere.orNone(Sphere3.insideFaces(vertices, solid.faces));
    }
  }
}
