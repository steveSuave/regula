// Intent 031: the Great-circle arc tool. Two taps on points of one sphere
// draw the arc between them.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/great_circle_arc_tool.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  late FreePoint centre;
  late FreePoint through;
  late Sphere ball;
  late GreatCircleArcTool tool;
  var ids = 0;
  String newId() => 'n${ids++}';

  /// A sphere of radius 5 about (0, 0, 10), seen from above.
  setUp(() {
    ids = 0;
    c = Construction();
    centre = FreePoint(id: 'o', position: Vec2.zero, height: 10);
    through = FreePoint(id: 'r', position: const Vec2(3, 4), height: 10);
    ball = Sphere(id: 's', centre: centre, through: through);
    c
      ..add(centre)
      ..add(through)
      ..add(ball);
    tool = GreatCircleArcTool(newId: newId);
  });

  /// A tap at ([x], [y]) of the base plane, seen from straight above, on
  /// whatever of [hits] the canvas found there.
  ToolInput tap(double x, double y, List<GeoObject> hits) => ToolInput(
    Vec2(x, y),
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    viewDirection: const Vec3(0, 0, -1),
    spacePointOn: (plane) => Vec3(x, y, 0),
    surfacePointOn: (solid) {
      final sphere = solid is GeoSphere ? solid.sphere3 : null;
      final meets = sphere?.meetLine(Vec3(x, y, 0), Vec3.unitZ);
      return meets == null ? null : Vec3(x, y, meets.$2);
    },
  );

  /// Hands [input] to the tool as the notifier does, through the scope,
  /// and applies what it commits.
  ToolResult give(ToolInput input) {
    final scoped = PlaneScope().adapt(input, tool, newId);
    final result = scoped.input == null
        ? ToolRefused(scoped.refusal!)
        : tool.onInput(scoped.input!);
    if (result is ToolCommitted) {
      result.command.apply(c);
    }
    return result;
  }

  GreatCircleArc theArc() => c.objects.whereType<GreatCircleArc>().single;

  test('two taps on bare sphere are two points and the arc between them, in '
      'one command and one undo', () {
    expect(give(tap(3, 0, [ball])), isA<ToolAccepted>());
    expect(tool.hasPartialInput, isTrue);
    expect(tool.previewSpacePositions, [const Vec3(3, 0, 14)]);
    final result = give(tap(0, -4, [ball]));
    expect(result, isA<ToolCommitted>());
    expect(tool.hasPartialInput, isFalse);
    final points = c.objects.whereType<PointOnSphere>().toList();
    expect(points, hasLength(2));
    final arc = theArc();
    expect(arc.isDefined, isTrue);
    expect(arc.sphere, same(ball));
    expect(arc.start, same(points[0]));
    expect(arc.end, same(points[1]));
    expect(arc.plane.long, isFalse);
    // The angle between (3, 0, 4) and (0, -4, 3) from the centre.
    expect(arc.sweep, closeTo(math.acos(12 / 25), 1e-12));
    expect(c.objects.whereType<GreatCirclePlane>(), hasLength(1));
    (result as ToolCommitted).command.undo(c);
    expect(c.objects, hasLength(3));
  });

  test('takes two points of the sphere that are there, and adds the plane '
      'and the arc only', () {
    final p = PointOnSphere.near(
      id: 'p',
      sphere: ball,
      position: const Vec3(3, 0, 14),
    );
    c.add(p);
    expect(give(tap(3, 0, [p, ball])), isA<ToolAccepted>());
    expect(tool.previewObjectIds, ['p']);
    // The point the sphere is drawn through is on it by construction.
    expect(give(tap(3, 4, [through])), isA<ToolCommitted>());
    expect(c.objects, hasLength(6));
    expect(theArc().start, same(p));
    expect(theArc().end, same(through));
  });

  test('a point that is on no sphere is refused with the reason, the first '
      'point kept', () {
    final free = FreePoint(id: 'f', position: const Vec2(40, 0));
    c.add(free);
    final refused = give(tap(40, 0, [free]));
    expect((refused as ToolRefused).reason, ScopeRefusal.notOneSphere);
    expect(tool.hasPartialInput, isFalse);
    // The centre is a point, and not one of the sphere.
    expect(
      (give(tap(0, 0, [centre])) as ToolRefused).reason,
      ScopeRefusal.notOneSphere,
    );
    expect(give(tap(3, 0, [ball])), isA<ToolAccepted>());
    expect(
      (give(tap(40, 0, [free])) as ToolRefused).reason,
      ScopeRefusal.notOneSphere,
    );
    expect(tool.hasPartialInput, isTrue);
    // Bare ground beside the sphere makes no point at all.
    expect(
      (give(tap(60, 60, [])) as ToolRefused).reason,
      ScopeRefusal.notOneSphere,
    );
    expect(c.objects, hasLength(4));
    expect(give(tap(0, -4, [ball])), isA<ToolCommitted>());
  });

  test('two points of two spheres share none, and are refused', () {
    final m = FreePoint(id: 'm', position: const Vec2(30, 0), height: 10);
    final other = FixedRadiusSphere(id: 't', centre: m, radius: 5);
    c
      ..add(m)
      ..add(other);
    expect(give(tap(3, 0, [ball])), isA<ToolAccepted>());
    final refused = give(tap(31, 0, [other]));
    expect((refused as ToolRefused).reason, ScopeRefusal.notOneSphere);
    expect(c.objects.whereType<GreatCircleArc>(), isEmpty);
    expect(tool.hasPartialInput, isTrue);
  });

  test('the same two points again, either way round, are already there', () {
    give(tap(3, 0, [ball]));
    give(tap(0, -4, [ball]));
    final points = c.objects.whereType<PointOnSphere>().toList();
    for (final (first, second) in [
      (points[0], points[1]),
      (points[1], points[0]),
    ]) {
      tool.reset();
      expect(give(tap(0, 0, [first])), isA<ToolAccepted>());
      final again = give(tap(0, 0, [second]));
      expect((again as ToolIgnored).why, ScopeRefusal.alreadyThere);
    }
    expect(c.objects.whereType<GreatCircleArc>(), hasLength(1));
  });

  test('the same point twice is nothing', () {
    final p = PointOnSphere.near(
      id: 'p',
      sphere: ball,
      position: const Vec3(3, 0, 14),
    );
    c.add(p);
    give(tap(3, 0, [p]));
    expect(give(tap(3, 0, [p])), isA<ToolIgnored>());
    expect(tool.hasPartialInput, isTrue);
  });

  test('two points on two spheres that share them take the sphere under '
      'the tap, else the older', () {
    // A second sphere about the same centre through the same point is
    // drawn through it too.
    final twin = Sphere(id: 's2', centre: centre, through: through);
    c.add(twin);
    final p = PointOnSphere.near(
      id: 'p',
      sphere: ball,
      position: const Vec3(3, 0, 14),
    );
    c.add(p);
    // `p` is on `ball` only, so the arc is on `ball`.
    give(tap(3, 4, [through]));
    give(tap(3, 0, [p, twin]));
    expect(theArc().sphere, same(ball));
  });

  test('a reset forgets the first point', () {
    give(tap(3, 0, [ball]));
    tool.reset();
    expect(tool.hasPartialInput, isFalse);
    expect(tool.previewSpacePositions, isEmpty);
    expect(give(tap(0, -4, [ball])), isA<ToolAccepted>());
    expect(c.objects, hasLength(3));
  });
}
