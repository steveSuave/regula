import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/great_circle_arc.dart';
import '../construction/objects/great_circle_plane.dart';
import '../construction/objects/spherical_triangle.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import 'great_circle_arc_tool.dart';
import 'point_resolution.dart';
import 'polygon_tool.dart';
import 'tool.dart';

/// The Spherical triangle tool (intent 031, stage B): three taps on
/// points of one sphere make the triangle between them, its three arcs
/// and the region inside, in one command.
///
/// The points are taken as the Great-circle arc tool takes its two: a
/// tap on bare sphere makes the point there, and a point that is on no
/// sphere by construction, or shares none with the ones before it, is
/// refused with the reason and the taps so far are kept. An arc that is
/// already there is used and not drawn twice, whichever way round it was
/// drawn; the triangle over three arcs that are there already is not
/// made twice.
class SphericalTriangleTool implements ScopedTool, SpacePointPreview {
  SphericalTriangleTool({required this.newId});

  final String Function() newId;

  final List<ResolvedPoint> _taken = [];

  @override
  ToolScope get scope => ToolScope.space;

  @override
  bool get hasPartialInput => _taken.isNotEmpty;

  @override
  List<Vec2> get previewPositions => [
    for (final (:point, :isNew) in _taken)
      if (isNew) ?point.position,
  ];

  @override
  List<Vec3> get previewSpacePositions => spaceOnlyPositions(_taken);

  @override
  List<String> get previewObjectIds => [
    for (final (:point, :isNew) in _taken)
      if (!isNew) point.id,
  ];

  /// The sphere every point taken so far and [next] are on by
  /// construction: the one under the tap when there are several, and
  /// otherwise the oldest. Null when they share none.
  GeoSphere? _sphereOf(ToolInput input, GeoPoint next) {
    var shared = spheresThrough(input.objects, next);
    for (final (:point, isNew: _) in _taken) {
      final ofPoint = spheresThrough(input.objects, point);
      shared = [
        for (final sphere in shared)
          if (ofPoint.contains(sphere)) sphere,
      ];
    }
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

  @override
  ToolResult onInput(ToolInput input) {
    if (!input.absolute.isEuclidean) {
      return const ToolIgnored();
    }
    final vertex = tryResolvePoint(input, newId, onSurfaces: true);
    if (vertex == null) {
      return const ToolIgnored();
    }
    if (_taken.any((taken) => identical(taken.point, vertex.point))) {
      return const ToolIgnored();
    }
    final sphere = _sphereOf(input, vertex.point);
    if (sphere == null) {
      return const ToolRefused(ScopeRefusal.notOneSphere);
    }
    if (_taken.length < 2) {
      _taken.add(vertex);
      return const ToolAccepted();
    }
    final points = [..._taken, vertex];
    final made = <GeoObject>[];
    final sides = <GreatCircleArc>[];
    for (var i = 0; i < 3; i++) {
      final from = points[i].point;
      final to = points[(i + 1) % 3].point;
      final existing = greatCircleArcBetween(input.objects, sphere, from, to);
      if (existing != null) {
        sides.add(existing);
        continue;
      }
      final plane = GreatCirclePlane(
        id: newId(),
        sphere: sphere,
        start: from,
        end: to,
      );
      final arc = GreatCircleArc(id: newId(), plane: plane);
      made
        ..add(plane)
        ..add(arc);
      sides.add(arc);
    }
    if (made.isEmpty &&
        input.objects.any(
          (o) =>
              o is SphericalTriangle &&
              sides.every((side) => o.sides.any((s) => identical(s, side))),
        )) {
      _taken.clear();
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    _taken.clear();
    return ToolCommitted(
      MacroCommand([
        for (final (:point, :isNew) in points)
          if (isNew) AddObjectCommand(point),
        for (final object in made) AddObjectCommand(object),
        AddObjectCommand(
          SphericalTriangle(
            id: newId(),
            sides: sides,
            attributes: const ObjectAttributes(
              fillAlpha: PolygonTool.defaultFillAlpha,
            ),
          ),
        ),
      ]),
    );
  }

  @override
  void reset() => _taken.clear();
}
