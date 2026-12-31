import '../commands/add_object_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/circumscribed_sphere.dart';
import '../construction/objects/inscribed_sphere.dart';
import '../math/vec2.dart';
import 'tool.dart';

/// Which sphere of a solid a [SolidSphereTool] makes.
enum SolidSphereKind { around, inside }

/// Sphere around a solid, and sphere inside one (intent 019): one tap on a
/// pyramid, a prism or a part of either.
///
/// The first of those among everything under the tap is meant, so a solid
/// that is already inside its outer sphere can still be tapped.
///
/// **A solid that has no such sphere is refused**, with the sentence that
/// says so, and nothing invisible is built. One that has it now and loses
/// it in a drag keeps the object, undefined until the shape is back.
class SolidSphereTool implements ToolInputPreview, ScopedTool {
  SolidSphereTool({required this.newId, required this.kind});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  final SolidSphereKind kind;

  @override
  ToolScope get scope => ToolScope.space;

  @override
  bool get hasPartialInput => false;

  @override
  List<Vec2> get previewPositions => const [];

  @override
  List<String> get previewObjectIds => const [];

  @override
  ToolResult onInput(ToolInput input) {
    final solid = input.hits.whereType<GeoPolyhedron>().firstOrNull;
    if (solid == null) {
      return ToolIgnored(
        input.hits.isEmpty ? null : ScopeRefusal.wantsFlatSolid,
      );
    }
    final there = input.objects.any(
      (o) => switch (kind) {
        SolidSphereKind.around =>
          o is CircumscribedSphere && identical(o.solid, solid),
        SolidSphereKind.inside =>
          o is InscribedSphere && identical(o.solid, solid),
      },
    );
    if (there) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    final sphere = switch (kind) {
      SolidSphereKind.around => CircumscribedSphere(id: newId(), solid: solid),
      SolidSphereKind.inside => InscribedSphere(id: newId(), solid: solid),
    };
    if (!sphere.isDefined) {
      return ToolRefused(switch (kind) {
        SolidSphereKind.around => ScopeRefusal.noSphereAround,
        SolidSphereKind.inside => ScopeRefusal.noSphereInside,
      });
    }
    return ToolCommitted(AddObjectCommand(sphere));
  }

  @override
  void reset() {}
}
