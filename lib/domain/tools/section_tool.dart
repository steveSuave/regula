import '../commands/add_object_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/polyhedron_part.dart';
import '../math/vec2.dart';
import 'solid_cut.dart';
import 'tool.dart';

/// Section: a plane and a solid, in either order, give what the plane
/// cuts the solid in: a polygon (intent 004, milestone 3), a sphere's
/// circle (milestone 5), or the region of a cone or a cylinder (intent
/// 015). The same cut twice is one section; [newSolidCut] knows.
///
/// A plane's patch and a solid's faces are both regions, and one is
/// often in front of the other, so each tap is read for the kind still
/// missing among everything under it, not only for what is on top: a
/// tap on a patch seen through a cube takes the plane when the cube is
/// already held.
class SectionTool implements ToolInputPreview, ScopedTool {
  SectionTool({required this.newId});

  final String Function() newId;

  /// The fill a new section gets: see [sectionFillAlpha].
  static const double defaultFillAlpha = sectionFillAlpha;

  @override
  ToolScope get scope => ToolScope.space;

  GeoPlane? _plane;
  GeoSolid? _solid;

  @override
  bool get hasPartialInput => _plane != null || _solid != null;

  @override
  List<Vec2> get previewPositions => const [];

  @override
  List<String> get previewObjectIds => [?_plane?.id, ?_solid?.id];

  @override
  ToolResult onInput(ToolInput input) {
    final hits = input.hits;
    if (!hasPartialInput) {
      // Nothing held: what is on top decides.
      switch (hits.where((o) => o is GeoPlane || o is GeoSolid).firstOrNull) {
        case final GeoPlane first:
          _plane = first;
        case final GeoSolid first:
          _solid = first;
        default:
          return ToolIgnored(
            hits.isEmpty ? null : ScopeRefusal.wantsPlaneAndSolid,
          );
      }
      return const ToolAccepted();
    }
    final plane = _plane ?? hits.whereType<GeoPlane>().firstOrNull;
    final solid = _solid ?? hits.whereType<GeoSolid>().firstOrNull;
    if (solid == null) {
      return const ToolIgnored(ScopeRefusal.wantsSolid);
    }
    // The base plane is no object to tap. With a round solid held, a tap
    // on bare ground while the base plane is the active one means it: the
    // equator of a sphere that stands on a base point.
    if (plane == null &&
        !(solid is GeoRoundSolid && hits.isEmpty && input.plane == null)) {
      return const ToolIgnored(ScopeRefusal.wantsPlane);
    }
    reset();
    // A part of a solid is not cut again yet: stage B of intent 021.
    if (solid is PolyhedronPart) {
      return const ToolIgnored(ScopeRefusal.notUsable);
    }
    final cut = newSolidCut(newId, input.objects, plane, solid);
    return cut == null
        ? const ToolIgnored(ScopeRefusal.alreadyThere)
        : ToolCommitted(AddObjectCommand(cut));
  }

  @override
  void reset() {
    _plane = null;
    _solid = null;
  }
}
