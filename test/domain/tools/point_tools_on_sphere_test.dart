// Intent 032: every tool of space that makes a point makes it on a
// sphere, by the one function they all ask.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/parallel_line.dart';
import 'package:regula/domain/construction/objects/parallel_plane.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_plane.dart';
import 'package:regula/domain/construction/objects/perpendicular_to_plane_line.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/plane_tool.dart';
import 'package:regula/domain/tools/point_and_line_tool.dart';
import 'package:regula/domain/tools/point_and_plane_tool.dart';
import 'package:regula/domain/tools/point_resolution.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_object_tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';

void main() {
  late Construction c;
  late Sphere ball;
  late FreePoint p;
  late FreePoint q;
  late LineThroughTwoPoints pq;
  late ThreePointPlane wall;
  late CircleCenterPoint onWall;
  late Pyramid pyramid;
  var ids = 0;
  String newId() => 'n${ids++}';

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A sphere of radius 5 about (0, 0, 10), seen from above; two points
  /// and a line of the base plane far from it; a wall on the line x = 50
  /// with a circle drawn in it; a pyramid.
  setUp(() {
    ids = 0;
    c = Construction();
    final centre = added(FreePoint(id: 'o', position: Vec2.zero, height: 10));
    final through = added(
      FreePoint(id: 'r', position: const Vec2(3, 4), height: 10),
    );
    ball = added(Sphere(id: 's', centre: centre, through: through));
    p = added(FreePoint(id: 'p', position: const Vec2(30, 0)));
    q = added(FreePoint(id: 'q', position: const Vec2(30, 10)));
    pq = added(LineThroughTwoPoints(id: 'pq', point1: p, point2: q));
    final w1 = added(FreePoint(id: 'w1', position: const Vec2(50, 0)));
    final w2 = added(FreePoint(id: 'w2', position: const Vec2(50, 10)));
    final w3 = added(
      FreePoint(id: 'w3', position: const Vec2(50, 0), height: 10),
    );
    wall = added(
      ThreePointPlane(id: 'wall', point1: w1, point2: w2, point3: w3),
    );
    final k1 = added(
      FreePoint(id: 'k1', position: const Vec2(2, 2), plane: wall),
    );
    final k2 = added(
      FreePoint(id: 'k2', position: const Vec2(3, 2), plane: wall),
    );
    onWall = added(CircleCenterPoint(id: 'k', center: k1, onCircle: k2));
    final base = [
      added(FreePoint(id: 'b0', position: const Vec2(-30, 0))),
      added(FreePoint(id: 'b1', position: const Vec2(-28, 0))),
      added(FreePoint(id: 'b2', position: const Vec2(-29, 2))),
    ];
    final apex = added(
      FreePoint(id: 'apex', position: const Vec2(-29, 1), height: 3),
    );
    pyramid = added(Pyramid(id: 'py', base: base, apex: apex));
  });

  const down = Vec3(0, 0, -1);

  /// A tap at ([x], [y]) of the base plane, seen from straight above, on
  /// whatever of [hits] the canvas found there.
  ToolInput tap(
    double x,
    double y,
    List<GeoObject> hits, {
    bool placed = true,
    Vec3? view = down,
    double snapThreshold = 0,
    double gridSnapStep = 0,
  }) => ToolInput(
    Vec2(x, y),
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    placed: placed,
    viewDirection: view,
    snapThreshold: snapThreshold,
    gridSnapStep: gridSnapStep,
    spacePointOn: (plane) => Vec3(x, y, 0),
    // As the canvas answers: null where the tap is over none of it.
    surfacePointOn: (solid) {
      final sphere = solid is Sphere ? solid.sphere3 : null;
      final meets = sphere?.meetLine(Vec3(x, y, 0), Vec3.unitZ);
      return meets == null ? null : Vec3(x, y, meets.$2);
    },
  );

  /// Gives [tool] each of [taps] through the scope, as the notifier does,
  /// applies what it commits and returns every result.
  List<ToolResult> give(Tool tool, List<ToolInput> taps) {
    final scope = PlaneScope();
    final results = <ToolResult>[];
    for (final input in taps) {
      final result = tool.onInput(scope.adapt(input, tool, newId).input!);
      results.add(result);
      if (result case ToolCommitted(:final command)) {
        scope.commit(command).apply(c);
      }
    }
    return results;
  }

  List<PointOnSphere> onTheBall() =>
      c.objects.whereType<PointOnSphere>().toList();

  group('resolveSpacePoint', () {
    test('a sphere in front of the ground takes the point', () {
      final made = resolveSpacePoint(tap(3, 0, [ball]), newId);
      expect(made.refusal, isNull);
      final point = made.resolved!.point as PointOnSphere;
      expect(made.resolved!.isNew, isTrue);
      expect(point.sphere, same(ball));
      expect(
        point.spacePosition!.distanceTo(const Vec3(3, 0, 14)),
        lessThan(1e-12),
      );
    });

    test('a sphere behind the ground is seen through to the plane', () {
      final made = resolveSpacePoint(
        tap(3, 0, [ball], view: Vec3.unitZ),
        newId,
      );
      expect(made.resolved!.point, isA<FreePoint>());
      expect(made.resolved!.point.position, const Vec2(3, 0));
    });

    test('an existing point is taken, whatever is under it', () {
      final made = resolveSpacePoint(tap(30, 0, [p, pq, ball]), newId);
      expect(made.resolved, (point: p, isNew: false));
      expect(ids, 0);
    });

    test('a line of the plane takes a glued point, and the sphere behind '
        'the line in the list does not', () {
      final made = resolveSpacePoint(tap(30, 4, [pq, ball]), newId);
      final point = made.resolved!.point as PointOnObject;
      expect(point.curve, same(pq));
      expect(point.position!.distanceTo(const Vec2(30, 4)), lessThan(1e-12));
    });

    test('a circle of another plane takes nothing: the tap is the '
        'ground\'s', () {
      final made = resolveSpacePoint(tap(40, 0, [onWall]), newId);
      expect(made.refusal, isNull);
      expect(made.resolved!.point, isA<FreePoint>());
    });

    test('a solid, a plane\'s patch: no point behind it, and the reason', () {
      for (final ground in <GeoObject>[pyramid, wall]) {
        final made = resolveSpacePoint(tap(-29, 1, [ground]), newId);
        expect(made.resolved, isNull);
        expect(made.refusal, ScopeRefusal.wantsPoint);
      }
      expect(ids, 0);
    });

    test('a sphere in front of a solid still takes the point', () {
      final made = resolveSpacePoint(tap(3, 0, [ball, pyramid]), newId);
      expect(made.resolved!.point, isA<PointOnSphere>());
    });

    test('bare ground: a free point, on the grid when the grid is on', () {
      final made = resolveSpacePoint(
        tap(12.2, 7.9, [], gridSnapStep: 1),
        newId,
      );
      expect(made.resolved!.point.position, const Vec2(12, 8));
    });

    test('a tap that names no point of the plane and is on nothing makes '
        'none, and says nothing', () {
      final made = resolveSpacePoint(tap(3, 0, [], placed: false), newId);
      expect(made.resolved, isNull);
      expect(made.refusal, isNull);
    });
  });

  group('a transform of space takes its later points on a sphere', () {
    test('Translate: a vector from a point of the plane to a point of the '
        'sphere, in one command', () {
      final before = c.objects.length;
      final tool = TransformObjectTool.translate(newId: newId);
      final results = give(tool, [
        tap(30, 10, [q]),
        tap(30, 0, [p]),
        tap(3, 0, [ball]),
      ]);
      final committed = results.last as ToolCommitted;
      final end = onTheBall().single;
      expect(
        (c.objects.last as GeoPoint).spacePosition!.distanceTo(
          const Vec3(3, 10, 14),
        ),
        lessThan(1e-12),
      );
      expect(c.objects.last.parents, contains(end));
      committed.command.undo(c);
      expect(c.objects, hasLength(before));
    });

    for (final (name, make, image) in [
      (
        'Reflect in a point',
        () => TransformObjectTool.reflectAboutPoint(newId: newId),
        const Vec3(-24, 0, 28),
      ),
      (
        'Dilate',
        () => TransformObjectTool.dilate(newId: newId, ratio: 2),
        const Vec3(57, 0, -14),
      ),
    ]) {
      test('$name: the centre is a point of the sphere', () {
        final before = c.objects.length;
        final results = give(make(), [
          tap(30, 0, [p]),
          tap(3, 0, [ball]),
        ]);
        expect(onTheBall(), hasLength(1));
        expect(
          (c.objects.last as GeoPoint).spacePosition!.distanceTo(image),
          lessThan(1e-12),
        );
        (results.last as ToolCommitted).command.undo(c);
        expect(c.objects, hasLength(before));
      });
    }

    test('a sphere behind the ground is seen through, and a solid is still '
        'refused', () {
      final tool = TransformObjectTool.reflectAboutPoint(newId: newId);
      final results = give(tool, [
        tap(30, 0, [p]),
        tap(-29, 1, [pyramid]),
        tap(3, 0, [ball], view: Vec3.unitZ),
      ]);
      expect((results[1] as ToolRefused).reason, ScopeRefusal.wantsPoint);
      expect(results[2], isA<ToolCommitted>());
      expect(onTheBall(), isEmpty);
    });
  });

  group('a point and a plane', () {
    for (final (name, build, kind) in <(String, PointAndPlaneBuilder, Type)>[
      (
        'Perpendicular to a plane',
        buildPerpendicularToPlane,
        PerpendicularToPlaneLine,
      ),
      ('Parallel plane', buildParallelPlane, ParallelPlane),
    ]) {
      PointAndPlaneTool tool() => PointAndPlaneTool(newId: newId, build: build);

      for (final planeFirst in [true, false]) {
        test('$name: a tap on the sphere and a tap on the plane, '
            '${planeFirst ? 'the plane' : 'the sphere'} first, in one '
            'command', () {
          final before = c.objects.length;
          final taps = [
            tap(3, 0, [ball]),
            tap(50, 5, [wall]),
          ];
          final results = give(
            tool(),
            planeFirst ? taps.reversed.toList() : taps,
          );
          expect(results.first, isA<ToolAccepted>());
          final on = onTheBall().single;
          expect(
            on.spacePosition!.distanceTo(const Vec3(3, 0, 14)),
            lessThan(1e-12),
          );
          final built = c.objects.last;
          expect(built.runtimeType, kind);
          expect(built.parents, [on, wall]);
          expect(built.isDefined, isTrue);
          expect(c.objects, hasLength(before + 2));
          (results.last as ToolCommitted).command.undo(c);
          expect(c.objects, hasLength(before));
        });
      }

      test('$name: a line takes a glued point, and two lines their '
          'meet', () {
        final across = added(
          LineThroughTwoPoints(
            id: 'across',
            point1: added(FreePoint(id: 'x1', position: const Vec2(20, 4))),
            point2: added(FreePoint(id: 'x2', position: const Vec2(40, 4))),
          ),
        );
        give(tool(), [
          tap(30, 7, [pq], snapThreshold: 1),
          tap(50, 5, [wall]),
        ]);
        final glued = c.objects.whereType<PointOnObject>().single;
        expect(glued.curve, same(pq));
        give(tool(), [
          tap(30.2, 4.1, [pq, across], snapThreshold: 1),
          tap(50, 5, [wall]),
        ]);
        final meet = c.objects.whereType<IntersectionPoint>().single;
        expect(meet.position!.distanceTo(const Vec2(30, 4)), lessThan(1e-12));
        expect(c.objects.last.parents, [meet, wall]);
      });

      test('$name: bare ground is a free point, as it was', () {
        final results = give(tool(), [
          tap(12, 7, []),
          tap(50, 5, [wall]),
        ]);
        expect(results.last, isA<ToolCommitted>());
        expect(c.objects.last.parents.first, isA<FreePoint>());
        expect(onTheBall(), isEmpty);
      });

      test('$name: with its point held, a sphere, a line and a second '
          'point are said to be no use', () {
        final held = tool();
        final results = give(held, [
          tap(30, 0, [p]),
          tap(3, 0, [ball]),
          tap(30, 7, [pq]),
          tap(30, 10, [q]),
        ]);
        for (final result in results.skip(1)) {
          expect((result as ToolIgnored).why, ScopeRefusal.notUsable);
        }
        expect(held.previewObjectIds, ['p']);
        expect(onTheBall(), isEmpty);
      });

      test('$name: with its plane held, a solid or a second plane has no '
          'point behind it, and a sphere behind the ground is seen '
          'through', () {
        final held = tool();
        final results = give(held, [
          tap(50, 5, [wall]),
          tap(-29, 1, [pyramid]),
          tap(50, 5, [wall]),
          tap(3, 0, [ball], view: Vec3.unitZ),
        ]);
        expect((results[1] as ToolRefused).reason, ScopeRefusal.wantsPoint);
        expect((results[2] as ToolRefused).reason, ScopeRefusal.wantsPoint);
        expect(results[3], isA<ToolCommitted>());
        expect(onTheBall(), isEmpty);
      });
    }
  });

  group('a point and a line', () {
    for (final (name, build, kind) in <(String, PointAndLineBuilder, Type)>[
      ('Parallel line', ParallelLine.new, ParallelLine),
      ('Perpendicular plane', buildPerpendicularPlane, PerpendicularPlane),
    ]) {
      PointAndLineTool tool() =>
          PointAndLineTool(newId: newId, build: build, scope: ToolScope.space);

      for (final lineFirst in [true, false]) {
        test('$name: a tap on the sphere and a tap on the line, '
            '${lineFirst ? 'the line' : 'the sphere'} first, in one '
            'command', () {
          final before = c.objects.length;
          final taps = [
            tap(3, 0, [ball]),
            tap(30, 7, [pq]),
          ];
          final results = give(
            tool(),
            lineFirst ? taps.reversed.toList() : taps,
          );
          expect(results.first, isA<ToolAccepted>());
          final on = onTheBall().single;
          final built = c.objects.last;
          expect(built.runtimeType, kind);
          expect(built.parents, [on, pq]);
          expect(built.isDefined, isTrue);
          expect(c.objects, hasLength(before + 2));
          (results.last as ToolCommitted).command.undo(c);
          expect(c.objects, hasLength(before));
        });
      }

      test('$name: with the line held a second line takes a glued point, '
          'and a circle of the plane does too', () {
        final across = added(
          LineThroughTwoPoints(
            id: 'across',
            point1: added(FreePoint(id: 'x1', position: const Vec2(20, 4))),
            point2: added(FreePoint(id: 'x2', position: const Vec2(40, 4))),
          ),
        );
        final results = give(tool(), [
          tap(30, 7, [pq]),
          tap(25, 4, [across], snapThreshold: 1),
        ]);
        expect(results.last, isA<ToolCommitted>());
        final glued = c.objects.whereType<PointOnObject>().single;
        expect(glued.curve, same(across));
        expect(c.objects.last.parents, [glued, pq]);

        final round = added(
          CircleCenterPoint(id: 'round', center: p, onCircle: q),
        );
        give(tool(), [
          tap(40, 0, [round], snapThreshold: 1),
          tap(30, 7, [pq]),
        ]);
        expect(
          (c.objects.last.parents.first as PointOnObject).curve,
          same(round),
        );
      });

      test('$name: with its point held, a sphere and a second point are '
          'said to be no use', () {
        final held = tool();
        final results = give(held, [
          tap(30, 0, [p]),
          tap(3, 0, [ball]),
          tap(30, 10, [q]),
        ]);
        for (final result in results.skip(1)) {
          expect((result as ToolIgnored).why, ScopeRefusal.notUsable);
        }
        expect(onTheBall(), isEmpty);
      });

      test('$name: no point behind a solid, and a sphere behind the ground '
          'is seen through', () {
        final results = give(tool(), [
          tap(30, 7, [pq]),
          tap(-29, 1, [pyramid]),
          tap(3, 0, [ball], view: Vec3.unitZ),
        ]);
        expect((results[1] as ToolRefused).reason, ScopeRefusal.wantsPoint);
        expect(results[2], isA<ToolCommitted>());
        expect(onTheBall(), isEmpty);
      });
    }

    test('as a tool of the plane it sees through a sphere, as it did: the '
        'perpendicular is through a point of the plane', () {
      final tool = PointAndLineTool(newId: newId, build: PerpendicularLine.new);
      final results = give(tool, [
        tap(30, 7, [pq]),
        tap(3, 0, [ball]),
      ]);
      expect(results.last, isA<ToolCommitted>());
      expect(onTheBall(), isEmpty);
      expect(c.objects.last.parents.first, isA<FreePoint>());
    });
  });

  group('a new point of space held by a tool is marked where it is', () {
    test('on a sphere and on bare ground: one or the other list', () {
      for (final tool in <SpacePointPreview>[
        PointAndPlaneTool(newId: newId, build: buildParallelPlane),
        PointAndLineTool(
          newId: newId,
          build: ParallelLine.new,
          scope: ToolScope.space,
        ),
        PlaneTool(newId: newId),
        TwoPointTool(
          newId: newId,
          scope: ToolScope.space,
          build: (id, a, b) => Segment(id: id, point1: a, point2: b),
        ),
      ]) {
        give(tool, [
          tap(3, 0, [ball]),
        ]);
        expect(tool.previewPositions, isEmpty, reason: '$tool');
        expect(tool.previewSpacePositions, hasLength(1));
        expect(
          tool.previewSpacePositions.single.distanceTo(const Vec3(3, 0, 14)),
          lessThan(1e-12),
        );
        tool.reset();
        expect(tool.previewSpacePositions, isEmpty);
        give(tool, [tap(12, 7, [])]);
        expect(tool.previewPositions, [const Vec2(12, 7)]);
        expect(tool.previewSpacePositions, isEmpty);
        tool.reset();
      }
    });

    test('Translate: the start of its vector, held on the sphere', () {
      final tool = TransformObjectTool.translate(newId: newId);
      give(tool, [
        tap(30, 0, [p]),
        tap(3, 0, [ball]),
      ]);
      expect(tool.previewSpacePositions, hasLength(1));
    });
  });

  group('the ladder itself, for the tools that hand it a tap unfiltered', () {
    test('Segment: a circle of another plane takes no point, whose place '
        'the tap could not say', () {
      final tool = TwoPointTool(
        newId: newId,
        scope: ToolScope.space,
        build: (id, a, b) => Segment(id: id, point1: a, point2: b),
      );
      give(tool, [
        tap(40, 0, [onWall]),
        tap(30, 0, [p]),
      ]);
      final end = c.objects.whereType<Segment>().single.point1;
      expect(end, isA<FreePoint>(), reason: '$end');
    });
  });
}
