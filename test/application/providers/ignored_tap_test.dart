// Intent 018, outcome 4: in the 3D view a tap that a tool cannot use says
// why, and in 2D it stays silent. Asked of the tool notifier, which
// decides what is said.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/angle_tool.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/delete_tool.dart';
import 'package:regula/domain/tools/distance_tool.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/line_distance_tool.dart';
import 'package:regula/domain/tools/name_points_tool.dart';
import 'package:regula/domain/tools/radical_axis_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/volume_tool.dart';

void main() {
  late ProviderContainer container;
  late Construction c;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    c = container.read(constructionProvider).construction;
    FreePoint point(String id, double x, double y, [double z = 0]) =>
        FreePoint(id: id, position: Vec2(x, y), height: z);
    final a = point('a', 0, 0);
    final b = point('b', 4, 0);
    final d = point('d', 0, 4);
    final o = point('o', 1, 1, 3);
    final circle = FixedRadiusCircle(id: 'circle', center: a, radius: 2);
    final top = RaisedPoint(id: 'top', foot: a, height: 5);
    for (final object in <GeoObject>[
      a, b, d, o, circle, top, //
      Segment(id: 'ab', point1: a, point2: b),
      Segment(id: 'bd', point1: b, point2: d),
      Segment(id: 'oa', point1: o, point2: a),
      Polygon(id: 'flat', vertices: [a, b, d]),
      Sphere(id: 'ball', centre: a, through: b),
      Sphere(id: 'ball2', centre: b, through: a),
      Cone(id: 'cone', base: circle, apex: top),
      Cylinder(id: 'drum', base: circle, top: top),
      Pyramid(id: 'py', base: [a, b, d], apex: o),
      ThreePointPlane(id: 'wall', point1: a, point2: b, point3: o),
      // Over everything: it cuts no solid here.
      for (final (id, x, y) in [
        ('h1', 0.0, 0.0),
        ('h2', 1.0, 0.0),
        ('h3', 0.0, 1.0),
      ])
        point(id, x, y, 50),
    ]) {
      c.add(object);
    }
    c.add(
      ThreePointPlane(
        id: 'high',
        point1: c.byId('h1')! as GeoPoint,
        point2: c.byId('h2')! as GeoPoint,
        point3: c.byId('h3')! as GeoPoint,
      ),
    );
    var fresh = 0;
    newId = () => 'new${fresh++}';
  });

  ToolNotifier notifier() => container.read(toolProvider.notifier);
  int steps() {
    // How many steps there are to undo, without a look inside.
    final stack = container.read(commandStackProvider.notifier);
    var count = 0;
    while (container.read(commandStackProvider).canUndo) {
      stack.undo();
      count++;
    }
    for (var i = 0; i < count; i++) {
      stack.redo();
    }
    return count;
  }

  ToolResult tap(List<String> under, {bool placed = true, int? face}) =>
      notifier().handleInput(
        ToolInput(
          const Vec2(0.5, 0.25),
          hit: under.isEmpty ? null : c.byId(under.first),
          extraHits: [for (final id in under.skip(1)) c.byId(id)!],
          objects: c.objects,
          placed: placed,
          faceUnder: (_) => face,
        ),
      );

  // The tool, the taps of one use of it, what the last of them is told,
  // and how many steps the taps leave on the undo stack.
  final cases =
      <String, (Tool Function(), List<List<String>>, ScopeRefusal, int)>{
        'Intersection of a sphere and a cone': (
          () => IntersectionTool(newId: newId),
          [
            ['ball'],
            ['cone'],
          ],
          ScopeRefusal.cannotCombine,
          0,
        ),
        // Since intent 019 two spheres have one, and once.
        'Intersection of two spheres, again': (
          () => IntersectionTool(newId: newId),
          [
            ['ball'],
            ['ball2'],
            ['ball2'],
            ['ball'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        // Since intent 019 a circle meets both, up to twice.
        'Intersection of a circle and a sphere, a third time': (
          () => IntersectionTool(newId: newId),
          [
            for (var i = 0; i < 3; i++) ...[
              ['circle'],
              ['ball2'],
            ],
          ],
          ScopeRefusal.alreadyThere,
          2,
        ),
        'Intersection of a circle and a plane, a third time': (
          () => IntersectionTool(newId: newId),
          [
            for (var i = 0; i < 3; i++) ...[
              ['wall'],
              ['circle'],
            ],
          ],
          ScopeRefusal.alreadyThere,
          2,
        ),
        'Intersection of a circle and a cone': (
          () => IntersectionTool(newId: newId),
          [
            ['circle'],
            ['cone'],
          ],
          ScopeRefusal.cannotCombine,
          0,
        ),
        'Intersection of skew lines': (
          () => IntersectionTool(newId: newId),
          [
            ['oa'],
            ['bd'],
          ],
          ScopeRefusal.noCommonPlane,
          0,
        ),
        'Intersection, on no curve': (
          () => IntersectionTool(newId: newId),
          [
            ['flat'],
          ],
          ScopeRefusal.notUsable,
          0,
        ),
        'Intersection of two planes, again': (
          () => IntersectionTool(newId: newId),
          [
            ['wall'],
            ['high'],
            ['high'],
            ['wall'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'Intersection of a cone and a plane, again': (
          () => IntersectionTool(newId: newId),
          [
            ['wall'],
            ['cone'],
            ['cone'],
            ['wall'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'Section, on neither': (
          () => SectionTool(newId: newId),
          [
            ['ab'],
          ],
          ScopeRefusal.wantsPlaneAndSolid,
          0,
        ),
        'Section, a solid and then bare ground': (
          () => SectionTool(newId: newId),
          [
            ['py'],
            [],
          ],
          ScopeRefusal.wantsPlane,
          0,
        ),
        'Section, a plane and then a segment': (
          () => SectionTool(newId: newId),
          [
            ['wall'],
            ['ab'],
          ],
          ScopeRefusal.wantsSolid,
          0,
        ),
        'Section, again': (
          () => SectionTool(newId: newId),
          [
            ['wall'],
            ['drum'],
            ['wall'],
            ['drum'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'Section by a plane that misses': (
          () => SectionTool(newId: newId),
          [
            ['high'],
            ['py'],
          ],
          ScopeRefusal.nothingToShow,
          1,
        ),
        'Area of a sphere': (
          () => AreaTool(newId: newId),
          [
            ['ball'],
          ],
          ScopeRefusal.notAnArea,
          0,
        ),
        'Area of the side of a cone': (
          () => AreaTool(newId: newId),
          [
            ['cone'],
          ],
          ScopeRefusal.notAnArea,
          0,
        ),
        'Volume, again': (
          () => VolumeTool(newId: newId),
          [
            ['ball'],
            ['ball'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'Volume of a segment': (
          () => VolumeTool(newId: newId),
          [
            ['ab'],
          ],
          ScopeRefusal.notUsable,
          0,
        ),
        'Distance to a plane, again': (
          () => DistanceTool(newId: newId),
          [
            ['d'],
            ['wall'],
            ['d'],
            ['wall'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'Distance of two lines, again': (
          () => LineDistanceTool(newId: newId),
          [
            ['oa'],
            ['bd'],
            ['bd'],
            ['oa'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'Angle of skew lines, again': (
          () => AngleTool(newId: newId),
          [
            ['oa'],
            ['bd'],
            ['bd'],
            ['oa'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'Angle of a line and a plane, again': (
          () => AngleTool(newId: newId),
          [
            ['bd'],
            ['wall'],
            ['bd'],
            ['wall'],
          ],
          ScopeRefusal.alreadyThere,
          1,
        ),
        'A planar tool, on a solid': (
          () => RadicalAxisTool(newId: newId),
          [
            ['ball'],
          ],
          ScopeRefusal.notUsable,
          0,
        ),
      };

  for (final MapEntry(key: what, value: (build, taps, reason, undo))
      in cases.entries) {
    test('$what: ${reason.name} in 3D, silence in 2D', () {
      for (final space in [true, false]) {
        container.read(spaceViewProvider.notifier).set(space);
        notifier().activate(build());
        final before = container.read(toolProvider);
        for (final under in taps.take(taps.length - 1)) {
          tap(under);
          expect(notifier().lastRefusal, isNull, reason: 'before the last');
        }
        final result = tap(taps.last);
        expect(notifier().lastRefusal, space ? reason : isNull);
        expect(
          result,
          reason == ScopeRefusal.nothingToShow
              ? isA<ToolCommitted>()
              : isA<ToolIgnored>(),
        );
        expect(steps(), undo);
        if (space) {
          expect(
            container.read(toolProvider),
            isNot(before),
            reason: 'the hint must be told to look',
          );
        }
        // The 2D round starts from the same figure.
        while (container.read(commandStackProvider).canUndo) {
          container.read(commandStackProvider.notifier).undo();
        }
      }
    });
  }

  group('in 3D', () {
    setUp(() => container.read(spaceViewProvider.notifier).set(true));

    test('an empty tap is silent, and a good tap or another tool clears '
        'what was said', () {
      notifier().activate(IntersectionTool(newId: newId));
      tap([]);
      expect(notifier().lastRefusal, isNull);
      tap(['flat']);
      expect(notifier().lastRefusal, ScopeRefusal.notUsable);
      tap(['ab']);
      expect(notifier().lastRefusal, isNull);
      tap(['ab']);
      expect(notifier().lastRefusal, ScopeRefusal.notUsable);
      notifier().activate(AreaTool(newId: newId));
      expect(notifier().lastRefusal, isNull);
    });

    test('with the plane edge-on, the tool\'s own reason comes first, then '
        'the plane, then the general one', () {
      notifier().activate(IntersectionTool(newId: newId));
      tap(['ball'], placed: false);
      tap(['cone'], placed: false);
      expect(notifier().lastRefusal, ScopeRefusal.cannotCombine);
      tap(['flat'], placed: false);
      expect(notifier().lastRefusal, ScopeRefusal.planeEdgeOn);
      tap(['flat']);
      expect(notifier().lastRefusal, ScopeRefusal.notUsable);
    });

    test('the tools that act on what is tapped say nothing', () {
      notifier().activate(NamePointsTool.alphabet());
      expect(tap(['ball']), isA<ToolIgnored>());
      expect(notifier().lastRefusal, isNull);
      notifier().activate(const DeleteTool());
      expect(tap([]), isA<ToolIgnored>());
      expect(notifier().lastRefusal, isNull);
    });

    test('a section that can be seen says nothing', () {
      notifier().activate(SectionTool(newId: newId));
      tap(['py']);
      // Through the pyramid: the plane of one of its faces cuts it in
      // that face.
      tap(['wall']);
      expect(c.objects.whereType<SectionPolygon>().single.isDefined, isTrue);
      expect(notifier().lastRefusal, isNull);
    });
  });
}

late String Function() newId;
