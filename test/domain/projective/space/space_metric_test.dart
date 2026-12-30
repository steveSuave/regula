import 'dart:math' as math;

import 'package:glados/glados.dart';
import 'package:regula/domain/math/polygon_math.dart';
import 'package:regula/domain/math/space_angle_geometry.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/line3.dart';
import 'package:regula/domain/projective/space/plane3.dart';
import 'package:regula/domain/projective/space/plane_frame.dart';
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

  group('vectorArea', () {
    test('a unit square in the base plane: its area along the normal it '
        'runs counter-clockwise from', () {
      expect(vectorArea([o, x, x + y, y]), z);
      expect(vectorArea([o, y, x + y, x]), -z);
    });

    test('a triangle anywhere, against Heron', () {
      const a = Vec3(1, 2, 3);
      const b = Vec3(4, -1, 5);
      const c = Vec3(-2, 0, 7);
      final ab = a.distanceTo(b);
      final bc = b.distanceTo(c);
      final ca = c.distanceTo(a);
      final s = (ab + bc + ca) / 2;
      expect(
        vectorArea([a, b, c]).norm,
        closeTo(math.sqrt(s * (s - ab) * (s - bc) * (s - ca)), 1e-12),
      );
    });

    test('does not depend on where the loop starts or where the origin '
        'is', () {
      const loop = [
        Vec3(0, 0, 0),
        Vec3(4, 0, 0),
        Vec3(5, 3, 0),
        Vec3(2, 5, 0),
        Vec3(-1, 2, 0),
      ];
      final area = vectorArea(loop);
      final turned = [...loop.skip(2), ...loop.take(2)];
      expect(vectorArea(turned).closeTo(area, 1e-12), isTrue);
      const far = Vec3(1e6, -2e6, 3e6);
      expect(
        vectorArea([for (final p in loop) p + far]).closeTo(area, 1e-6),
        isTrue,
      );
    });

    test('a non-convex loop has the area it encloses', () {
      // An L: a 2 × 2 square with a unit square cut from a corner.
      const l = [
        Vec3(0, 0, 5),
        Vec3(2, 0, 5),
        Vec3(2, 1, 5),
        Vec3(1, 1, 5),
        Vec3(1, 2, 5),
        Vec3(0, 2, 5),
      ];
      expect(vectorArea(l).norm, closeTo(3, 1e-12));
    });

    test('a skew quadrilateral reads its shadow, and goes to the area as '
        'it flattens', () {
      List<Vec3> lifted(double h) => [o, x, x + y + z * h, y];
      // Folded along a diagonal, its two triangles cast the shadow of
      // the mean plane.
      final folded = vectorArea(lifted(1)).norm;
      final triangles =
          vectorArea([o, x, x + y + z]).norm +
          vectorArea([o, x + y + z, y]).norm;
      expect(folded, lessThan(triangles));
      expect(vectorArea(lifted(1e-9)).norm, closeTo(1, 1e-9));
      expect(vectorArea(lifted(0)).norm, 1);
    });

    test('is zero for fewer than three points', () {
      expect(vectorArea([]), Vec3.zero);
      expect(vectorArea([o, x]), Vec3.zero);
    });

    Glados(any.planeFrame).test(
      'in a plane it is the shoelace sum of the plane\'s own coordinates',
      (frame) {
        const flat = [
          Vec2(0, 0),
          Vec2(4, 0),
          Vec2(5, 3),
          Vec2(2, 5),
          Vec2(-1, 2),
        ];
        final area = vectorArea([for (final p in flat) frame.lift(p)]);
        expect(area.norm, closeTo(polygonSignedArea(flat).abs(), 1e-7));
        expect(area.cross(frame.normal).norm, lessThan(1e-7));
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

  // Intent 017.
  group('parallel to rounding', () {
    test('a direction is parallel to itself, to its opposite and to a '
        'copy one bit off; not to a zero vector', () {
      const u = Vec3(0.3, -1.7, 2.9);
      expect(parallelToRounding(u, u), isTrue);
      expect(parallelToRounding(u, u * -4.0), isTrue);
      expect(
        parallelToRounding(u, const Vec3(0.30000000000000004, -1.7, 2.9)),
        isTrue,
      );
      expect(parallelToRounding(u, Vec3.zero), isFalse);
      expect(parallelToRounding(Vec3.zero, Vec3.zero), isFalse);
    });

    test('the band is the kernel\'s own tolerance: 1e-10 is inside, '
        '1e-8 is outside, at any length', () {
      for (final scale in [1e-6, 1.0, 1e6]) {
        final u = x * scale;
        expect(parallelToRounding(u, const Vec3(1, 1e-10, 0)), isTrue);
        expect(parallelToRounding(u, const Vec3(1, 1e-8, 0)), isFalse);
        expect(squareToRounding(u, const Vec3(1e-10, 1, 0)), isTrue);
        expect(squareToRounding(u, const Vec3(1e-8, 1, 0)), isFalse);
      }
      expect(squareToRounding(x, Vec3.zero), isFalse);
    });

    Glados2(any.vec3, any.vec3).test(
      'what a drag could leave is never parallel: turned by 1e-6',
      (u, w) {
        final axis = u.cross(w).normalizedOrNull;
        final unit = u.normalizedOrNull;
        if (axis == null || unit == null) {
          return;
        }
        final turned = unit + axis.cross(unit) * 1e-6;
        expect(parallelToRounding(u, turned), isFalse);
        expect(parallelToRounding(u, unit * 3.0), isTrue);
      },
    );
  });

  group('commonPerpendicular, parallel to rounding', () {
    test('lines one bit from parallel read the gap, not noise', () {
      // The two directions differ in the last bit of one coordinate.
      final l = through(const Vec3(0.1, 0.2, 0), const Vec3(2.37, 0.91, 0));
      final m = through(
        const Vec3(0.1, 0.2, 3),
        const Vec3(2.3700000000000006, 0.91, 3),
      );
      expect(l.direction.cross(m.direction).isZero, isFalse);
      expect(commonPerpendicular(l, m)!.distance, closeTo(3, 1e-12));
      expect(commonPerpendicular(m, l)!.distance, closeTo(3, 1e-12));
    });
  });

  group('footOnLine', () {
    test('is the nearest point of the line', () {
      final l = through(o, x);
      expect(footOnLine(const Vec3(3, 4, 5), l), const Vec3(3, 0, 0));
      expect(footOnLine(const Vec3(7, 0, 0), l), const Vec3(7, 0, 0));
      expect(footOnLine(o, const Line3(Vec3.zero, Vec3(0, 0, 1))), isNull);
    });

    Glados2(any.vec3, any.vec3).test(
      'the foot is on the line and the way to it is square to the line',
      (a, p) {
        final b = a + const Vec3(1, 2, -1);
        final l = through(a, b);
        final foot = footOnLine(p, l)!;
        final scale = 1 + a.norm + p.norm;
        expect((foot - a).cross(b - a).norm, lessThan(1e-9 * scale * scale));
        expect((p - foot).dot(b - a).abs(), lessThan(1e-9 * scale * scale));
      },
    );
  });

  group('planeGap, planesCommonPoint', () {
    final floor = PlaneFrame(o, x, y);

    test('parallel planes: the perpendicular from the given point', () {
      final ceiling = PlaneFrame(const Vec3(5, 5, 3), y, x);
      final gap = planeGap(floor, ceiling, const Vec3(1, 2, 3))!;
      expect(gap.distance, 3);
      expect(gap.onQ, const Vec3(1, 2, 3));
      expect(gap.onP, const Vec3(1, 2, 0));
      // One plane twice is at distance 0 from itself, and parallel.
      expect(planeGap(floor, floor, o)!.distance, 0);
    });

    test('planes that meet have no gap, and a point of their line', () {
      final wall = PlaneFrame(const Vec3(2, 0, 0), y, z);
      expect(planeGap(floor, wall, wall.origin), isNull);
      final at = planesCommonPoint(floor, wall, const Vec3(9, 4, 7))!;
      expect(at.distanceTo(const Vec3(2, 4, 0)), lessThan(1e-12));
    });

    test('parallel planes share no finite point', () {
      final ceiling = PlaneFrame(const Vec3(0, 0, 3), x, y);
      expect(planesCommonPoint(floor, ceiling, o), isNull);
    });
  });

  group('linePlaneGap', () {
    final floor = PlaneFrame(o, x, y);

    test('a parallel line: the perpendicular from the given point', () {
      final l = through(const Vec3(0, 0, 2), const Vec3(3, 1, 2));
      final gap = linePlaneGap(l, floor, const Vec3(3, 1, 2))!;
      expect(gap.distance, 2);
      expect(gap.onPlane, const Vec3(3, 1, 0));
    });

    test('a line in the plane is at 0; one that meets it has no gap', () {
      expect(linePlaneGap(through(o, x), floor, x)!.distance, 0);
      expect(linePlaneGap(through(o, far), floor, o), isNull);
    });
  });

  group('cylinderLateralArea', () {
    test('upright is 2πrh; flat is the strip the rim sweeps, 4rd', () {
      expect(cylinderLateralArea(3, 4, 0), closeTo(24 * math.pi, 1e-12));
      expect(cylinderLateralArea(3, 0, 5), 60);
      expect(cylinderLateralArea(3, 0, 0), 0);
      expect(cylinderLateralArea(3, -4, 0), closeTo(24 * math.pi, 1e-12));
    });

    test('oblique, against a prism of 100 000 sides on the same circle', () {
      for (final (r, h, d) in [
        (1.0, 1.0, 1.0),
        (3.0, 4.0, 2.5),
        (0.7, 0.01, 5.0),
        (2.0, 9.0, 1e-3),
        (1.0, 1e-6, 1.0),
      ]) {
        const n = 100000;
        // Each side face is a parallelogram on a chord and the axis.
        final axis = Vec3(d, 0, h);
        var sum = 0.0;
        for (var i = 0; i < n; i++) {
          final a = 2 * math.pi * i / n;
          final b = 2 * math.pi * (i + 1) / n;
          final chord =
              Vec3(math.cos(b), math.sin(b), 0) * r -
              Vec3(math.cos(a), math.sin(a), 0) * r;
          sum += chord.cross(axis).norm;
        }
        expect(
          cylinderLateralArea(r, h, d),
          closeTo(sum, 1e-9 * sum),
          reason: 'r $r, h $h, d $d',
        );
      }
    });

    test('is continuous as the height goes to 0', () {
      expect(cylinderLateralArea(2, 1e-9, 3), closeTo(24, 1e-7));
      expect(cylinderLateralArea(2, 1e-150, 3), closeTo(24, 1e-10));
    });
  });

  group('coneLateralArea', () {
    test('upright is πr√(r² + h²); the fixture\'s cone is 15π', () {
      expect(coneLateralArea(3, 4, 0), closeTo(15 * math.pi, 1e-12));
      expect(coneLateralArea(3, -4, 0), closeTo(15 * math.pi, 1e-12));
    });

    /// The side as [n] triangles from the apex to the rim.
    double byTriangles(double r, double h, double d, int n) {
      final apex = Vec3(d, 0, h);
      var sum = 0.0;
      for (var i = 0; i < n; i++) {
        final a = 2 * math.pi * i / n;
        final b = 2 * math.pi * (i + 1) / n;
        final p = Vec3(math.cos(a), math.sin(a), 0) * r;
        final q = Vec3(math.cos(b), math.sin(b), 0) * r;
        sum += (p - apex).cross(q - apex).norm / 2;
      }
      return sum;
    }

    test('oblique, against a pyramid of 100 000 sides on the same '
        'circle', () {
      for (final (r, h, d) in [
        (1.0, 1.0, 1.0),
        (3.0, 4.0, 2.5),
        (3.0, 4.0, 3.0),
        (3.0, 4.0, 30.0),
        (0.7, 0.01, 0.5),
        (2.0, 9.0, 1e-3),
      ]) {
        final sum = byTriangles(r, h, d, 100000);
        expect(
          coneLateralArea(r, h, d),
          closeTo(sum, 1e-9 * sum),
          reason: 'r $r, h $h, d $d',
        );
      }
    });

    test('flat: the disc while the apex is in it, and more outside', () {
      expect(coneLateralArea(2, 0, 0), closeTo(4 * math.pi, 1e-12));
      expect(coneLateralArea(2, 0, 1.5), closeTo(4 * math.pi, 1e-12));
      expect(coneLateralArea(2, 0, 2), closeTo(4 * math.pi, 1e-12));
      final outside = coneLateralArea(2, 0, 5);
      expect(outside, closeTo(byTriangles(2, 0, 5, 400000), 1e-8 * outside));
      expect(outside, greaterThan(4 * math.pi));
    });

    test('nearly flat with the apex outside, the worst case the cap '
        'bounds: within 1e-8 of the flat value', () {
      final flat = coneLateralArea(1, 0, 3);
      expect(coneLateralArea(1, 1e-6, 3), closeTo(flat, 1e-8 * flat));
    });

    test('is continuous as the lean passes the radius and as it goes '
        'to 0', () {
      final at = coneLateralArea(3, 4, 3);
      expect(coneLateralArea(3, 4, 3 - 1e-9), closeTo(at, 1e-7));
      expect(coneLateralArea(3, 4, 3 + 1e-9), closeTo(at, 1e-7));
      expect(coneLateralArea(3, 4, 1e-12), closeTo(15 * math.pi, 1e-9));
    });

    test('a hundred cones at the cap take well under a frame', () {
      final watch = Stopwatch()..start();
      var sum = 0.0;
      for (var i = 0; i < 100; i++) {
        sum += coneLateralArea(1, 1e-6 * (i + 1), 3);
      }
      watch.stop();
      expect(sum, greaterThan(0));
      expect(watch.elapsedMilliseconds, lessThan(400));
    });
  });
}
