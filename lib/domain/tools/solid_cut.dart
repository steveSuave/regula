import '../construction/geo_object.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/cone.dart';
import '../construction/objects/cylinder.dart';
import '../construction/objects/round_section.dart';
import '../construction/objects/section_polygon.dart';
import '../construction/objects/solid_end_circle.dart';
import '../construction/objects/sphere.dart';
import '../construction/objects/sphere_section_circle.dart';

/// The fill a new section gets, so that it reads as a surface. A
/// sphere's is a circle like any other and gets none.
const double sectionFillAlpha = 0.35;

/// The object in which [plane] cuts [solid], or null when [objects] holds
/// it already: the one answer of the Section and the Intersection tool.
/// A null [plane] is the base plane, which only a round solid is cut by.
///
/// The plane of a cone's or a cylinder's own base circle cuts it in that
/// circle, which is there by construction; so is the one at a cylinder's
/// far end while it is drawn.
GeoObject? newSolidCut(
  String Function() newId,
  Iterable<GeoObject> objects,
  GeoPlane? plane,
  GeoSolid solid,
) {
  bool holds(bool Function(GeoObject) isIt) => objects.any(isIt);
  const filled = ObjectAttributes(fillAlpha: sectionFillAlpha);
  switch (solid) {
    case Sphere():
      return holds(
            (o) =>
                o is SphereSectionCircle &&
                identical(o.plane, plane) &&
                identical(o.sphere, solid),
          )
          ? null
          : SphereSectionCircle(id: newId(), plane: plane, sphere: solid);
    case Cone(:final base) || Cylinder(:final base):
      final sheet = plane == null ? Sheet.base : Sheet.of(plane);
      return base.sheet == sheet ||
              holds(
                (o) =>
                    (o is RoundSection &&
                        identical(o.plane, plane) &&
                        identical(o.solid, solid)) ||
                    (o is SolidEndCircle &&
                        identical(o.plane, plane) &&
                        identical(o.plane.solid, solid)),
              )
          ? null
          : RoundSection(
              id: newId(),
              plane: plane,
              solid: solid as GeoRoundSolid,
              attributes: filled,
            );
    case GeoPolyhedron():
      return plane == null ||
              holds(
                (o) =>
                    o is SectionPolygon &&
                    identical(o.plane, plane) &&
                    identical(o.solid, solid),
              )
          ? null
          : SectionPolygon(
              id: newId(),
              plane: plane,
              solid: solid,
              attributes: filled,
            );
    default:
      return null;
  }
}
