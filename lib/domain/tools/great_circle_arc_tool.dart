import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/great_circle_arc.dart';
import '../construction/objects/great_circle_plane.dart';
import '../construction/space_incidence.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import 'point_resolution.dart';
import 'tool.dart';

/// The spheres of [objects] that [point] is on by construction
/// (`onSphere`), in document order.
List<GeoSphere> spheresThrough(Iterable<GeoObject> objects, GeoPoint point) => [
  for (final object in objects)
    if (object is GeoSphere && onSphere(point, object)) object,
];

/// The arc of a great circle between [a] and [b] on [sphere] among
/// [objects], whichever way round it was drawn, or null.
GreatCircleArc? greatCircleArcBetween(
  Iterable<GeoObject> objects,
  GeoSphere sphere,
  GeoPoint a,
  GeoPoint b,
) {
  for (final object in objects) {
    if (object is GreatCircleArc &&
        identical(object.sphere, sphere) &&
        (identical(object.start, a) && identical(object.end, b) ||
            identical(object.start, b) && identical(object.end, a))) {
      return object;
    }
  }
  return null;
}

/// The sphere an arc between [a] and [b] is drawn on: one both are on by
/// construction, the one under the tap when there are several and
/// otherwise the oldest. Null when they share none.
GeoSphere? sphereThroughBoth(ToolInput input, GeoPoint a, GeoPoint b) {
  final ofB = spheresThrough(input.objects, b);
  final shared = [
    for (final sphere in spheresThrough(input.objects, a))
      if (ofB.contains(sphere)) sphere,
  ];
  if (shared.isEmpty) {
    return null;
  }
  for (final hit in input.hits) {
    if (shared.contains(hit)) {
      return hit as GeoSphere;
    }
  }
  return shared.first;
}

/// The Great-circle arc tool (intent 031): two taps on points of one
/// sphere draw the arc of the great circle between them, the shorter
/// one.
///
/// A tap on bare sphere makes the point there, as every tool of space
/// does, so two taps on a sphere are two points and the arc in one
/// command. A point that is on no sphere by construction is refused
/// with the reason, and so is a second point that shares no sphere with
/// the first; the first is kept. An arc that is already there is not
/// drawn twice.
class GreatCircleArcTool implements ScopedTool, SpacePointPreview {
  GreatCircleArcTool({required this.newId});

  final String Function() newId;

  ResolvedPoint? _first;

  @override
  ToolScope get scope => ToolScope.space;

  @override
  bool get hasPartialInput => _first != null;

  @override
  List<Vec2> get previewPositions => [
    if (_first case (:final point, isNew: true)) ?point.position,
  ];

  @override
  List<Vec3> get previewSpacePositions => spaceOnlyPositions([?_first]);

  @override
  List<String> get previewObjectIds => [
    if (_first case (:final point, isNew: false)) point.id,
  ];

  @override
  ToolResult onInput(ToolInput input) {
    if (!input.absolute.isEuclidean) {
      return const ToolIgnored();
    }
    final vertex = tryResolvePoint(input, newId, onSurfaces: true);
    if (vertex == null) {
      return const ToolIgnored();
    }
    if (spheresThrough(input.objects, vertex.point).isEmpty) {
      return const ToolRefused(ScopeRefusal.notOneSphere);
    }
    final first = _first;
    if (first == null) {
      _first = vertex;
      return const ToolAccepted();
    }
    if (identical(first.point, vertex.point)) {
      return const ToolIgnored();
    }
    final sphere = sphereThroughBoth(input, first.point, vertex.point);
    if (sphere == null) {
      return const ToolRefused(ScopeRefusal.notOneSphere);
    }
    if (greatCircleArcBetween(
          input.objects,
          sphere,
          first.point,
          vertex.point,
        ) !=
        null) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    final plane = GreatCirclePlane(
      id: newId(),
      sphere: sphere,
      start: first.point,
      end: vertex.point,
    );
    _first = null;
    return ToolCommitted(
      MacroCommand([
        if (first.isNew) AddObjectCommand(first.point),
        if (vertex.isNew) AddObjectCommand(vertex.point),
        AddObjectCommand(plane),
        AddObjectCommand(GreatCircleArc(id: newId(), plane: plane)),
      ]),
    );
  }

  @override
  void reset() => _first = null;
}
