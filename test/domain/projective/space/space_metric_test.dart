import 'dart:math' as math;

import 'package:glados/glados.dart';
import 'package:regula/domain/math/space_angle_geometry.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/line3.dart';
import 'package:regula/domain/projective/space/plane3.dart';
import 'package:regula/domain/projective/space/point3.dart';
import 'package:regula/domain/projective/space/space_metric.dart';

import 'generators.dart';

Line3 through(Vec3 a, Vec3 b) => Point3.lift(a).join(Point3.lift(b));

Plane3 planeOf(Vec3 a, Vec3 b, Vec3 c) =>
    Plane3.through(Point3.lift(a), Point3.lift(b), Point3.lift(c));

/// A rotation about the z axis followed by one about the x axis, and a
/// shift: a rigid motion that is not special in any coordinate.
Vec3 moved(Vec3 p) {
  const a = 0.7;
  const b = -1.1;
  final x = p.x * math.cos(a) - p.y * math.sin(a);
  final y = p.x * math.sin(a) + p.y * math.cos(a);
  final y2 = y * math.cos(b) - p.z * math.sin(b);
  final z2 = y * math.sin(b) + p.z * math.cos(b);
  return Vec3(x + 3, y2 - 5, z2 + 2);
}

void main() {
  // The unit cube.
  const o = Vec3(0, 0, 0);
  const x = Vec3(1, 0, 0);
  const y = Vec3(0, 1, 0);
  const z = Vec3(0, 0, 1);
  const far = Vec3(1, 1, 1);

  group('angleBetween', () {
    test('reads right, straight and zero angles exactly', () {
      expect(angleBetween(x, y), math.pi / 2);
      expect(angleBetween(x, -x), math.pi);
      expect(angleBetween(x, x * 3), 0);
    });

    test('keeps its digits near zero, where acos does not', () {
      const tiny = 1e-9;
      expect(angleBetween(x, const Vec3(1, tiny, 0)), closeTo(tiny, 1e-18));
    });

    test('is null for a zero vector', () {
      expect(angleBetween(Vec3.zero, x), isNull);
      expect(angleBetween(x, Vec3.zero), isNull);
    });
  });

  group('lineLineAngle', () {
    test("a cube's body diagonal with an edge", () {
      expect(
        lineLineAngle(through(o, far), through(o, x)),
        closeTo(math.atan(math.sqrt2), 1e-15),
      );
    });

    test('skew edges of a cube are at a right angle', () {
      expect(
        lineLineAngle(through(o, x), through(z, z + y)),
        closeTo(math.pi / 2, 1e-15),
      );
    });

    test('folds to the acute angle whatever the senses', () {
      final l = through(o, x);
      final m = through(o, const Vec3(-1, 1, 0));
      expect(lineLineAngle(l, m), closeTo(math.pi / 4, 1e-15));
    });

    test('parallel lines are at zero, and a line at infinity has none', () {
      expect(lineLineAngle(through(o, x), through(y, y + x)), 0);
      expect(
        lineLineAngle(through(o, x), const Line3(Vec3.zero, Vec3(0, 0, 1))),
        isNull,
      );
    });

    Glados2(any.triangle3, any.triangle3).test(
      'is symmetric and unchanged by a rigid motion',
      (s, t) {
        final l = through(s.$1, s.$2);
        final m = through(t.$1, t.$3);
        final angle = lineLineAngle(l, m)!;
        expect(lineLineAngle(m, l), closeTo(angle, 1e-12));
        expect(
          lineLineAngle(
            through(moved(s.$1), moved(s.$2)),
            through(moved(t.$1), moved(t.$3)),
          ),
          closeTo(angle, 1e-9),
        );
      },
    );
  });

  group('linePlaneAngle', () {
    test("a cube's body diagonal with a face", () {
      expect(
        linePlaneAngle(through(o, far), planeOf(o, x, y)),
        closeTo(math.atan(1 / math.sqrt2), 1e-15),
      );
    });

    test('a line in the plane is at zero and a normal at a right angle', () {
      final base = planeOf(o, x, y);
      expect(linePlaneAngle(through(o, x), base), 0);
      expect(linePlaneAngle(through(o, z), base), math.pi / 2);
    });

    test('is null for the plane at infinity', () {
      expect(linePlaneAngle(through(o, x), const Plane3(0, 0, 0, 1)), isNull);
    });

    Glados2(any.triangle3, any.triangle3).test(
      'is the complement of the angle to the normal',
      (s, t) {
        final l = through(s.$1, s.$2);
        final p = planeOf(t.$1, t.$2, t.$3);
        final toNormal = lineLineAngle(l, through(Vec3.zero, p.normal))!;
        expect(linePlaneAngle(l, p)! + toNormal, closeTo(math.pi / 2, 1e-9));
      },
    );
  });

  group('dihedralArms', () {
    double wedge(Plane3 p, Plane3 q, int s1, int s2) {
      final arms = dihedralArms(p, q, s1, s2)!;
      return angleBetween(arms.arm1, arms.arm2)!;
    }

    test('the arms lie in their planes, across the common line', () {
      final p = planeOf(o, x, y);
      final q = planeOf(o, x, const Vec3(0, 1, 2));
      final arms = dihedralArms(p, q, 1, 1)!;
      final along = p.normal.cross(q.normal);
      expect(arms.arm1.dot(p.normal), closeTo(0, 1e-15));
      expect(arms.arm2.dot(q.normal), closeTo(0, 1e-15));
      expect(arms.arm1.dot(along), closeTo(0, 1e-15));
      expect(arms.arm2.dot(along), closeTo(0, 1e-15));
      expect(arms.arm1.norm, closeTo(1, 1e-15));
    });

    test('the four sign pairs give the wedge and its supplement', () {
      final p = planeOf(o, x, y);
      final q = planeOf(o, x, const Vec3(0, 1, 2));
      final theta = wedge(p, q, 1, 1);
      expect(math.min(theta, math.pi - theta), closeTo(math.atan(2), 1e-12));
      expect(wedge(p, q, -1, -1), closeTo(theta, 1e-12));
      expect(wedge(p, q, 1, -1), closeTo(math.pi - theta, 1e-12));
      expect(wedge(p, q, -1, 1), closeTo(math.pi - theta, 1e-12));
    });

    test('two faces of a regular tetrahedron: arccos(1/3)', () {
      const a = Vec3(1, 1, 1);
      const b = Vec3(1, -1, -1);
      const c = Vec3(-1, 1, -1);
      const d = Vec3(-1, -1, 1);
      final p = planeOf(a, b, c);
      final q = planeOf(a, b, d);
      final theta = wedge(p, q, 1, 1);
      expect(
        math.min(theta, math.pi - theta),
        closeTo(math.acos(1 / 3), 1e-12),
      );
    });

    test('parallel and equal planes have no wedge', () {
      final p = planeOf(o, x, y);
      expect(dihedralArms(p, planeOf(z, z + x, z + y), 1, 1), isNull);
      expect(dihedralArms(p, p, 1, 1), isNull);
    });
  });

  group('commonPerpendicular', () {
    test('skew edges of a cube: the edge between them', () {
      final feet = commonPerpendicular(through(o, x), through(z, z + y))!;
      expect(feet.foot1.closeTo(o, 1e-15), isTrue);
      expect(feet.foot2.closeTo(z, 1e-15), isTrue);
      expect(feet.distance, closeTo(1, 1e-15));
    });

    test('lines that meet have both feet where they meet', () {
      final feet = commonPerpendicular(through(x, far), through(y, far))!;
      expect(feet.foot1.closeTo(far, 1e-12), isTrue);
      expect(feet.foot2.closeTo(far, 1e-12), isTrue);
      expect(feet.distance, closeTo(0, 1e-12));
    });

    test('exactly parallel lines read the gap, from the first one\'s '
        'anchor', () {
      final l = through(o, x);
      final m = through(const Vec3(5, 3, 4), const Vec3(7, 3, 4));
      final feet = commonPerpendicular(l, m)!;
      expect(feet.foot1, l.anchor);
      expect(feet.foot2.closeTo(const Vec3(0, 3, 4), 1e-12), isTrue);
      expect(feet.distance, closeTo(5, 1e-12));
      // One line twice is at distance 0 from itself.
      expect(commonPerpendicular(l, l)!.distance, 0);
    });

    test('lines a hair from parallel are as close as they really get, '
        'far away', () {
      // Two lines a unit apart at x = 0 that cross over one another at
      // x = 1e6: the gap where they are drawn is 1, the distance 0.
      final l = through(o, x);
      final m = through(const Vec3(0, 1, 0), const Vec3(1e6, 0, 0));
      final feet = commonPerpendicular(l, m)!;
      expect(feet.distance, closeTo(0, 1e-6));
      expect(feet.foot1.x, closeTo(1e6, 1e-3));
    });

    test('a line at infinity has none', () {
      expect(
        commonPerpendicular(
          through(o, x),
          const Line3(Vec3.zero, Vec3(0, 0, 1)),
        ),
        isNull,
      );
    });

    Glados2(any.triangle3, any.triangle3).test(
      'the witness is square to both lines, the distance is symmetric, and '
      'no two points of the lines are closer',
      (s, t) {
        final l = through(s.$1, s.$2);
        final m = through(t.$1, t.$3);
        final feet = commonPerpendicular(l, m)!;
        final scale = 1 + feet.foot1.norm + feet.foot2.norm;
        final witness = feet.foot2 - feet.foot1;
        final d1 = l.direction.normalizedOrNull!;
        final d2 = m.direction.normalizedOrNull!;
        expect(witness.dot(d1).abs(), lessThan(1e-7 * scale));
        expect(witness.dot(d2).abs(), lessThan(1e-7 * scale));
        expect(
          commonPerpendicular(m, l)!.distance,
          closeTo(feet.distance, 1e-7 * scale),
        );
        for (final u in [-3.0, 0.0, 0.5, 2.0]) {
          for (final v in [-1.0, 0.25, 4.0]) {
            final p = s.$1 + (s.$2 - s.$1) * u;
            final q = t.$1 + (t.$3 - t.$1) * v;
            expect(
              p.distanceTo(q),
              greaterThanOrEqualTo(feet.distance - 1e-7 * scale),
            );
          }
        }
      },
    );
  });

  group('SpaceAngleGeometry', () {
    test('measures between its arms and samples the arc between them', () {
      final angle = SpaceAngleGeometry.fromRays(x, o, y)!;
      expect(angle.measure, math.pi / 2);
      expect(angle.directionAt(0), x);
      expect(angle.directionAt(math.pi / 2).closeTo(y, 1e-15), isTrue);
      expect(
        angle.bisector.closeTo(Vec3(math.sqrt1_2, math.sqrt1_2, 0), 1e-15),
        isTrue,
      );
    });

    test('is null when an arm is on the vertex', () {
      expect(SpaceAngleGeometry.fromRays(o, o, y), isNull);
      expect(SpaceAngleGeometry.fromRays(x, o, o), isNull);
    });

    test('a straight angle still has a direction to draw from', () {
      final angle = SpaceAngleGeometry.fromRays(x, o, -x)!;
      expect(angle.measure, math.pi);
      expect(angle.directionAt(1), x);
    });
  });
}
