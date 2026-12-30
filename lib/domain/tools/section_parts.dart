import '../construction/geo_object.dart';
import '../construction/objects/section_corner.dart';
import '../construction/objects/segment.dart';

/// The id every offered part carries until the scope gives it a real
/// one: see [offeredSectionParts].
const String offeredSectionPartId = '~section-part';

/// The corners and the straight sides of the sections among [objects]
/// that are not objects yet (intent 020), as the points and segments
/// they would be: what a tool's tap is hit-tested against beside the
/// figure, so that a corner is picked as a point is and a side as a
/// segment is, by the same distance and depth.
///
/// They are not in the construction. A tool is handed one through
/// `PlaneScope`, which gives it its id and adds it with what the tool
/// builds on it. A section that is hidden or undefined offers nothing.
List<GeoObject> offeredSectionParts(Iterable<GeoObject> objects) {
  final offered = <GeoObject>[];
  for (final section in objects) {
    if (section is! SectionParts ||
        !section.isDefined ||
        !section.attributes.visible) {
      continue;
    }
    final parts = section as SectionParts;
    for (final (name, _) in parts.corners) {
      if (sectionCornerOf(section, name, objects) == null) {
        offered.add(
          SectionCorner(id: offeredSectionPartId, section: section, name: name),
        );
      }
    }
    for (final (side, _, _) in parts.straightSides) {
      if (sectionSideOf(section, side, objects) == null) {
        offered.add(newSectionSide(section, side, () => offeredSectionPartId));
      }
    }
  }
  return offered;
}

/// Side [side] of [section] as a new segment between its two ends, which
/// are new too and reached as its `point1` and `point2`.
Segment newSectionSide(GeoObject section, int side, String Function() newId) =>
    Segment(
      id: newId(),
      point1: SectionCorner(
        id: newId(),
        section: section,
        name: SectionCornerName.sideEnd(side, 0),
      ),
      point2: SectionCorner(
        id: newId(),
        section: section,
        name: SectionCornerName.sideEnd(side, 1),
      ),
    );

/// The side of a section that [object] is, as (section, side), or null:
/// a segment between the two ends of one side.
(GeoObject, int)? sectionSideNamed(GeoObject object) {
  if (object
      case Segment(
        point1: SectionCorner(section: final section, name: final from),
        point2: SectionCorner(section: final other, name: final to),
      )
      when identical(section, other) &&
          from.place == SectionCornerPlace.sideEnd &&
          from == SectionCornerName.sideEnd(from.a, 0) &&
          to == SectionCornerName.sideEnd(from.a, 1)) {
    return (section, from.a);
  }
  return null;
}

/// The corner of [section] called [name] among [objects], or null.
SectionCorner? sectionCornerOf(
  GeoObject section,
  SectionCornerName name,
  Iterable<GeoObject> objects,
) {
  for (final object in objects) {
    if (object is SectionCorner &&
        identical(object.section, section) &&
        object.name == name) {
      return object;
    }
  }
  return null;
}

/// The segment that is side [side] of [section] among [objects], or
/// null: the one between that side's two ends.
Segment? sectionSideOf(
  GeoObject section,
  int side,
  Iterable<GeoObject> objects,
) {
  bool isEnd(GeoPoint point, int which) =>
      point is SectionCorner &&
      identical(point.section, section) &&
      point.name == SectionCornerName.sideEnd(side, which);
  for (final object in objects) {
    if (object is Segment &&
        isEnd(object.point1, 0) &&
        isEnd(object.point2, 1)) {
      return object;
    }
  }
  return null;
}
