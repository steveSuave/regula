import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../geo_object.dart';

/// The surface area of a solid (intent 017), shown at its centre: the
/// whole surface, or with [lateral] the side alone, without the base
/// and, for a prism and a cylinder, without either end. The numbers are
/// the solid's own (`GeoSolid.surfaceArea`, `lateralArea`); this is
/// where one of them is printed. Undefined while the solid is.
///
/// **[lateral] is stored, and can be changed after the measurement is
/// made**, by `SetSurfacePartCommand` through
/// `Construction.setSurfacePart` and by nothing else. It is a choice
/// between two readings of one solid, as a dihedral angle's signs are a
/// choice between wedges, and no gesture sets it: it is not one of the
/// three numbers a drag writes.
class SurfaceAreaMeasurement extends GeoMeasurement {
  SurfaceAreaMeasurement({
    required super.id,
    required this.solid,
    this.lateral = false,
    super.attributes,
  }) {
    recompute();
  }

  final GeoSolid solid;

  /// Whether this reads the lateral area and not the whole surface.
  bool lateral;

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
    final centre = solid.spaceCentre;
    final area = lateral ? solid.lateralArea : solid.surfaceArea;
    if (!absolute.isEuclidean || centre == null || area == null) {
      return;
    }
    _value = area;
    _spaceAnchor = centre;
  }
}
