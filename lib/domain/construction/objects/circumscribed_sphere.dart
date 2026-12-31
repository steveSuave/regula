import '../../projective/absolute.dart';
import '../../projective/space/sphere3.dart';
import '../geo_object.dart';
import 'geo_sphere.dart';

/// The sphere around a solid: through every corner of it (intent 019).
///
/// A tetrahedron always has one. Any other solid has one when its corners
/// are on one sphere as the figure stands, asked at the scale of rounding
/// (`Sphere3.throughPoints`), so it goes when a drag takes the solid's
/// shape away and is the same object when the shape comes back.
class CircumscribedSphere extends GeoSphere {
  CircumscribedSphere({
    required super.id,
    required this.solid,
    super.attributes,
  }) {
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
      _sphere = GeoSphere.orNone(Sphere3.throughPoints(vertices));
    }
  }
}
