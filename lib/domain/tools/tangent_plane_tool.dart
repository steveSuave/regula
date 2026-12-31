import '../commands/add_object_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/sphere_tangent_plane.dart';
import '../construction/space_incidence.dart';
import '../math/vec2.dart';
import 'tool.dart';

/// Tangent plane (intent 019): a sphere and a point of it, in either
/// order.
///
/// The point must be on the sphere by construction (`onSphere`). Any
/// other is refused with that reason, and what is held stays held. A tap
/// on the bare surface is refused the same way: there is no point there
/// to touch at, and this tool makes none.
class TangentPlaneTool implements ToolInputPreview, ScopedTool {
  TangentPlaneTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  GeoSphere? _sphere;
  GeoPoint? _point;

  @override
  ToolScope get scope => ToolScope.space;

  @override
  bool get hasPartialInput => _sphere != null || _point != null;

  @override
  List<Vec2> get previewPositions => const [];

  @override
  List<String> get previewObjectIds => [?_sphere?.id, ?_point?.id];

  @override
  ToolResult onInput(ToolInput input) {
    final hit = input.hit;
    final tappedPoint = hit is GeoPoint ? hit : null;
    // A sphere's own circles are drawn on it and are hit before it.
    final tappedSphere = tappedPoint == null
        ? input.hits.whereType<GeoSphere>().firstOrNull
        : null;
    if (_sphere != null && tappedPoint == null) {
      return const ToolRefused(ScopeRefusal.notOnSphere);
    }
    if (tappedPoint == null && tappedSphere == null ||
        _point != null && tappedPoint != null) {
      return const ToolIgnored();
    }
    final sphere = _sphere ?? tappedSphere;
    final point = _point ?? tappedPoint;
    if (sphere == null || point == null) {
      _sphere = sphere;
      _point = point;
      return const ToolAccepted();
    }
    if (!onSphere(point, sphere)) {
      return const ToolRefused(ScopeRefusal.notOnSphere);
    }
    if (input.objects.any(
      (o) =>
          o is SphereTangentPlane &&
          identical(o.sphere, sphere) &&
          identical(o.point, point),
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    reset();
    return ToolCommitted(
      AddObjectCommand(
        SphereTangentPlane(id: newId(), sphere: sphere, point: point),
      ),
    );
  }

  @override
  void reset() {
    _sphere = null;
    _point = null;
  }
}
