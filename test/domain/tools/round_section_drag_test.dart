// Intent 015: a point on the curved edge of a section, through the
// gestures and the commands a user makes and not only at the object.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/command_stack.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/locus.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/point_resolution.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  CircleCenterPoint base() => added(
    CircleCenterPoint(
      id: 'base',
      center: point('o', 0, 0),
      onCircle: point('r', 30, 0),
    ),
  );

  ThreePointPlane plane(double x, double height, double x3, double h3) => added(
    ThreePointPlane(
      id: 'pl',
      point1: point('p1', x, 0, height),
      point2: point('p2', x, 10, height),
      point3: point('p3', x3, 0, h3),
    ),
  );

  /// A cone of radius 30 and height 40, or a cylinder, cut by [plane].
  RoundSection cutCone(double x, double height, double x3, double h3) => added(
    RoundSection(
      id: 's',
      solid: added(Cone(id: 'k', base: base(), apex: point('a', 0, 0, 40))),
      plane: plane(x, height, x3, h3),
    ),
  );
  RoundSection cutCylinder(double x, double height, double x3, double h3) =>
      added(
        RoundSection(
          id: 's',
          solid: added(
            Cylinder(id: 'k', base: base(), top: point('a', 0, 0, 40)),
          ),
          plane: plane(x, height, x3, h3),
        ),
      );

  PointOnObject glued(RoundSection section, double angle, [String id = 'g']) =>
      added(PointOnObject(id: id, curve: section, parameter: angle));

  /// The section is on the surface of its solid at [g], over the foot
  /// at [angle].
  void expectOver(RoundSection section, PointOnObject g, double angle) {
    final solid = section.solid.shape! as DiscSolidShape;
    final p = g.spacePosition!;
    final level = p.z / 40;
    final reach = 30 * (solid is ConeShape ? 1 - level : 1.0);
    expect(p.x, closeTo(reach * math.cos(angle), 1e-9));
    expect(p.y, closeTo(reach * math.sin(angle), 1e-9));
  }

  setUp(() => c = Construction());

  group('the parameter', () {
    test('is the base circle\'s angle: a glued point stands over that '
        'point of the rim', () {
      final section = cutCone(0, 10, 100, 30);
      for (final angle in const [0.0, 1.0, 2.5, -2.0]) {
        expectOver(section, glued(section, angle, 'g$angle'), angle);
      }
    });

    test('a real angle through the complex form is the real point, to the '
        'bit, and the form is on the conic off the real line too', () {
      final section = cutCone(0, 10, 100, 30);
      final own = section.ownParameter;
      final conic = section.conic!;
      for (var i = 0; i < 12; i++) {
        final angle = i * 0.5;
        final g = glued(section, angle, 'g$i');
        final p = own.pointAt(Complex(angle));
        expect((p.x.im, p.y.im, p.w.re, p.w.im), (0, 0, 1, 0));
        expect(g.position, Vec2(p.x.re, p.y.re));
        expect(conic.containsPoint(own.pointAt(Complex(angle, 0.4))), isTrue);
      }
    });

    test('nearest: what a fine walk along the edge finds', () {
      final random = math.Random(4);
      for (final (kind, x, h, x3, h3) in const [
        ('cone', 0.0, 10.0, 100.0, 30.0),
        ('cone', -5.0, 10.0, 25.0, 50.0),
        ('cone', 0.001, 0.0, 0.001, 50.0), // a sharp hyperbola
        ('cylinder', 0.0, 20.0, 100.0, 220.0),
      ]) {
        c = Construction();
        final section = kind == 'cone'
            ? cutCone(x, h, x3, h3)
            : cutCylinder(x, h, x3, h3);
        final walk = [
          for (final arc in section.cut!.arcs) ...arc.polyline(1e-4),
        ];
        for (var i = 0; i < 60; i++) {
          final centre = section.cut!.centre;
          final p =
              centre +
              Vec2(random.nextDouble() - 0.5, random.nextDouble() - 0.5) * 120;
          final angle = section.ownParameter.near(p)!;
          final at = section.ownParameter.pointAt(Complex(angle));
          final found = Vec2(at.x.re, at.y.re).distanceTo(p);
          final best = walk.map(p.distanceTo).reduce(math.min);
          expect(found, lessThan(best + 1e-3), reason: '$kind $x, from $p');
        }
      }
    });
  });

  group('gluing by a tap', () {
    ResolvedPoint tap(RoundSection section, Vec2 at) => resolvePoint(
      ToolInput(
        at,
        hit: section,
        objects: c.objects,
        snapThreshold: 5,
        plane: section.plane,
      ),
      () => 'new',
    );

    test('puts the point on the curved edge, under the tap', () {
      final section = cutCone(0, 10, 100, 30);
      final on = glued(section, 2).position!;
      final resolved = tap(section, on + const Vec2(0.5, 0.5));
      final point = resolved.point as PointOnObject;
      expect(point.curve, same(section));
      expect(point.position!.distanceTo(on), lessThan(1));
    });

    test('a tap on the straight edge, away from the curve, is a free '
        'point; on a triangle too', () {
      final parabola = cutCone(-5, 10, 25, 50);
      final chord = parabola.cut!.edges.whereType<CutChord>().single;
      final middle = chord.start.lerp(chord.end, 0.5);
      expect(tap(parabola, middle).point, isA<FreePoint>());
      c = Construction();
      final triangle = cutCone(0, 0, 0, 50);
      expect(triangle.cut!.kind, RoundCutKind.triangle);
      final side = triangle.cut!.edges.first;
      expect(
        tap(triangle, side.start.lerp(side.end, 0.5)).point,
        isA<FreePoint>(),
      );
    });
  });

  group('sliding', () {
    test('follows the pointer, stops at the ends, and turns back at '
        'once', () {
      final section = cutCone(-5, 10, 25, 50);
      final arc = section.cut!.arcs.single;
      final g = glued(section, arc.from + arc.sweep / 2);
      final session = DragSession.start(c, g, g.position!)!;
      final outside = arc.start + (arc.start - arc.end);
      session.update(outside);
      expect(g.position!.distanceTo(arc.start), lessThan(1e-6));
      session.update(arc.end + (arc.end - arc.start));
      expect(g.position!.distanceTo(arc.end), lessThan(1e-6));
      final there = section.ownParameter.pointAt(
        Complex(arc.from + arc.sweep / 3),
      );
      session.update(Vec2(there.x.re, there.y.re));
      expect(
        g.position!.distanceTo(Vec2(there.x.re, there.y.re)),
        lessThan(1e-3),
      );
      final stack = CommandStack(c);
      final to = g.position!;
      final command = session.end()!;
      stack.execute(command);
      expect(g.position, to);
      stack.undo();
      expect(g.parameter, arc.from + arc.sweep / 2);
      stack.redo();
      expect(g.position, to);
    });

    test('stays on its own arc of two, however near the other the pointer '
        'comes', () {
      final section = cutCylinder(0, 20, 100, 220);
      final [first, second] = section.cut!.arcs;
      final g = glued(section, first.from + first.sweep / 2);
      final session = DragSession.start(c, g, g.position!)!;
      for (var i = 0; i <= 20; i++) {
        session.update(
          g.position!.lerp(second.start.lerp(second.end, 0.5), i / 20),
        );
        final angle = section.ownParameter.clamp(g.parameter);
        expect(section.ownParameter.stretchAt(angle), (
          first.from,
          first.sweep,
        ));
      }
    });
  });

  group('dragging the figure', () {
    test('a point of the plane: the glued point keeps its line of the side, '
        'and commit, undo and redo are exact', () {
      final section = cutCone(0, 10, 100, 30);
      final g = glued(section, 2.2);
      final start = g.position;
      final p3 = c.byId('p3')! as FreePoint;
      final stack = CommandStack(c);
      final session = DragSession.start(c, p3, p3.position ?? p3.chartPosition);
      for (var i = 1; i <= 30; i++) {
        session!.update(Vec2(100.0 - i, 2.0 * i));
        expectOver(section, g, 2.2);
        expect(g.parameter, 2.2);
      }
      final end = g.position;
      stack.execute(session!.end()!);
      expect(g.position, end);
      stack.undo();
      expect(g.position, start);
      stack.redo();
      expect(g.position, end);
    });

    test('one arc to two and back: on the arc it began on', () {
      final section = cutCylinder(0, 20, 100, 30);
      final g = glued(section, 0.3);
      expect(section.cut!.arcs, hasLength(1));
      final before = g.position;
      c.setPointHeight('p3', 220);
      expect(section.cut!.arcs, hasLength(2));
      // Its own line of the side is past the far end now: it waits at the
      // nearest corner, on its number's side of the axis.
      expect(g.spacePosition!.z, closeTo(40, 1e-9));
      expect(g.spacePosition!.y, greaterThan(0));
      c.setPointHeight('p3', 30);
      expect(g.position, before);
    });

    test('through the apex, and off the solid, and back', () {
      final section = cutCone(5, 0, 5, 50);
      expect(section.cut!.kind, RoundCutKind.hyperbola);
      final g = glued(section, 0.4);
      final before = g.position;
      for (final x in const [0.0, 31.0]) {
        for (final id in const ['p1', 'p3']) {
          c.moveFreePoint(id, Vec2(x, 0));
        }
        c.moveFreePoint('p2', Vec2(x, 10));
        expect(g.isDefined, isFalse, reason: 'at $x');
        expect(g.parameter, 0.4);
      }
      for (final id in const ['p1', 'p3']) {
        c.moveFreePoint(id, const Vec2(5, 0));
      }
      c.moveFreePoint('p2', const Vec2(5, 10));
      expect(g.position, before);
    });

    test('a crossing on the section is followed while the point it hangs '
        'from slides', () {
      final section = cutCone(0, 10, 100, 30);
      final g = glued(section, 2.0);
      final h = glued(section, -1.0, 'h');
      final chord = added(LineThroughTwoPoints(id: 'l', point1: g, point2: h));
      final meets = [
        for (final branch in const [0, 1])
          added(
            IntersectionPoint(
              id: 'x$branch',
              curve1: chord,
              curve2: section,
              branchIndex: branch,
            ),
          ),
      ];
      // One of the two is the fixed end, whichever it is, and stays it.
      final fixed = meets.reduce(
        (a, b) =>
            a.position!.distanceTo(h.position!) <
                b.position!.distanceTo(h.position!)
            ? a
            : b,
      );
      expect(fixed.position!.distanceTo(h.position!), lessThan(1e-6));
      final session = DragSession.start(c, g, g.position!)!;
      for (var i = 0; i < 40; i++) {
        final p = section.ownParameter.pointAt(Complex(2.0 + i * 0.05));
        session.update(Vec2(p.x.re, p.y.re));
        expect(
          fixed.position!.distanceTo(h.position!),
          lessThan(1e-5),
          reason: 'frame $i',
        );
      }
      final command = session.end()!;
      CommandStack(c).execute(command);
      expect(fixed.position!.distanceTo(h.position!), lessThan(1e-5));
    });
  });

  group('a locus driven along a section', () {
    Locus drivenFrom(RoundSection section, double angle) {
      final driver = glued(section, angle);
      final centre = added(
        FreePoint(id: 'q', position: section.cut!.centre, plane: section.plane),
      );
      final middle = added(Midpoint(id: 'm', point1: driver, point2: centre));
      return added(
        Locus(
          id: 'loc',
          driver: driver,
          traced: middle,
          center: angle,
          halfSpan: 100,
        ),
      );
    }

    test('goes all the way round a whole ellipse', () {
      final section = cutCone(0, 10, 100, 30);
      expect(section.isClosedCurve, isTrue);
      final samples = drivenFrom(section, 1).samples!;
      expect(samples, isNot(contains(null)));
      final centre = section.cut!.centre;
      final turns = {
        for (final p in samples) ((p! - centre).angle * 4 / math.pi).floor(),
      };
      expect(turns, hasLength(8));
    });

    test('goes along the arc its driver is on, from end to end, and no '
        'farther', () {
      final section = cutCylinder(0, 20, 100, 220);
      expect(section.isClosedCurve, isFalse);
      final [first, second] = section.cut!.arcs;
      final locus = drivenFrom(section, first.from + 0.01);
      final centre = section.cut!.centre;
      final defined = locus.samples!.whereType<Vec2>().toList();
      Vec2 half(Vec2 p) => p.lerp(centre, 0.5);
      for (final end in [first.start, first.end]) {
        expect(
          defined.map(half(end).distanceTo).reduce(math.min),
          lessThan(1e-6),
        );
      }
      final far = half(second.start.lerp(second.end, 0.5));
      expect(defined.map(far.distanceTo).reduce(math.min), greaterThan(5));
    });

    test('is nothing while there is no curved edge', () {
      final section = cutCone(0, 0, 0, 50);
      final driver = glued(section, 1);
      final apexMiddle = added(
        Midpoint(id: 'm', point1: driver, point2: driver),
      );
      final locus = added(
        Locus(
          id: 'loc',
          driver: driver,
          traced: apexMiddle,
          center: 1,
          halfSpan: 100,
        ),
      );
      expect(locus.samples?.whereType<Vec2>() ?? const [], isEmpty);
    });
  });
}
