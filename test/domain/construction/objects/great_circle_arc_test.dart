// Intent 031: the arc of a great circle between two points of a sphere,
// the scaffolding plane it is drawn in, and what takes it as a curve.

import 'dart:math' as math;

import 'package:glados/glados.dart';
import 'package:regula/domain/commands/set_arc_way_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';

/// A sphere of [radius] about [centre], and an arc on it between the
/// points towards [a] and [b] from the centre.
class _Figure {
  _Figure(
    Vec3 a,
    Vec3 b, {
    this.radius = 50,
    this.centre = const Vec3(0, 0, 40),
    bool long = false,
  }) {
    o = _add(
      FreePoint(id: 'o', position: Vec2(centre.x, centre.y), height: centre.z),
    );
    r = _add(
      FreePoint(
        id: 'r',
        position: Vec2(centre.x + radius, centre.y),
        height: centre.z,
      ),
    );
    ball = _add(Sphere(id: 's', centre: o, through: r));
    start = _add(
      PointOnSphere.near(id: 'a', sphere: ball, position: centre + a),
    );
    end = _add(PointOnSphere.near(id: 'b', sphere: ball, position: centre + b));
    plane = _add(
      GreatCirclePlane(
        id: 'pl',
        sphere: ball,
        start: start,
        end: end,
        long: long,
      ),
    );
    arc = _add(GreatCircleArc(id: 'arc', plane: plane));
  }

  final c = Construction();
  final double radius;
  final Vec3 centre;
  late final FreePoint o;
  late final FreePoint r;
  late final Sphere ball;
  late final PointOnSphere start;
  late final PointOnSphere end;
  late final GreatCirclePlane plane;
  late final GreatCircleArc arc;

  T _add<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// The point of the arc at the share [t] of its sweep, in space.
  Vec3 at(double t) => plane.frame!.lift(arc.circle!.pointAt(arc.sweep! * t));

  void moveEnd(Vec3 towards) => c.setPointOnSphere(
    'b',
    PointOnSphere.parameterNear(ball, centre + towards)!,
  );
}

