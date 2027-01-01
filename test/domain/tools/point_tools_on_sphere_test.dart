// Intent 032: every tool of space that makes a point makes it on a
// sphere, by the one function they all ask.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/plane_scope.dart';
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
