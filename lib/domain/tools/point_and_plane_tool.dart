import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/parallel_plane.dart';
import '../construction/objects/perpendicular_plane.dart';
import '../construction/objects/perpendicular_to_plane_line.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import 'point_resolution.dart';
import 'tool.dart';

/// Builds the object a point-and-plane tool commits.
typedef PointAndPlaneBuilder = GeoObject Function({
  required String id,
  required GeoPoint through,
  required GeoPlane plane,
});

/// A tool that takes a point and a plane, in either order (intent 004,
/// milestone 2): the plane sibling of `PointAndLineTool`, behind
/// "Perpendicular to plane" and "Parallel plane".
///
/// A tap on a point takes it, and a tap on a plane takes the plane. A
/// plane's patch is hit only where nothing else is in reach, so a point
/// lying in the plane is still picked as the point. Any other tap is a
/// tap for the point and goes to [resolveSpacePoint] (intent 032): a
/// point glued to the line, the circle or the sphere under it, the
/// meet of two curves, or a free point on bare ground.
class PointAndPlaneTool implements SpacePointPreview, ScopedTool {
  PointAndPlaneTool({required this.newId, required this.build});

  final String Function() newId;
  final PointAndPlaneBuilder build;

  @override
  ToolScope get scope => ToolScope.space;

  GeoPoint? _point;
  bool _pointIsNew = false;
  GeoPlane? _plane;

  @override
  bool get hasPartialInput => _point != null || _plane != null;

  @override
  List<Vec2> get previewPositions => [if (_pointIsNew) ?_point?.position];

  @override
  List<Vec3> get previewSpacePositions => spaceOnlyPositions([
    if (_point case final point?) (point: point, isNew: _pointIsNew),
  ]);

  @override
  List<String> get previewObjectIds => [
    if (!_pointIsNew) ?_point?.id,
    ?_plane?.id,
  ];

  @override
  ToolResult onInput(ToolInput input) {
    final hit = input.hit;
    if (hit is GeoPoint) {
      if (_point != null) return const ToolIgnored(ScopeRefusal.notUsable);
      _point = hit;
      _pointIsNew = false;
    } else if (hit is GeoPlane && _plane == null) {
      _plane = hit;
    } else if (_point != null) {
      // The point is held and the tap found no plane to go with it.
      return const ToolIgnored(ScopeRefusal.notUsable);
    } else {
      // Anything else is a tap for the point, by the rule every tool of
      // space shares (intent 032): a curve or a sphere under it takes
      // the point, bare ground gives a free one.
      final made = resolveSpacePoint(input, newId);
      if (made.refusal case final refusal?) {
        return ToolRefused(refusal);
      }
      final resolved = made.resolved;
      if (resolved == null) return const ToolIgnored();
      _point = resolved.point;
      _pointIsNew = resolved.isNew;
    }

    final point = _point;
    final plane = _plane;
    if (point == null || plane == null) {
      return const ToolAccepted();
    }
    final pointIsNew = _pointIsNew;
    reset();
    final derived = build(id: newId(), through: point, plane: plane);
    return ToolCommitted(
      pointIsNew
          ? MacroCommand([AddObjectCommand(point), AddObjectCommand(derived)])
          : AddObjectCommand(derived),
    );
  }

  @override
  void reset() {
    _point = null;
    _pointIsNew = false;
    _plane = null;
  }
}

/// The line through [through] perpendicular to [plane].
GeoObject buildPerpendicularToPlane({
  required String id,
  required GeoPoint through,
  required GeoPlane plane,
}) => PerpendicularToPlaneLine(id: id, through: through, plane: plane);

/// The plane through [through] parallel to [plane].
GeoObject buildParallelPlane({
  required String id,
  required GeoPoint through,
  required GeoPlane plane,
}) => ParallelPlane(id: id, through: through, reference: plane);

/// The plane through [through] perpendicular to the line [reference]:
/// a `PointAndLineBuilder`, so the existing point-and-line tool collects
/// it.
GeoObject buildPerpendicularPlane({
  required String id,
  required GeoPoint through,
  required GeoLine reference,
}) => PerpendicularPlane(id: id, through: through, line: reference);