void main() {
  group('GreatCircleArc', () {
    test('runs from one end to the other on the sphere, the shorter way', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      expect(f.arc.isDefined, isTrue);
      expect(f.arc.sweep, closeTo(math.pi / 2, 1e-12));
      expect(f.at(0).distanceTo(f.start.spacePosition!), lessThan(1e-10));
      expect(f.at(1).distanceTo(f.end.spacePosition!), lessThan(1e-10));
      // The middle is along the sum of the two directions.
      final middle = const Vec3(1, 1, 0) / math.sqrt2 * 50 + f.centre;
      expect(f.at(0.5).distanceTo(middle), lessThan(1e-10));
      expect(f.arc.sheet, Sheet.of(f.plane));
      expect(f.arc.parents, [f.plane]);
      expect(f.plane.parents, [f.ball, f.start, f.end]);
      expect(f.plane.isInternal, isTrue);
      expect(f.arc.isInternal, isFalse);
      expect(f.arc.isClosedCurve, isFalse);
    });

    for (final (radius, centre) in [
      (1e-3, const Vec3(0, 0, 0.04)),
      (1e6, const Vec3(0, 0, 40)),
      (50.0, const Vec3(1e6, -1e6, 1e6)),
    ]) {
      test('its ends are its two points: radius $radius about $centre', () {
        final f = _Figure(
          const Vec3(1, 2, -2),
          const Vec3(-3, 1, 1),
          radius: radius,
          centre: centre,
        );
        final slack = 1e-9 * (radius + centre.norm);
        expect(f.at(0).distanceTo(f.start.spacePosition!), lessThan(slack));
        expect(f.at(1).distanceTo(f.end.spacePosition!), lessThan(slack));
        for (final t in [0.1, 0.5, 0.9]) {
          expect((f.at(t).distanceTo(centre) - radius).abs(), lessThan(slack));
        }
      });
    }

    test('the longer way is the rest of the same circle', () {
      final short = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      final long = _Figure(
        const Vec3(1, 0, 0),
        const Vec3(0, 1, 0),
        long: true,
      );
      expect(long.arc.sweep, closeTo(3 * math.pi / 2, 1e-12));
      expect(short.arc.sweep! + long.arc.sweep!, closeTo(2 * math.pi, 1e-12));
      expect(long.plane.isLongNow, isTrue);
      expect(long.at(0).distanceTo(long.start.spacePosition!), lessThan(1e-10));
      expect(long.at(1).distanceTo(long.end.spacePosition!), lessThan(1e-10));
      // Its middle is opposite the shorter arc's.
      final between =
          (long.at(0.5) - long.centre) + (short.at(0.5) - short.centre);
      expect(between.norm, lessThan(1e-10));
    });

    test('nearly opposite ends have a real arc, half a circle long', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(-1, 1e-9, 0));
      expect(f.arc.isDefined, isTrue);
      expect(f.arc.sweep, closeTo(math.pi, 1e-8));
      expect(f.at(0).distanceTo(f.start.spacePosition!), lessThan(1e-9));
      expect(f.at(1).distanceTo(f.end.spacePosition!), lessThan(1e-9));
    });

    test('exactly opposite ends have none, and it comes back', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(-1, 0, 0));
      expect(f.plane.isDefined, isFalse);
      expect(f.arc.isDefined, isFalse);
      expect(f.arc.conic, isNull);
      expect(f.arc.angularExtent, isNull);
      f.moveEnd(const Vec3(-1, 0.1, 0));
      expect(f.arc.isDefined, isTrue);
      expect(f.arc.sweep, lessThan(math.pi));
    });

    test('two ends in one place have none, and it comes back', () {
      final f = _Figure(const Vec3(0, 0, 1), const Vec3(0, 0, 1));
      expect(f.arc.isDefined, isFalse);
      f.moveEnd(const Vec3(0, 0.1, 1));
      expect(f.arc.isDefined, isTrue);
      expect(f.arc.sweep, closeTo(math.atan(0.1), 1e-12));
    });

    test('a sphere that stops existing takes the arc and gives it back', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      final sweep = f.arc.sweep;
      // The through point on the centre: no radius.
      f.c.moveFreePoint('r', Vec2(f.centre.x, f.centre.y));
      expect(f.ball.isDefined, isFalse);
      expect(f.arc.isDefined, isFalse);
      f.c.moveFreePoint('r', Vec2(f.centre.x + 20, f.centre.y));
      expect(f.arc.isDefined, isTrue);
      expect(f.arc.sweep, sweep);
      expect(f.arc.circle!.radius, closeTo(20, 1e-12));
    });

    test('follows its sphere', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      f.c.moveFreePoint('o', const Vec2(7, -3));
      f.c.moveFreePoint('r', const Vec2(7 + 80, -3));
      expect(f.arc.circle!.radius, closeTo(80, 1e-12));
      expect(f.at(0).distanceTo(f.start.spacePosition!), lessThan(1e-10));
      expect(f.at(1).distanceTo(f.end.spacePosition!), lessThan(1e-10));
    });

    Glados2(any.direction, any.direction).test(
      'at rest the middle is along the sum of the two directions, and every '
      'point is at the radius',
      (a, b) {
        if (a.cross(b).norm < 1e-6) {
          return;
        }
        final f = _Figure(a, b);
        final sum = a + b;
        final middle = f.at(0.5) - f.centre;
        expect((middle / 50 - sum / sum.norm).norm, lessThan(1e-9));
        expect(f.arc.sweep, inExclusiveRange(0, math.pi));
        for (final t in [0.0, 0.25, 0.75, 1.0]) {
          expect((f.at(t).distanceTo(f.centre) - 50).abs(), lessThan(1e-9));
        }
      },
    );
  });

  group('a great-circle arc as a curve', () {
    test('a point glued to it stays between its ends and on the sphere', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      final inside = PointOnObject(id: 'g', curve: f.arc, parameter: 0.5);
      final past = PointOnObject(id: 'h', curve: f.arc, parameter: 2.5);
      f.c
        ..add(inside)
        ..add(past);
      expect(inside.sheet, Sheet.of(f.plane));
      expect(
        inside.spacePosition!.distanceTo(f.at(0.5 / (math.pi / 2))),
        lessThan(1e-10),
      );
      // Past the end it is drawn on the end.
      expect(
        past.spacePosition!.distanceTo(f.end.spacePosition!),
        lessThan(1e-10),
      );
      expect(onSphere(inside, f.ball), isTrue);
      expect(isCircleOf(f.arc, f.ball), isTrue);
      // It follows the arc as an end moves.
      f.moveEnd(const Vec3(0, 1, 1));
      expect(
        (inside.spacePosition!.distanceTo(f.centre) - 50).abs(),
        lessThan(1e-10),
      );
    });

    test('its ends lie in its plane by construction', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      expect(liesIn(f.start, f.plane), isTrue);
      expect(liesIn(f.end, f.plane), isTrue);
      expect(liesIn(f.r, f.plane), isFalse);
    });

    test('its length is the angle at the centre times the radius', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      final length = LengthMeasurement(id: 'len', subject: f.arc);
      f.c.add(length);
      expect(length.value, closeTo(50 * math.pi / 2, 1e-10));
      f.c.setArcWay('arc', long: true);
      expect(length.value, closeTo(50 * 3 * math.pi / 2, 1e-10));
    });
  });

  group('the longer way', () {
    test('is one command, undone and redone', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      final command = SetArcWayCommand(arcId: 'arc', from: false, to: true);
      command.apply(f.c);
      expect(f.plane.long, isTrue);
      expect(f.arc.sweep, closeTo(3 * math.pi / 2, 1e-12));
      command.undo(f.c);
      expect(f.plane.long, isFalse);
      expect(f.arc.sweep, closeTo(math.pi / 2, 1e-12));
      command.apply(f.c);
      expect(f.arc.sweep, closeTo(3 * math.pi / 2, 1e-12));
    });

    test('setArcWay on another kind throws', () {
      final f = _Figure(const Vec3(1, 0, 0), const Vec3(0, 1, 0));
      expect(() => f.c.setArcWay('s', long: true), throwsArgumentError);
      expect(() => f.c.setArcWay('pl', long: true), throwsArgumentError);
      expect(() => f.c.setArcWay('nothing', long: true), throwsArgumentError);
    });
  });
}

extension on Any {
  /// A unit vector, away from the degenerate ones a generator likes.
  Generator<Vec3> get direction => combine3(
    doubleInRange(-1, 1),
    doubleInRange(-1, 1),
    doubleInRange(-1, 1),
    (double x, double y, double z) {
      final v = Vec3(x, y, z);
      return v.norm < 1e-3 ? const Vec3(0, 0, 1) : v / v.norm;
    },
  );
}
