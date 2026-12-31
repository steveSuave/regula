import '../commands/add_object_command.dart';
import '../commands/change_attributes_command.dart';
import '../commands/command.dart';
import '../construction/geo_object.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/cone.dart';
import '../construction/objects/cylinder.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/polyhedron_part.dart';
import '../construction/objects/prism.dart';
import '../construction/objects/pyramid.dart';
import '../construction/objects/round_section.dart';
import '../construction/objects/section_polygon.dart';
import '../construction/objects/segment.dart';
import '../construction/objects/solid_end_circle.dart';
import '../construction/objects/sphere_section_circle.dart';
import '../construction/objects/translated_point.dart';

/// The fill a new section gets, so that it reads as a surface. A
/// sphere's is a circle like any other and gets none.
const double sectionFillAlpha = 0.35;

/// What [plane] cuts [solid] in, for a tool to build: the one answer of
/// the Section and the Intersection tool. Null when it is in the figure
/// already, and to be seen. One that is there and hidden is shown, which
/// is what asking for it means: a circle met by a sphere leaves the
/// sphere's hidden cut behind (intent 019).
Command? solidCutCommand(
  String Function() newId,
  Iterable<GeoObject> objects,
  GeoPlane? plane,
  GeoSolid solid,
) {
  final there = existingSolidCut(objects, plane, solid);
  if (there == null) {
    final cut = newSolidCut(newId, objects, plane, solid);
    return cut == null ? null : AddObjectCommand(cut);
  }
  return there.attributes.visible
      ? null
      : ChangeAttributesCommand({
          there.id: there.attributes.copyWith(visible: true),
        });
}

/// The solid whose section by [plane] is the section of [solid]. A part
/// is cut by its own plane where its solid is: in the cut face, which is
/// that section (intent 021).
GeoSolid _wholeOf(GeoPlane? plane, GeoSolid solid) {
  var whole = solid;
  while (whole is PolyhedronPart && identical(whole.plane, plane)) {
    whole = whole.solid;
  }
  return whole;
}

/// The object among [objects] in which [plane] cuts [solid], or null. A
/// null [plane] is the base plane, which only a round solid is cut by.
///
/// The plane of a cone's or a cylinder's own base circle cuts it in that
/// circle, which is there by construction; so is the one at a cylinder's
/// far end while it is drawn.
GeoObject? existingSolidCut(
  Iterable<GeoObject> objects,
  GeoPlane? plane,
  GeoSolid solid,
) {
  GeoObject? find(bool Function(GeoObject) isIt) =>
      objects.where(isIt).firstOrNull;
  switch (solid) {
    case GeoSphere():
      return find(
        (o) =>
            o is SphereSectionCircle &&
            identical(o.plane, plane) &&
            identical(o.sphere, solid),
      );
    case Cone(:final base) || Cylinder(:final base):
      final sheet = plane == null ? Sheet.base : Sheet.of(plane);
      return base.sheet == sheet
          ? base
          : find(
              (o) =>
                  (o is RoundSection &&
                      identical(o.plane, plane) &&
                      identical(o.solid, solid)) ||
                  (o is SolidEndCircle &&
                      identical(o.plane, plane) &&
                      identical(o.plane.solid, solid)),
            );
    case GeoPolyhedron():
      final whole = _wholeOf(plane, solid);
      return find(
        (o) =>
            o is SectionPolygon &&
            identical(o.plane, plane) &&
            identical(o.solid, whole),
      );
    default:
      return null;
  }
}

/// The object in which [plane] cuts [solid], new, or null when [objects]
/// holds it already, hidden or not.
GeoObject? newSolidCut(
  String Function() newId,
  Iterable<GeoObject> objects,
  GeoPlane? plane,
  GeoSolid solid,
) {
  if (existingSolidCut(objects, plane, solid) != null) {
    return null;
  }
  const filled = ObjectAttributes(fillAlpha: sectionFillAlpha);
  return switch (solid) {
    GeoSphere() => SphereSectionCircle(
      id: newId(),
      plane: plane,
      sphere: solid,
    ),
    Cone() || Cylinder() => RoundSection(
      id: newId(),
      plane: plane,
      solid: solid as GeoRoundSolid,
      attributes: filled,
    ),
    GeoPolyhedron() when plane != null => SectionPolygon(
      id: newId(),
      plane: plane,
      solid: _wholeOf(plane, solid) as GeoPolyhedron,
      attributes: filled,
    ),
    _ => null,
  };
}

/// The segments among [objects] that are edges of [solid]: those the
/// solid tools put between its corners, or that were there before them
/// (intent 021). A cut hides them with the solid, since the part
/// strokes its own.
///
/// A pyramid's corners are its base and its apex; a prism's far corners
/// are the translations of its base by the vector from the first base
/// corner to its top, as `PrismTool` builds them. A corner that is not
/// in the figure has no edges. Any other solid has none.
List<Segment> solidEdgeSegments(Iterable<GeoObject> objects, GeoSolid solid) {
  final List<GeoPoint?> corners;
  switch (solid) {
    case Pyramid(:final base, :final apex):
      corners = [...base, apex];
    case Prism(:final base, :final top):
      corners = [
        ...base,
        top,
        for (final corner in base.skip(1))
          objects
              .whereType<TranslatedPoint>()
              .where(
                (o) =>
                    identical(o.point, corner) &&
                    identical(o.vectorFrom, base.first) &&
                    identical(o.vectorTo, top),
              )
              .firstOrNull,
      ];
    default:
      return const [];
  }
  return [
    for (final (i, j) in (solid as GeoPolyhedron).edges)
      if ((corners[i], corners[j]) case (final p?, final q?))
        ...objects.whereType<Segment>().where(
          (o) =>
              (identical(o.point1, p) && identical(o.point2, q)) ||
              (identical(o.point1, q) && identical(o.point2, p)),
        ),
  ];
}

/// The circles among [objects] that are ends of the round [solid]: the
/// circle a cone or a cylinder stands on, and the one drawn at a
/// cylinder's far end (intent 021). A cut hides them with the solid,
/// since the part strokes what it keeps of each. A sphere has none, and
/// so has every other solid.
List<GeoCircle> roundSolidCircles(Iterable<GeoObject> objects, GeoSolid solid) {
  if (solid is! Cone && solid is! Cylinder) {
    return const [];
  }
  final base = switch (solid) {
    Cone(:final base) || Cylinder(:final base) => base,
    _ => null,
  };
  return [
    ?base,
    ...objects.whereType<SolidEndCircle>().where(
      (o) => identical(o.plane.solid, solid),
    ),
  ];
}
