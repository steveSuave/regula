import '../commands/add_object_command.dart';
import '../commands/change_attributes_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/polyhedron_part.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import 'solid_cut.dart';
import 'tool.dart';

/// Cut: a plane and a solid, in either order, give the part of the solid
/// on one side of the plane (intent 021).
///
/// **The side is where the solid was tapped**: the point of its surface
/// under the tap ([ToolInput.surfacePointOn]), above the plane or below
/// it. A tap that names no such point, or one on the plane itself, takes
/// the side the viewer is on.
///
/// **A tap on a part, with nothing held, gives its other part.** Making
/// a part hides the solid, so the solid is no longer there to tap. Once
/// both parts are there, a part is a solid to cut again like any other,
/// and with a plane held it always is.
///
/// The commit is one command: the section of that plane and solid when
/// it is not there yet, the part, and the solid and its edges hidden
/// ([solidEdgeSegments]). The part strokes its own edges, which end at
/// the cut.
///
/// Each tap is read for the kind still missing among everything under
/// it, as the Section tool reads it.
class CutTool implements ToolInputPreview, ScopedTool {
  CutTool({required this.newId});

  final String Function() newId;

  @override
  ToolScope get scope => ToolScope.space;

  GeoPlane? _plane;
  GeoSolid? _solid;

  /// Where the held solid was tapped, and from where it was seen.
  Vec3? _tapped;
  Vec3? _view;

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
        // A part whose other part is not there yet: this tap makes it.
        // Once both are there a part is a solid to cut like any other.
        case final PolyhedronPart part
            when _partOf(input.objects, part.solid, part.plane, -part.side) ==
                null:
          return ToolCommitted(
            AddObjectCommand(
              PolyhedronPart(
                id: newId(),
                solid: part.solid,
                plane: part.plane,
                side: -part.side,
              ),
            ),
          );
        case final GeoPlane first:
          _plane = first;
        case final GeoSolid first:
          _solid = first;
          _tapped = input.surfacePointOn?.call(first);
          _view = input.viewDirection;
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
    if (plane == null) {
      return const ToolIgnored(ScopeRefusal.wantsPlane);
    }
    final tapped = _solid == null ? input.surfacePointOn?.call(solid) : _tapped;
    final view = _solid == null ? input.viewDirection : _view;
    reset();
    // A round solid is not cut yet: stage C of intent 021.
    if (solid is! GeoPolyhedron) {
      return const ToolIgnored(ScopeRefusal.notUsable);
    }
    // A part's own plane, or the plane of the part it was cut from,
    // leaves it whole or leaves nothing.
    for (GeoSolid s = solid; s is PolyhedronPart; s = s.solid) {
      if (identical(s.plane, plane)) {
        return const ToolIgnored(ScopeRefusal.notUsable);
      }
    }
    final frame = plane.frame;
    if (frame == null) {
      return const ToolIgnored();
    }
    var height = tapped == null
        ? 0.0
        : (tapped - frame.origin).dot(frame.normal);
    final reach = tapped == null
        ? 0.0
        : 1e-9 * (1 + (tapped - frame.origin).norm);
    if (height.abs() <= reach) {
      // On the plane, or nowhere: the side the viewer is on.
      height = view == null ? 1 : -view.dot(frame.normal);
    }
    final side = height < 0 ? -1 : 1;
    if (_partOf(input.objects, solid, plane, side) != null) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    final section = newSolidCut(newId, input.objects, plane, solid);
    final hidden = [
      solid,
      ...solidEdgeSegments(input.objects, solid),
    ].where((object) => object.attributes.visible);
    return ToolCommitted(
      MacroCommand([
        if (section != null) AddObjectCommand(section),
        AddObjectCommand(
          PolyhedronPart(id: newId(), solid: solid, plane: plane, side: side),
        ),
        if (hidden.isNotEmpty)
          ChangeAttributesCommand({
            for (final object in hidden)
              object.id: object.attributes.copyWith(visible: false),
          }),
      ]),
    );
  }

  static PolyhedronPart? _partOf(
    Iterable<GeoObject> objects,
    GeoSolid solid,
    GeoPlane plane,
    int side,
  ) {
    for (final object in objects) {
      if (object is PolyhedronPart &&
          identical(object.solid, solid) &&
          identical(object.plane, plane) &&
          object.side == side) {
        return object;
      }
    }
    return null;
  }

  @override
  void reset() {
    _plane = null;
    _solid = null;
    _tapped = null;
    _view = null;
  }
}
