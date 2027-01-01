import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/cone.dart';
import '../construction/objects/cylinder.dart';
import '../construction/objects/point_on_side.dart';
import '../construction/objects/segment.dart';
import '../construction/objects/side_line_end.dart';
import '../construction/space_incidence.dart';
import 'point_resolution.dart';
import 'tool.dart';

/// Generator (intent 030, stage B): the line of the side of a cone or a
/// cylinder through a point of it, from the base rim to the cone's apex
/// or to the cylinder's far rim.
///
/// One tap. On a point glued to a side it draws that point's line. On
/// the bare side it makes the point there first, and the point, the ends
/// and the segment are one command. Anything else is refused with the
/// reason: a flat end, another solid, a point that is not glued to a
/// side.
///
/// The line is a `Segment` over `SideLineEnd`s, so it is drawn, dashed,
/// measured and glued to as any segment of space is.
class GeneratorTool implements ScopedTool {
  GeneratorTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  @override
  bool get hasPartialInput => false;

  @override
  ToolScope get scope => ToolScope.space;

  @override
  ToolResult onInput(ToolInput input) {
    final hit = input.hit;
    PointOnSide? point;
    var isNew = false;
    if (hit is GeoPoint) {
      if (hit is! PointOnSide || !onSide(hit, hit.solid)) {
        return const ToolRefused(ScopeRefusal.notOnSide);
      }
      point = hit;
    } else {
      final sides = input.withHits([
        for (final object in input.hits)
          if (object is Cone || object is Cylinder) object,
      ]);
      final made = pointOnSurfaceUnder(sides, newId);
      if (made is! PointOnSide) {
        return const ToolRefused(ScopeRefusal.notOnSide);
      }
      point = made;
      isNew = true;
    }
    final on = point;
    if (input.objects.any(
      (o) => o is SideLineEnd && identical(o.point, on) && !o.far,
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    final solid = on.solid;
    final foot = SideLineEnd(id: newId(), point: on, far: false);
    final farEnd = solid is Cone
        ? null
        : SideLineEnd(id: newId(), point: on, far: true);
    final top = solid is Cone ? solid.apex : farEnd!;
    return ToolCommitted(
      MacroCommand([
        if (isNew) AddObjectCommand(on),
        AddObjectCommand(foot),
        if (farEnd != null) AddObjectCommand(farEnd),
        AddObjectCommand(Segment(id: newId(), point1: foot, point2: top)),
      ]),
    );
  }

  @override
  void reset() {
    // Stateless: nothing collected between inputs.
  }
}
