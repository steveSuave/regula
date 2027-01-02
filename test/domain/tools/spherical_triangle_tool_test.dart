// Intent 031, stage B: the Spherical triangle tool, and the Angle and
// Area tools on a triangle of a sphere.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/arc_angle.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/spherical_triangle.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/angle_tool.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/great_circle_arc_tool.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/polygon_tool.dart';
import 'package:regula/domain/tools/spherical_triangle_tool.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  late FreePoint centre;
  late FreePoint through;
  late Sphere ball;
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

  /// Hands [input] to [tool] as the notifier does, through the scope,
  /// and applies what it commits.
  ToolResult give(Tool tool, ToolInput input) {
    final scoped = PlaneScope().adapt(input, tool, newId);
    final result = scoped.input == null
        ? ToolRefused(scoped.refusal!)
        : tool.onInput(scoped.input!);
    if (result is ToolCommitted) {
      result.command.apply(c);
    }
    return result;
  }

  SphericalTriangle theTriangle() =>
      c.objects.whereType<SphericalTriangle>().single;

  /// Three taps on the top of the sphere.
  SphericalTriangle drawn() {
    final tool = SphericalTriangleTool(newId: newId);
    give(tool, tap(3, 0, [ball]));
    give(tool, tap(0, 3, [ball]));
    give(tool, tap(-2, -2, [ball]));
    return theTriangle();
  }

  group('the Spherical triangle tool', () {
    test('three taps on bare sphere are three points, three arcs and the '
        'triangle, in one command and one undo', () {
      final tool = SphericalTriangleTool(newId: newId);
      expect(give(tool, tap(3, 0, [ball])), isA<ToolAccepted>());
      expect(give(tool, tap(0, 3, [ball])), isA<ToolAccepted>());
      expect(tool.hasPartialInput, isTrue);
      expect(tool.previewSpacePositions, [
        const Vec3(3, 0, 14),
        const Vec3(0, 3, 14),
      ]);
      final result = give(tool, tap(-2, -2, [ball]));
      expect(result, isA<ToolCommitted>());
      expect(tool.hasPartialInput, isFalse);
      final points = c.objects.whereType<PointOnSphere>().toList();
      expect(points, hasLength(3));
      expect(c.objects.whereType<GreatCirclePlane>(), hasLength(3));
      expect(c.objects.whereType<GreatCircleArc>(), hasLength(3));
      final t = theTriangle();
      expect(t.isDefined, isTrue);
      expect(t.corners, points);
      expect(t.sphere, same(ball));
      expect(t.attributes.fillAlpha, PolygonTool.defaultFillAlpha);
      expect(t.area, greaterThan(0));
      (result as ToolCommitted).command.undo(c);
      expect(c.objects, hasLength(3));
    });

    test('arcs that are there are used and not doubled, whichever way '
        'round they were drawn', () {
      final arcs = GreatCircleArcTool(newId: newId);
      give(arcs, tap(3, 0, [ball]));
      give(arcs, tap(0, 3, [ball]));
      final first = c.objects.whereType<GreatCircleArc>().single;
      final p = first.start;
      final q = first.end;
      final tool = SphericalTriangleTool(newId: newId);
      // The other way round from how the arc was drawn.
      expect(give(tool, tap(0, 3, [q, ball])), isA<ToolAccepted>());
      expect(tool.previewObjectIds, [q.id]);
      expect(give(tool, tap(3, 0, [p, ball])), isA<ToolAccepted>());
      expect(give(tool, tap(-2, -2, [ball])), isA<ToolCommitted>());
      expect(c.objects.whereType<GreatCircleArc>(), hasLength(3));
      expect(c.objects.whereType<PointOnSphere>(), hasLength(3));
      final t = theTriangle();
      expect(t.sides.first, same(first));

      // The same three points again: nothing to make.
      final third = t.corners.singleWhere(
        (corner) => corner != p && corner != q,
      );
      give(tool, tap(3, 0, [p, ball]));
      give(tool, tap(0, 3, [q, ball]));
      final again = give(tool, tap(-2, -2, [third, ball]));
      expect(again, isA<ToolIgnored>());
      expect((again as ToolIgnored).why, ScopeRefusal.alreadyThere);
      expect(tool.hasPartialInput, isFalse);
      expect(c.objects.whereType<SphericalTriangle>(), hasLength(1));
    });

    test('a point of no sphere, or of another sphere, is refused with the '
        'reason and the taps so far are kept', () {
      final away = FreePoint(id: 'f', position: const Vec2(40, 40));
      final other = Sphere(
        id: 's2',
        centre: FreePoint(id: 'o2', position: const Vec2(30, 0), height: 10),
        through: FreePoint(id: 'r2', position: const Vec2(33, 4), height: 10),
      );
      c
        ..add(away)
        ..add(other.centre)
        ..add(other.through)
        ..add(other);
      final tool = SphericalTriangleTool(newId: newId);
      expect(give(tool, tap(3, 0, [ball])), isA<ToolAccepted>());
      for (final input in [
        tap(40, 40, [away]),
        tap(31, 0, [other]),
      ]) {
        final result = give(tool, input);
        expect(result, isA<ToolRefused>());
        expect((result as ToolRefused).reason, ScopeRefusal.notOneSphere);
      }
      expect(give(tool, tap(0, 3, [ball])), isA<ToolAccepted>());
      // The same point twice is no corner.
      final second = tool.previewSpacePositions.last;
      expect(second, const Vec3(0, 3, 14));
      expect(give(tool, tap(-2, -2, [ball])), isA<ToolCommitted>());
      expect(theTriangle().sphere, same(ball));
      tool.reset();
      expect(tool.hasPartialInput, isFalse);
    });
  });

  group('the Angle tool on a sphere', () {
    test(
      'a tap inside a triangle is its angle at the nearest corner, once',
      () {
        final t = drawn();
        final tool = AngleTool(newId: newId);
        // Near the corner at (3, 0).
        final result = give(tool, tap(2.4, 0.1, [t, ball]));
        expect(result, isA<ToolCommitted>());
        final angle = c.objects.whereType<ArcAngle>().single;
        expect(angle.vertex, same(t.corners[0]));
        expect(angle.measure, closeTo(t.triangle!.angleAt(0), 1e-12));
        expect(tool.hasPartialInput, isFalse);
        final again = give(tool, tap(2.3, 0.2, [t, ball]));
        expect((again as ToolIgnored).why, ScopeRefusal.alreadyThere);
        // Near another corner it is another angle.
        expect(give(tool, tap(0.1, 2.4, [t, ball])), isA<ToolCommitted>());
        final angles = c.objects.whereType<ArcAngle>().toList();
        expect(angles, hasLength(2));
        expect(angles[1].vertex, same(t.corners[1]));
        (result as ToolCommitted).command.undo(c);
        expect(c.objects.whereType<ArcAngle>(), hasLength(1));
      },
    );

    test('a triangle round the back is tapped through the sphere', () {
      final tool = SphericalTriangleTool(newId: newId);
      // Three points on the underside, made where the taps are and
      // carried to the far side.
      final under = [
        for (final (x, y) in [(3.0, 0.0), (0.0, 3.0), (-2.0, -2.0)])
          PointOnSphere.near(
            id: newId(),
            sphere: ball,
            position: Vec3(x, y, 6),
          ),
      ];
      under.forEach(c.add);
      for (final (i, (x, y)) in [
        (3.0, 0.0),
        (0.0, 3.0),
        (-2.0, -2.0),
      ].indexed) {
        give(tool, tap(x, y, [under[i], ball]));
      }
      final t = theTriangle();
      expect(t.isDefined, isTrue);
      expect(t.corners.every((p) => p.spacePosition!.z < 10), isTrue);
      final result = give(AngleTool(newId: newId), tap(0.1, 2.4, [t, ball]));
      expect(result, isA<ToolCommitted>());
      expect(c.objects.whereType<ArcAngle>().single.vertex, same(t.corners[1]));
    });

    test('two taps on two arcs that share an end are the angle between '
        'them there; an arc that shares none is passed over', () {
      final t = drawn();
      final [ab, bc, ca] = t.sides;
      final lone = GreatCircleArcTool(newId: newId);
      give(lone, tap(-3, 2, [ball]));
      give(lone, tap(-1, 4, [ball]));
      final apart = c.objects.whereType<GreatCircleArc>().last;

      final tool = AngleTool(newId: newId);
      expect(give(tool, tap(1.5, 1.5, [ab, ball])), isA<ToolAccepted>());
      expect(tool.hasPartialInput, isTrue);
      expect(tool.previewObjectIds, [ab.id]);
      expect(give(tool, tap(-2, 3, [apart, ball])), isA<ToolIgnored>());
      expect(give(tool, tap(1.5, 1.5, [ab, ball])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
      expect(give(tool, tap(-1, 0.5, [bc, ball])), isA<ToolCommitted>());
      expect(tool.hasPartialInput, isFalse);
      final angle = c.objects.whereType<ArcAngle>().single;
      expect(angle.vertex, same(t.corners[1]));
      expect(angle.arc1, same(ab));
      expect(angle.arc2, same(bc));
      expect(angle.measure, closeTo(t.triangle!.angleAt(1), 1e-12));

      // The same two in the other order are the same angle.
      give(tool, tap(-1, 0.5, [bc, ball]));
      final again = give(tool, tap(1.5, 1.5, [ab, ball]));
      expect((again as ToolIgnored).why, ScopeRefusal.alreadyThere);
      // Escape drops the arc held.
      give(tool, tap(0.5, -1, [ca, ball]));
      tool.reset();
      expect(tool.hasPartialInput, isFalse);
    });

    test('a point still starts an angle over three points', () {
      final t = drawn();
      final tool = AngleTool(newId: newId);
      expect(give(tool, tap(3, 0, [t.corners[0], ball])), isA<ToolAccepted>());
      expect(give(tool, tap(0, 3, [t.corners[1], ball])), isA<ToolAccepted>());
      expect(
        give(tool, tap(-2, -2, [t.corners[2], ball])),
        isA<ToolCommitted>(),
      );
      expect(c.objects.whereType<ArcAngle>(), isEmpty);
    });
  });

  test('the Area tool reads a triangle of a sphere: the excess times the '
      'squared radius', () {
    final t = drawn();
    final result = give(AreaTool(newId: newId), tap(0.3, 0.3, [t, ball]));
    expect(result, isA<ToolCommitted>());
    final area = c.objects.whereType<AreaMeasurement>().single;
    expect(area.subject, same(t));
    expect(area.value, closeTo(t.triangle!.excess * 25, 1e-10));
    expect(area.value, lessThan(2 * math.pi * 25));
    expect(area.anchor, isNull);
    expect(area.spaceAnchor, t.triangle!.middle);
  });
}
