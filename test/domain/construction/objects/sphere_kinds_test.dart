// Intent 004, milestone 5: the sphere, a line's meets with it, and a
// plane's cut of it.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_sphere_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/tangent_line.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/construction/space_content.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';

void main() {
  late Construction c;

  FreePoint point(
    String id,
    double x,
    double y, [
    double height = 0,
    GeoPlane? plane,
  ]) {
    final p = FreePoint(
      id: id,
      position: Vec2(x, y),
      height: height,
      plane: plane,
    );
    c.add(p);
    return p;
  }

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A sphere of radius 50 about (0, 0, 40).
  Sphere ball() => added(
    Sphere(
      id: 's',
      centre: point('o', 0, 0, 40),
      through: point('r', 30, 0, 80),
    ),
  );

  setUp(() => c = Construction());

  group('Sphere', () {
    test('is its centre and the distance to the point on it', () {
      final s = ball();
      expect(s.isDefined, isTrue);
      expect(s.shape, const SphereShape(Vec3(0, 0, 40), 50));
      expect(s.spaceCentre, const Vec3(0, 0, 40));
      expect(s.volume, closeTo(4 / 3 * math.pi * 125000, 1e-6));
      expect(s.sheet, Sheet.none);
      expect(s.faceCount, 0);
      expect(hasSpaceContent(c.objects), isTrue);
    });

    test('two points of the base plane make one too', () {
      final s = added(
        Sphere(id: 's', centre: point('o', 1, 2), through: point('r', 4, 6)),
      );
      expect(s.shape, const SphereShape(Vec3(1, 2, 0), 5));
    });

    test('on coincident points there is none, and it comes back', () {
      final s = added(
        Sphere(id: 's', centre: point('o', 1, 2), through: point('r', 1, 2)),
      );
      expect(s.isDefined, isFalse);
      expect(s.volume, isNull);
      expect(s.shape, isNull);
      c.moveFreePoint('r', const Vec2(1, 2.5));
      expect(s.shape, const SphereShape(Vec3(1, 2, 0), 0.5));
    });

    test('its volume is read by the measurement that reads any solid', () {
      final s = ball();
      final volume = added(VolumeMeasurement(id: 'v', solid: s));
      expect(volume.value, closeTo(4 / 3 * math.pi * 125000, 1e-6));
      expect(volume.spaceAnchor, const Vec3(0, 0, 40));
      c.setFreePointHeight('r', 40);
      expect(volume.value, closeTo(4 / 3 * math.pi * 27000, 1e-6));
    });
  });

  group('LineSphereIntersectionPoint', () {
    test('the two meets of a line of space, first and second along it', () {
      final s = ball();
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', -100, 0, 40),
          point2: point('b', 100, 0, 40),
        ),
      );
      final first = added(
        LineSphereIntersectionPoint(id: 'm0', line: line, sphere: s, branch: 0),
      );
      final second = added(
        LineSphereIntersectionPoint(id: 'm1', line: line, sphere: s, branch: 1),
      );
      expect(first.spacePosition!.distanceTo(const Vec3(-50, 0, 40)), 0);
      expect(second.spacePosition!.distanceTo(const Vec3(50, 0, 40)), 0);
      expect(first.position, isNull);
      expect(first.sheet, Sheet.none);
      expect(first.isDefined, isTrue);
    });

    test('a line of the base sheet, read through its sheet', () {
      final s = ball();
      // The base plane cuts this sphere in a circle of radius 30.
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', -100, 0),
          point2: point('b', 100, 0),
        ),
      );
      expect(line.line, isNotNull);
      final meets = [
        for (final branch in [0, 1])
          added(
            LineSphereIntersectionPoint(
              id: 'm$branch',
              line: line,
              sphere: s,
              branch: branch,
            ),
          ),
      ];
      final xs = [for (final m in meets) m.spacePosition!.x]..sort();
      expect(xs[0], closeTo(-30, 1e-9));
      expect(xs[1], closeTo(30, 1e-9));
      for (final m in meets) {
        expect(m.spacePosition!.z, closeTo(0, 1e-12));
      }
    });

    test('a segment is met along its carrier', () {
      final s = ball();
      final segment = added(
        Segment(
          id: 'l',
          point1: point('a', -200, 0, 40),
          point2: point('b', -100, 0, 40),
        ),
      );
      final second = added(
        LineSphereIntersectionPoint(
          id: 'm',
          line: segment,
          sphere: s,
          branch: 1,
        ),
      );
      expect(second.spacePosition!.x.abs(), closeTo(50, 1e-9));
    });

    test('each keeps its name while the line is dragged across the sphere, '
        'through tangent, out, and back in', () {
      final s = ball();
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', -100, 0, 40),
          point2: point('b', 100, 0, 40),
        ),
      );
      final first = added(
        LineSphereIntersectionPoint(id: 'm0', line: line, sphere: s, branch: 0),
      );
      final second = added(
        LineSphereIntersectionPoint(id: 'm1', line: line, sphere: s, branch: 1),
      );
      void slideTo(double y) {
        c.moveFreePoint('a', Vec2(-100, y));
        c.moveFreePoint('b', Vec2(100, y));
      }

      for (var y = 0.0; y < 50; y += 2.5) {
        slideTo(y);
        final half = math.sqrt(2500 - y * y);
        expect(first.spacePosition!.x, closeTo(-half, 1e-9), reason: 'y = $y');
        expect(second.spacePosition!.x, closeTo(half, 1e-9), reason: 'y = $y');
      }
      // Tangent: one point, twice.
      slideTo(50);
      expect(first.spacePosition!.distanceTo(second.spacePosition!), 0);
      expect(first.spacePosition!.distanceTo(const Vec3(0, 50, 40)), 0);
      // Out: space is real, and a line that misses has no meet.
      slideTo(50.001);
      expect(first.isDefined, isFalse);
      expect(second.isDefined, isFalse);
      slideTo(80);
      expect(first.spacePosition, isNull);
      // And back, each where it was.
      slideTo(30);
      expect(first.spacePosition!.x, closeTo(-40, 1e-9));
      expect(second.spacePosition!.x, closeTo(40, 1e-9));
    });

    test('follows the sphere, and is gone with it', () {
      final s = ball();
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', -100, 0, 40),
          point2: point('b', 100, 0, 40),
        ),
      );
      final second = added(
        LineSphereIntersectionPoint(id: 'm1', line: line, sphere: s, branch: 1),
      );
      c.setFreePointHeight('r', 40);
      expect(second.spacePosition!.x, closeTo(30, 1e-9));
      c.moveFreePoint('r', Vec2.zero);
      expect(s.isDefined, isFalse);
      expect(second.isDefined, isFalse);
    });

    test('rejects a branch that is not 0 or 1', () {
      final s = ball();
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', -100, 0),
          point2: point('b', 100, 0),
        ),
      );
      expect(
        () => LineSphereIntersectionPoint(
          id: 'm',
          line: line,
          sphere: s,
          branch: 2,
        ),
        throwsArgumentError,
      );
    });

    test('lies in every plane its line lies in, by construction', () {
      final s = ball();
      final a = point('a', -100, 0, 40);
      final b = point('b', 100, 0, 40);
      final plane = added(
        ThreePointPlane(
          id: 'p',
          point1: a,
          point2: b,
          point3: point('d', 0, 100, 90),
        ),
      );
      final other = added(
        ThreePointPlane(
          id: 'q',
          point1: a,
          point2: point('e', 0, -100, 10),
          point3: point('f', 0, 100, 10),
        ),
      );
      final line = added(LineThroughTwoPoints(id: 'l', point1: a, point2: b));
      final meet = added(
        LineSphereIntersectionPoint(id: 'm', line: line, sphere: s, branch: 0),
      );
      expect(liesIn(meet, plane), isTrue);
      expect(liesIn(meet, other), isFalse);
    });
  });

  group('SphereSectionCircle', () {
    test('by the base plane: a circle of the base sheet about the foot', () {
      final s = ball();
      final cut = added(SphereSectionCircle(id: 'k', sphere: s));
      expect(cut.sheet, Sheet.base);
      expect(cut.circle!.center, Vec2.zero);
      expect(cut.circle!.radius, closeTo(30, 1e-12));
      expect(cut.isDefined, isTrue);
      expect(cut.conic!.toCircleEq()!.radius, closeTo(30, 1e-9));
    });

    test('by a plane of the construction: in that plane\'s coordinates', () {
      final s = ball();
      // The level plane at height 80, with its origin off the axis.
      final plane = added(
        ThreePointPlane(
          id: 'p',
          point1: point('a', 10, 20, 80),
          point2: point('b', 110, 20, 80),
          point3: point('d', 10, 120, 80),
        ),
      );
      final cut = added(SphereSectionCircle(id: 'k', sphere: s, plane: plane));
      expect(cut.sheet, Sheet.of(plane));
      expect(cut.circle!.radius, closeTo(30, 1e-9));
      final centre = plane.frame!.lift(cut.circle!.center);
      expect(centre.distanceTo(const Vec3(0, 0, 80)), lessThan(1e-9));
    });

    test('a tilted plane through the centre cuts a great circle', () {
      final s = ball();
      final plane = added(
        ThreePointPlane(
          id: 'p',
          point1: point('a', 0, 0, 40),
          point2: point('b', 100, 0, 140),
          point3: point('d', 0, 100, 40),
        ),
      );
      final cut = added(SphereSectionCircle(id: 'k', sphere: s, plane: plane));
      expect(cut.circle!.radius, closeTo(50, 1e-9));
      expect(cut.circle!.center.distanceTo(Vec2.zero), lessThan(1e-9));
    });

    test('a plane that leaves the sphere takes the circle and leaves the '
        'conic, and a line\'s meet with it comes back with the plane', () {
      final s = ball();
      final cut = added(SphereSectionCircle(id: 'k', sphere: s));
      final line = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', -100, 10),
          point2: point('b', 100, 10),
        ),
      );
      final meet = added(
        IntersectionPoint(id: 'm', curve1: line, curve2: cut, branchIndex: 0),
      );
      final other = added(
        IntersectionPoint(id: 'n', curve1: line, curve2: cut, branchIndex: 1),
      );
      final half = math.sqrt(900 - 100);
      expect(meet.position!.x.abs(), closeTo(half, 1e-9));
      expect(other.position!.x, closeTo(-meet.position!.x, 1e-9));
      final before = meet.position!;

      // Lift the sphere clear of the base plane.
      c.setFreePointHeight('o', 100);
      c.setFreePointHeight('r', 140);
      expect(s.shape, const SphereShape(Vec3(0, 0, 100), 50));
      expect(cut.circle, isNull);
      expect(cut.isDefined, isFalse);
      expect(cut.conic, isNotNull);
      expect(cut.conic!.isReal(), isTrue);
      expect(meet.position, isNull);
      expect(meet.projPoint, isNotNull, reason: 'a complex meet is a value');

      c.setFreePointHeight('o', 40);
      c.setFreePointHeight('r', 80);
      expect(cut.circle!.radius, closeTo(30, 1e-12));
      expect(meet.position!.distanceTo(before), lessThan(1e-9));
    });

    test('a plane that touches cuts no circle', () {
      final s = added(
        Sphere(
          id: 's',
          centre: point('o', 0, 0, 50),
          through: point('r', 50, 0, 50),
        ),
      );
      final cut = added(SphereSectionCircle(id: 'k', sphere: s));
      expect(cut.circle, isNull);
      expect(cut.isDefined, isFalse);
      c.setFreePointHeight('o', 49);
      expect(cut.circle, isNotNull);
    });

    test('takes a glued point and a tangent, in a tilted plane, like any '
        'circle drawn there', () {
      final s = ball();
      final plane = added(
        ThreePointPlane(
          id: 'p',
          point1: point('a', 0, 0, 40),
          point2: point('b', 100, 0, 140),
          point3: point('d', 0, 100, 40),
        ),
      );
      final cut = added(SphereSectionCircle(id: 'k', sphere: s, plane: plane));
      final glued = added(PointOnObject(id: 'g', curve: cut, parameter: 1.1));
      expect(glued.sheet, Sheet.of(plane));
      expect(
        glued.spacePosition!.distanceTo(const Vec3(0, 0, 40)),
        closeTo(50, 1e-9),
      );
      final outside = point('e', 80, 10, 0, plane);
      final tangent = added(
        TangentLine(id: 't', point: outside, circle: cut, branch: 0),
      );
      expect(tangent.isDefined, isTrue);
      // The tangent touches the sphere: its nearest point to the centre
      // is a radius away.
      final carrier = tangent.spaceParameterFrame!;
      final from = const Vec3(0, 0, 40) - carrier.origin;
      final across = from - carrier.direction * from.dot(carrier.direction);
      expect(across.norm, closeTo(50, 1e-6));
    });

    test('is gone with the sphere', () {
      final s = ball();
      final cut = added(SphereSectionCircle(id: 'k', sphere: s));
      c.setFreePointHeight('r', 40);
      c.moveFreePoint('r', Vec2.zero);
      expect(s.isDefined, isFalse);
      expect(cut.conic, isNull);
      expect(cut.circle, isNull);
    });
  });
}
