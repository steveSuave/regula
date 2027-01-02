// Intent 031: a great-circle arc holds its side while a gesture holds the
// construction's arcs, and is the shorter one again when the gesture ends.
// Run at session level, where the roll-back and the command are.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/set_point_on_object_parameter_command.dart';
import 'package:regula/domain/commands/set_point_on_sphere_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/lift_session.dart';
import 'package:regula/domain/tools/side_slide_session.dart';
import 'package:regula/domain/tools/space_slide_session.dart';
import 'package:regula/domain/tools/sphere_slide_session.dart';

const _centre = Vec3(0, 0, 40);
const _radius = 50.0;

/// The direction at [degrees] round the sphere's level circle.
Vec3 _level(double degrees) {
  final t = degrees * math.pi / 180;
  return Vec3(math.cos(t), math.sin(t), 0);
}

void main() {
  late Construction c;
  late FreePoint o;
  late FreePoint r;
  late Sphere ball;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A sphere of radius 50 about (0, 0, 40); its through point is at 0
  /// degrees of its level circle.
  setUp(() {
    c = Construction();
    o = added(FreePoint(id: 'o', position: Vec2.zero, height: 40));
    r = added(FreePoint(id: 'r', position: const Vec2(50, 0), height: 40));
    ball = added(Sphere(id: 's', centre: o, through: r));
  });

  PointOnSphere glued(String id, double degrees) => added(
    PointOnSphere.near(
      id: id,
      sphere: ball,
      position: _centre + _level(degrees),
    ),
  );

  (GreatCirclePlane, GreatCircleArc) arcBetween(GeoPoint a, GeoPoint b) {
    final plane = added(
      GreatCirclePlane(id: 'pl', sphere: ball, start: a, end: b),
    );
    return (plane, added(GreatCircleArc(id: 'arc', plane: plane)));
  }

  Vec3 middleOf(GreatCirclePlane plane, GreatCircleArc arc) =>
      plane.frame!.lift(arc.circle!.pointAt(arc.sweep! / 2));

  group('an end glued to the sphere, carried through the opposite place', () {
    late PointOnSphere a;
    late PointOnSphere b;
    late GreatCirclePlane plane;
    late GreatCircleArc arc;

    setUp(() {
      a = glued('a', 0);
      b = glued('b', 90);
      (plane, arc) = arcBetween(a, b);
    });

    test('the arc keeps its side, and passes half a circle', () {
      final onArc = added(PointOnObject(id: 'g', curve: arc, parameter: 0.5));
      final session = SphereSlideSession.start(c, b)!;
      expect(c.holdsArcs, isTrue);
      var middle = middleOf(plane, arc);
      var riding = onArc.spacePosition!;
      var end = b.spacePosition!;
      for (var degrees = 95.0; degrees <= 270; degrees += 5) {
        session.update(_centre + _level(degrees) * _radius);
        expect(arc.isDefined, isTrue, reason: 'at $degrees');
        expect(arc.sweep, closeTo(degrees * math.pi / 180, 1e-9));
        final moved = b.spacePosition!.distanceTo(end);
        // The middle turns half as far as the end, and the glued point
        // does not move at all.
        expect(
          middleOf(plane, arc).distanceTo(middle),
          lessThan(moved),
          reason: 'at $degrees',
        );
        expect(onArc.spacePosition!.distanceTo(riding), lessThan(1e-9));
        middle = middleOf(plane, arc);
        riding = onArc.spacePosition!;
        end = b.spacePosition!;
      }
      expect(plane.isLongNow, isTrue);
      expect(plane.long, isFalse);
    });

    test('with no hold the same path throws the arc across', () {
      for (var degrees = 95.0; degrees <= 270; degrees += 5) {
        c.setPointOnSphere(
          'b',
          PointOnSphere.parameterNear(ball, _centre + _level(degrees))!,
        );
        expect(arc.sweep, lessThanOrEqualTo(math.pi + 1e-9));
      }
      expect(arc.sweep, closeTo(math.pi / 2, 1e-9));
    });

    test('at the end it is the shorter arc, the command is the move alone, '
        'and undo and redo put it back', () {
      final before = b.parameter;
      final session = SphereSlideSession.start(c, b)!;
      for (var degrees = 95.0; degrees <= 270; degrees += 5) {
        session.update(_centre + _level(degrees) * _radius);
      }
      final command = session.end()!;
      expect(c.holdsArcs, isFalse);
      expect(command, isA<SetPointOnSphereCommand>());
      // Rolled back: the document is as it was.
      expect(b.parameter, before);
      expect(arc.sweep, closeTo(math.pi / 2, 1e-12));
      command.apply(c);
      final after = b.parameter;
      expect(arc.sweep, closeTo(math.pi / 2, 1e-9));
      expect(plane.isLongNow, isFalse);
      // The shorter arc is now on the other side of the first end.
      expect(
        middleOf(plane, arc).distanceTo(_centre + _level(-45) * _radius),
        lessThan(1e-9),
      );
      command.undo(c);
      expect(b.parameter, before);
      expect(
        middleOf(plane, arc).distanceTo(_centre + _level(45) * _radius),
        lessThan(1e-9),
      );
      command.apply(c);
      expect(b.parameter, after);
    });

    test('a cancel leaves everything as it was', () {
      final before = b.parameter;
      final middle = middleOf(plane, arc);
      final session = SphereSlideSession.start(c, b)!;
      for (var degrees = 95.0; degrees <= 270; degrees += 5) {
        session.update(_centre + _level(degrees) * _radius);
      }
      session.cancel();
      expect(c.holdsArcs, isFalse);
      expect(b.parameter, before);
      expect(middleOf(plane, arc), middle);
      expect(plane.isLongNow, isFalse);
    });

    test('two ends passed through each other leave the arc short', () {
      final session = SphereSlideSession.start(c, b)!;
      for (var degrees = 85.0; degrees >= -90; degrees -= 5) {
        session.update(_centre + _level(degrees) * _radius);
        if (degrees != 0) {
          expect(arc.sweep, closeTo(degrees.abs() * math.pi / 180, 1e-9));
        }
        expect(plane.isLongNow, isFalse);
      }
      session.cancel();
    });

    test('an arc asked the longer way holds its side the same way', () {
      c.setArcWay('arc', long: true);
      expect(arc.sweep, closeTo(3 * math.pi / 2, 1e-12));
      final session = SphereSlideSession.start(c, b)!;
      // Back through the first end's opposite, the long arc shrinking.
      for (var degrees = 95.0; degrees <= 270; degrees += 5) {
        session.update(_centre + _level(degrees) * _radius);
        expect(arc.sweep, closeTo((360 - degrees) * math.pi / 180, 1e-9));
      }
      expect(plane.isLongNow, isFalse);
      final command = session.end()!..apply(c);
      // At rest it is the longer one again.
      expect(command, isA<SetPointOnSphereCommand>());
      expect(arc.sweep, closeTo(3 * math.pi / 2, 1e-9));
    });

    test('a hold given up where it began puts a held arc back', () {
      var notified = 0;
      c.addListener(() => notified++);
      final start = b.parameter;
      final hold = c.holdArcs();
      // Round the long way and back to the very place, which leaves the
      // arc the long way round with nothing to roll back.
      for (var degrees = 95.0; degrees < 450; degrees += 5) {
        c.setPointOnSphere(
          'b',
          PointOnSphere.parameterNear(ball, _centre + _level(degrees))!,
        );
      }
      c.setPointOnSphere('b', start);
      expect(plane.isLongNow, isTrue);
      final seen = notified;
      hold.release();
      expect(plane.isLongNow, isFalse);
      expect(arc.sweep, closeTo(math.pi / 2, 1e-9));
      expect(notified, seen + 1);
      // A second release is nothing.
      hold.release();
      expect(c.holdsArcs, isFalse);
      expect(hold.isReleased, isTrue);
    });
  });

  group('an end glued to a circle through the other end', () {
    late PointOnObject b;
    late GreatCirclePlane plane;
    late GreatCircleArc arc;

    /// The level circle of the sphere, as a plane's cut of it. Its
    /// sheet's origin is the centre and its first axis points at `r`, so
    /// a point of the circle at the angle `t` is `t` round from `r`.
    setUp(() {
      final q = added(
        FreePoint(id: 'q', position: const Vec2(0, 50), height: 40),
      );
      final level = added(
        ThreePointPlane(id: 'lv', point1: o, point2: r, point3: q),
      );
      final circle = added(
        SphereSectionCircle(id: 'cut', sphere: ball, plane: level),
      );
      b = added(PointOnObject(id: 'b', curve: circle, parameter: 2));
      (plane, arc) = arcBetween(r, b);
    });

    Vec2 pointer(double t) => Vec2(math.cos(t), math.sin(t)) * _radius;

    test('a traced slide through the opposite place keeps the side, and the '
        'end of the gesture gives the shorter arc', () {
      expect(arc.sweep, closeTo(2, 1e-9));
      final session = DragSession.start(c, b, pointer(2))!;
      expect(c.holdsArcs, isTrue);
      var middle = middleOf(plane, arc);
      var end = b.spacePosition!;
      for (var t = 2.05; t < 4.21; t += 0.05) {
        session.update(pointer(t));
        expect(arc.isDefined, isTrue, reason: 'at $t');
        expect(arc.sweep, closeTo(t, 1e-6), reason: 'at $t');
        final moved = b.spacePosition!.distanceTo(end);
        expect(
          middleOf(plane, arc).distanceTo(middle),
          lessThan(moved + 1e-9),
          reason: 'at $t',
        );
        middle = middleOf(plane, arc);
        end = b.spacePosition!;
      }
      expect(plane.isLongNow, isTrue);
      final command = session.end()!;
      expect(c.holdsArcs, isFalse);
      expect(command, isA<SetPointOnObjectParameterCommand>());
      expect(arc.sweep, closeTo(2, 1e-9));
      command.apply(c);
      expect(plane.isLongNow, isFalse);
      expect(arc.sweep, closeTo(2 * math.pi - 4.2, 1e-6));
      command.undo(c);
      expect(arc.sweep, closeTo(2, 1e-9));
    });

    test('a cancel leaves the parameter and the arc as they were', () {
      final session = DragSession.start(c, b, pointer(2))!;
      for (var t = 2.05; t < 4.21; t += 0.05) {
        session.update(pointer(t));
      }
      session.cancel();
      expect(c.holdsArcs, isFalse);
      expect(b.parameter, 2);
      expect(arc.sweep, closeTo(2, 1e-12));
    });
  });

  group('every session gives its hold up', () {
    test('a drag of a free point', () {
      final planar = added(FreePoint(id: 'f', position: const Vec2(5, 5)));
      for (final finish in _finishes) {
        final session = DragSession.start(c, planar, const Vec2(5, 5))!;
        expect(c.holdsArcs, isTrue);
        session.update(const Vec2(9, 9));
        finish(session.end, session.cancel);
        expect(c.holdsArcs, isFalse);
      }
    });

    test('a drag of a line, which carries its points', () {
      final f = added(FreePoint(id: 'f', position: const Vec2(5, 5)));
      final g = added(FreePoint(id: 'g', position: const Vec2(9, 5)));
      final line = added(Segment(id: 'fg', point1: f, point2: g));
      for (final finish in _finishes) {
        final session = DragSession.start(c, line, const Vec2(7, 5))!;
        expect(c.holdsArcs, isTrue);
        session.update(const Vec2(7, 9));
        finish(session.end, session.cancel);
        expect(c.holdsArcs, isFalse);
      }
    });

    test('a lift', () {
      for (final finish in _finishes) {
        final session = LiftSession(c, r);
        expect(c.holdsArcs, isTrue);
        session.update(55);
        finish(session.end, session.cancel);
        expect(c.holdsArcs, isFalse);
      }
    });

    test('a slide along a line of space', () {
      final edge = added(Segment(id: 'or', point1: o, point2: r));
      final on = added(PointOnObject(id: 'on', curve: edge, parameter: 10));
      for (final finish in _finishes) {
        final session = SpaceSlideSession.start(c, on)!;
        expect(c.holdsArcs, isTrue);
        session.update(20);
        finish(session.end, session.cancel);
        expect(c.holdsArcs, isFalse);
      }
    });

    test('a slide over a sphere', () {
      final on = glued('on', 30);
      for (final finish in _finishes) {
        final session = SphereSlideSession.start(c, on)!;
        expect(c.holdsArcs, isTrue);
        session.update(_centre + _level(60) * _radius);
        finish(session.end, session.cancel);
        expect(c.holdsArcs, isFalse);
      }
    });

    test('a slide over the side of a cone', () {
      final ko = added(FreePoint(id: 'ko', position: const Vec2(200, 0)));
      final kr = added(FreePoint(id: 'kr', position: const Vec2(230, 0)));
      final base = added(CircleCenterPoint(id: 'kc', center: ko, onCircle: kr));
      final apex = added(
        FreePoint(id: 'ka', position: const Vec2(200, 0), height: 80),
      );
      final cone = added(Cone(id: 'cone', base: base, apex: apex));
      final on = added(
        PointOnSide(id: 'on', solid: cone, parameter: SideParameter(0.3, 0.5)),
      );
      for (final finish in _finishes) {
        final session = SideSlideSession.start(c, on)!;
        expect(c.holdsArcs, isTrue);
        session.update(angle: 0.9);
        finish(session.end, session.cancel);
        expect(c.holdsArcs, isFalse);
      }
    });

    test('a session that ends and is then cancelled releases once', () {
      final on = glued('on', 30);
      final first = SphereSlideSession.start(c, on)!;
      final second = SphereSlideSession.start(c, on)!;
      first
        ..end()
        ..cancel();
      expect(c.holdsArcs, isTrue);
      second.cancel();
      expect(c.holdsArcs, isFalse);
    });
  });
}

/// The two ways a gesture is over.
final _finishes =
    <void Function(Object? Function() end, void Function() cancel)>[
      (end, cancel) => end(),
      (end, cancel) => cancel(),
    ];
