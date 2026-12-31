// Intent 019, stage A: the other ways to a sphere, its centre, the plane
// that touches it and the circle two of them meet in.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/move_free_point_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/diameter_sphere.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/four_point_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_sphere_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_center.dart';
import 'package:regula/domain/construction/objects/sphere_meet_circle.dart';
import 'package:regula/domain/construction/objects/sphere_meet_plane.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/objects/surface_area_measurement.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/construction/space_content.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';

void main() {
  late Construction c;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  /// Radius √3 · 10 about (10, 10, 10).
  FourPointSphere fourPoints() => added(
    FourPointSphere(
      id: 's',
      point1: point('a', 0, 0),
      point2: point('b', 20, 0),
      point3: point('c', 0, 20),
      point4: point('d', 0, 0, 20),
    ),
  );

  setUp(() => c = Construction());

  group('FourPointSphere', () {
    test('passes through its four points', () {
      final s = fourPoints();
      expect(
        s.spaceCentre!.distanceTo(const Vec3(10, 10, 10)),
        lessThan(1e-13),
      );
      expect(s.sphere3!.radius, closeTo(10 * math.sqrt(3), 1e-13));
      expect(s.sheet, Sheet.none);
      expect(hasSpaceContent(c.objects), isTrue);
    });

    test('a point dragged through the plane of the others loses it there, '
        'and only there', () {
      final s = fourPoints();
      for (var h = 20.0; h >= -20; h -= 1) {
        c.setFreePointHeight('d', h);
        // d is over a, on the circle of the three: at height 0 the four
        // are in one plane, and a and d are one point.
        expect(s.isDefined, h != 0, reason: 'h = $h');
        if (h != 0) {
          for (final p in s.points) {
            expect(
              p.spacePosition!.distanceTo(s.spaceCentre!),
              closeTo(s.sphere3!.radius, 1e-11),
            );
          }
        }
      }
      c.setFreePointHeight('d', 20);
      expect(s.sphere3!.radius, closeTo(10 * math.sqrt(3), 1e-13));
    });
  });

  test('DiameterSphere is about the midpoint, and gone on one point', () {
    final s = added(
      DiameterSphere(
        id: 's',
        point1: point('a', 0, 0, 10),
        point2: point('b', 30, 40, 10),
      ),
    );
    expect(s.shape, const SphereShape(Vec3(15, 20, 10), 25));
    c.moveFreePoint('b', Vec2.zero);
    expect(s.isDefined, isFalse);
    c.moveFreePoint('b', const Vec2(6, 8));
    expect(s.shape, const SphereShape(Vec3(3, 4, 10), 5));
  });

  test('FixedRadiusSphere keeps its radius wherever its centre goes, and '
      'takes no radius that is none', () {
    final s = added(
      FixedRadiusSphere(id: 's', centre: point('o', 1, 2), radius: 5),
    );
    expect(s.shape, const SphereShape(Vec3(1, 2, 0), 5));
    c.setFreePointHeight('o', 7);
    expect(s.shape, const SphereShape(Vec3(1, 2, 7), 5));
    for (final radius in [0.0, -1.0, double.nan, double.infinity]) {
      expect(
        () => FixedRadiusSphere(id: 'x', centre: s.centre, radius: radius),
        throwsArgumentError,
      );
    }
  });

  group('any sphere', () {
    late List<GeoSphere> all;

    /// Four spheres that are one: radius 25 about (15, 20, 10).
    setUp(() {
      final o = point('o', 15, 20, 10);
      final a = point('a', 0, 0, 10);
      final b = point('b', 30, 40, 10);
      all = [
        added(Sphere(id: 's0', centre: o, through: a)),
        added(DiameterSphere(id: 's1', point1: a, point2: b)),
        added(FixedRadiusSphere(id: 's2', centre: o, radius: 25)),
        added(
          FourPointSphere(
            id: 's3',
            point1: a,
            point2: b,
            point3: point('e', 40, 20, 10),
            point4: point('f', 15, 20, 35),
          ),
        ),
      ];
    });

    test('is measured, cut, met and centred like one from its centre', () {
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('p', -100, 20, 10),
          point2: point('q', 100, 20, 10),
        ),
      );
      for (final s in all) {
        final id = s.id;
        expect(s.sphere3!.radius, closeTo(25, 1e-13), reason: id);
        expect(
          added(VolumeMeasurement(id: 'v$id', solid: s)).value,
          closeTo(4 / 3 * math.pi * 15625, 1e-8),
        );
        expect(
          added(SurfaceAreaMeasurement(id: 'u$id', solid: s)).value,
          closeTo(4 * math.pi * 625, 1e-9),
        );
        final cut = added(SphereSectionCircle(id: 'c$id', sphere: s));
        expect(cut.circle!.radius, closeTo(math.sqrt(525), 1e-12));
        final meet = added(
          LineSphereIntersectionPoint(
            id: 'm$id',
            line: line,
            sphere: s,
            branch: 1,
          ),
        );
        expect(meet.spacePosition!.x.abs(), closeTo(40, 1e-12));
        final centre = added(SphereCenter(id: 'o$id', sphere: s));
        expect(
          centre.spacePosition!.distanceTo(const Vec3(15, 20, 10)),
          lessThan(1e-13),
        );
        expect(centre.sheet, Sheet.none);
        expect(centre.position, isNull);
      }
    });

    test('its centre is in a plane that holds what it is drawn about', () {
      final o = c.byId('o')! as GeoPoint;
      final a = c.byId('a')! as GeoPoint;
      final b = c.byId('b')! as GeoPoint;
      final f = c.byId('f')! as GeoPoint;
      ThreePointPlane through(String id, GeoPoint p, GeoPoint q, GeoPoint r) =>
          added(ThreePointPlane(id: id, point1: p, point2: q, point3: r));
      final centres = [
        for (final s in all) added(SphereCenter(id: 'o${s.id}', sphere: s)),
      ];
      final withCentre = through('w1', o, a, f);
      final withEnds = through('w2', a, b, f);
      expect(
        [for (final p in centres) liesIn(p, withCentre)],
        [true, false, true, false],
      );
      expect(
        [for (final p in centres) liesIn(p, withEnds)],
        [false, true, false, false],
      );
    });
  });

  group('onSphere', () {
    test('knows the points a sphere is drawn through, and no others', () {
      final s = fourPoints();
      for (final p in s.points) {
        expect(onSphere(p, s), isTrue);
      }
      // (20, 20, 0) is on it, and nothing says it must stay.
      final there = point('t', 20, 20);
      expect(
        there.spacePosition!.distanceTo(s.spaceCentre!),
        closeTo(s.sphere3!.radius, 1e-12),
      );
      expect(onSphere(there, s), isFalse);
      final about = added(
        Sphere(id: 's2', centre: s.point1, through: s.point2),
      );
      expect(onSphere(s.point2, about), isTrue);
      expect(onSphere(s.point1, about), isFalse);
      final across = added(
        DiameterSphere(id: 's3', point1: s.point1, point2: s.point2),
      );
      expect(onSphere(s.point1, across), isTrue);
      expect(onSphere(s.point2, across), isTrue);
      expect(onSphere(s.point3, across), isFalse);
    });

    test('knows what is on a line, a cut or a meet of the sphere, and an '
        'adapter of it', () {
      final s = fourPoints();
      final other = added(
        FixedRadiusSphere(id: 't', centre: s.point2, radius: 15),
      );
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('p', -100, 5, 3),
          point2: point('q', 100, 6, 4),
        ),
      );
      final onLine = added(
        LineSphereIntersectionPoint(id: 'm', line: line, sphere: s, branch: 0),
      );
      final cut = added(SphereSectionCircle(id: 'cut', sphere: s));
      final onCut = added(PointOnObject(id: 'g', curve: cut, parameter: 1));
      final flat = added(
        LineThroughTwoPoints(
          id: 'k',
          point1: point('u', -100, 7),
          point2: point('v', 100, 9),
        ),
      );
      final crossing = added(
        IntersectionPoint(id: 'x', curve1: flat, curve2: cut, branchIndex: 0),
      );
      final shared = added(
        SphereMeetPlane(id: 'w', sphere1: s, sphere2: other),
      );
      final circle = added(SphereMeetCircle(id: 'k2', plane: shared));
      final onBoth = added(PointOnObject(id: 'h', curve: circle, parameter: 2));
      final plane = added(
        ThreePointPlane(
          id: 'pl',
          point1: s.point2,
          point2: s.point3,
          point3: s.point4,
        ),
      );
      final adapter = added(
        ChartPoint(id: 'ad', source: s.point2, plane: plane),
      );
      for (final p in [onLine, onCut, crossing, onBoth, adapter]) {
        expect(onSphere(p, s), isTrue, reason: p.id);
        expect(
          p.spacePosition!.distanceTo(s.spaceCentre!),
          closeTo(s.sphere3!.radius, 1e-9),
          reason: p.id,
        );
      }
      expect(onSphere(onBoth, other), isTrue);
      for (final p in [onLine, onCut, crossing, adapter]) {
        expect(onSphere(p, other), isFalse, reason: p.id);
      }
      // A point of the line that is not its meet with the sphere.
      expect(
        onSphere(
          added(PointOnObject.onSpaceLine(id: 'n', curve: line, parameter: 3)),
          s,
        ),
        isFalse,
      );
    });
  });

  test('isCircleOf: a plane\'s cut of the sphere and its meet with another, '
      'and no other circle', () {
    final s = fourPoints();
    final other = added(
      FixedRadiusSphere(id: 'other', centre: point('m', 30, 10, 10), radius: 9),
    );
    final cut = added(SphereSectionCircle(id: 'cut', sphere: s));
    final meet = added(
      SphereMeetCircle(
        id: 'meet',
        plane: added(SphereMeetPlane(id: 'w', sphere1: s, sphere2: other)),
      ),
    );
    expect(isCircleOf(cut, s), isTrue);
    expect(isCircleOf(cut, other), isFalse);
    expect(isCircleOf(meet, s), isTrue);
    expect(isCircleOf(meet, other), isTrue);
    expect(isCircleOf(s, s), isFalse);
  });

  group('SphereTangentPlane', () {
    test('touches at its point through a drag: the radius is its distance '
        'from the centre, and the point is in it', () {
      final s = fourPoints();
      final plane = added(
        SphereTangentPlane(id: 'p', sphere: s, point: s.point2),
      );
      final random = math.Random(3);
      for (var i = 0; i < 200; i++) {
        c.moveFreePoint(
          'b',
          Vec2(10 + random.nextDouble() * 30, random.nextDouble() * 20 - 10),
        );
        c.setFreePointHeight('d', 5 + random.nextDouble() * 40);
        final r = s.sphere3!.radius;
        final frame = plane.frame!;
        expect(frame.heightOf(s.spaceCentre!), closeTo(-r, 1e-11 * (1 + r)));
        expect(frame.origin, s.point2.spacePosition);
      }
      expect(liesIn(s.point2, plane), isTrue);
      expect(liesIn(s.point1, plane), isFalse);
      c.setFreePointHeight('d', 0);
      expect(plane.isDefined, isFalse);
      c.setFreePointHeight('d', 20);
      expect(plane.isDefined, isTrue);
    });

    test('at a point that only happens to be on the sphere there is none', () {
      final s = fourPoints();
      final there = point('t', 20, 20);
      expect(
        added(SphereTangentPlane(id: 'p', sphere: s, point: there)).isDefined,
        isFalse,
      );
    });
  });

  group('two spheres', () {
    late FixedRadiusSphere one;
    late FixedRadiusSphere two;
    late SphereMeetPlane plane;
    late SphereMeetCircle circle;

    setUp(() {
      one = added(
        FixedRadiusSphere(id: 's1', centre: point('o1', 0, 0, 30), radius: 50),
      );
      two = added(
        FixedRadiusSphere(id: 's2', centre: point('o2', 50, 0, 30), radius: 50),
      );
      plane = added(SphereMeetPlane(id: 'p', sphere1: one, sphere2: two));
      circle = added(SphereMeetCircle(id: 'k', plane: plane));
    });

    test('of radius r with centres r apart meet in a circle of r√3⁄2, '
        'halfway', () {
      expect(circle.circle!.radius, closeTo(25 * math.sqrt(3), 1e-12));
      expect(plane.frame!.origin, const Vec3(25, 0, 30));
      expect(circle.sheet, Sheet.of(plane));
    });

    test('the circle is lost and found, with the point glued to it and a '
        'line\'s two meets with it', () {
      final glued = added(
        PointOnObject(id: 'g', curve: circle, parameter: 0.7),
      );
      final p = added(
        FreePoint(id: 'u', position: const Vec2(-90, 5), plane: plane),
      );
      final q = added(
        FreePoint(id: 'v', position: const Vec2(90, 12), plane: plane),
      );
      final line = added(LineThroughTwoPoints(id: 'l', point1: p, point2: q));
      final meets = [
        for (final branch in [0, 1])
          added(
            IntersectionPoint(
              id: 'x$branch',
              curve1: line,
              curve2: circle,
              branchIndex: branch,
            ),
          ),
      ];
      final before = [
        for (final object in [glued, ...meets]) object.spacePosition!,
      ];
      // Apart, where the plane stays and keeps what is drawn in it.
      c.moveFreePoint('o2', const Vec2(140, 0));
      expect(circle.isDefined, isFalse);
      expect(circle.conic, isNotNull);
      expect(plane.isDefined, isTrue);
      expect(p.spacePosition, isNotNull);
      expect(glued.isDefined, isFalse);
      expect(meets.any((m) => m.isDefined), isFalse);
      // One inside the other, where they do not meet either.
      c.moveFreePoint('o2', const Vec2(0, 1e-3));
      expect(circle.isDefined, isTrue);
      c.moveFreePoint('o2', const Vec2(50, 0));
      final after = [
        for (final object in [glued, ...meets]) object.spacePosition!,
      ];
      for (var i = 0; i < before.length; i++) {
        expect(after[i].distanceTo(before[i]), lessThan(1e-11));
      }
    });

    test('through a command, its undo and its redo, to the bit', () {
      final glued = added(
        PointOnObject(id: 'g', curve: circle, parameter: 0.7),
      );
      final before = glued.spacePosition!;
      final command = MoveFreePointCommand(
        pointId: 'o2',
        from: const Vec2(50, 0),
        to: const Vec2(140, 30),
      );
      command.apply(c);
      expect(circle.isDefined, isFalse);
      command.undo(c);
      expect(glued.spacePosition, before);
      command.apply(c);
      command.undo(c);
      expect(glued.spacePosition, before);
    });

    test('about one centre they share nothing', () {
      c.moveFreePoint('o2', Vec2.zero);
      expect(plane.isDefined, isFalse);
      expect(circle.conic, isNull);
      c.moveFreePoint('o2', const Vec2(50, 0));
      expect(circle.isDefined, isTrue);
    });

    test('one passing over the other turns a glued point no faster than a '
        'plane perpendicular to a line turns', () {
      // The axes of the plane come from its normal alone. The second
      // centre passes 1 from the vertical over the first.
      final glued = added(PointOnObject(id: 'g', curve: circle, parameter: 0));
      c.setFreePointHeight('o2', 80);
      var worst = 0.0;
      Vec3? last;
      for (var x = -10.0; x <= 10; x += 0.1) {
        c.moveFreePoint('o2', Vec2(x, 1));
        final at = glued.spacePosition!;
        if (last != null) {
          worst = math.max(worst, at.distanceTo(last));
        }
        last = at;
      }
      // A tenth of a unit of the hand moves it about four units, where
      // the vertical is one unit away. Recorded in the plan.
      expect(worst, lessThan(6));
      expect(worst, greaterThan(1));
    });
  });
}
