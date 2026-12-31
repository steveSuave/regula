import '../construction/geo_object.dart';
import '../construction/objects/face_plane.dart';
import 'tool.dart';

/// A plane a measuring tool was pointed at (intent 004, milestone 4):
/// the plane, and whether it must be added to the construction by the
/// tool's own command.
typedef PlaneTarget = ({GeoPlane plane, bool isNew});

/// The plane meant by a tap, for a tool that measures against planes:
/// a plane's patch or a face of a solid under the pointer, with no
/// point or line on top of it. Null when the tap means no plane.
///
/// A polygon over the plane (a section in its patch, a region drawn on
/// a face) is seen through: it is a figure in the plane, not another
/// plane. Anything stroked or placed — a point, a line, a circle, an
/// angle, a text — is what the tap was on, and then no plane is meant.
///
/// The active plane is where a tool's tap lands, so by default it is
/// ground and not a target: [takeActive] is for a tool that has already
/// been told a plane is coming and would do nothing else with the tap.
///
/// A face reaches a measurement as its `FacePlane`: the one in the
/// construction, else the active plane itself when that is this face's
/// plane waiting for its first use (the scope commits that one), else a
/// new one, which the caller adds. One instance per face, because a
/// sheet is an identity.
PlaneTarget? planeTargetOf(
  ToolInput input,
  String Function() newId, {
  bool takeActive = false,
  Iterable<GeoPlane> held = const [],
}) {
  for (final hit in input.hits) {
    switch (hit) {
      case GeoPolygon():
        continue;
      case GeoPlane():
        if (!takeActive && identical(hit, input.plane)) {
          return null;
        }
        return (plane: hit, isNew: false);
      case GeoSolid():
        final face = input.faceUnder?.call(hit);
        if (face == null) {
          return null;
        }
        // A face that lies in a sheet that is there already, as a
        // cone's base lies in its circle's: that plane is the target,
        // and no second plane is made for it. In the base plane it is
        // ground, as the base plane always is.
        final sheet = hit.faceSheet(face);
        if (sheet != null) {
          final own = sheet.plane;
          if (own == null || (!takeActive && identical(own, input.plane))) {
            return null;
          }
          return (plane: own, isNew: false);
        }
        final active = input.plane;
        final isActive =
            active is FacePlane &&
            identical(active.solid, hit) &&
            active.face == face;
        if (isActive && !takeActive) {
          return null;
        }
        final existing = facePlaneOf(input.objects, hit, face);
        if (existing != null) {
          return (plane: existing, isNew: false);
        }
        if (isActive) {
          return (plane: active, isNew: false);
        }
        // A face the tool is already holding the plane of: the same
        // instance again, not a second plane for one face.
        for (final plane in held) {
          if (plane is FacePlane &&
              identical(plane.solid, hit) &&
              plane.face == face) {
            return (plane: plane, isNew: false);
          }
        }
        return (
          plane: FacePlane(id: newId(), solid: hit, face: face),
          isNew: true,
        );
      default:
        return null;
    }
  }
  return null;
}

/// Whether [hit], under the tap of [input], is the ground the tap falls
/// on and not something tapped (intent 026): the active plane's own
/// patch, or a solid whose face under the pointer is the active plane,
/// as a face being worked in is, and as a cone's base is while its
/// circle's sheet is the active one.
///
/// Every other plane, solid and region of space under a tap is an
/// object the user pointed at.
bool isGroundUnder(GeoObject hit, ToolInput input) {
  final active = input.plane;
  switch (hit) {
    case GeoPlane():
      return identical(hit, active);
    case GeoSolid():
      final face = input.faceUnder?.call(hit);
      if (face == null) {
        return false;
      }
      final sheet = hit.faceSheet(face);
      if (sheet != null) {
        return sheet == (active == null ? Sheet.base : Sheet.of(active));
      }
      return active is FacePlane &&
          identical(active.solid, hit) &&
          active.face == face;
    default:
      return false;
  }
}

/// The id a held plane is highlighted by: a face's plane is scaffolding
/// with no picture, so its solid stands in.
String planeTargetHighlightId(GeoPlane plane) =>
    plane is FacePlane ? plane.solid.id : plane.id;
