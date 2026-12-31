import 'dart:math' as math;

import 'package:glados/glados.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/conic_shape.dart';
import 'package:regula/domain/projective/space/plane_frame.dart';
import 'package:regula/domain/projective/space/sphere3.dart';

import 'generators.dart';

/// A rotation about the z axis followed by one about the x axis, and a
/// shift: a rigid motion that is not special in any coordinate.
Vec3 turned(Vec3 p) {
  const a = 0.7;
  const b = -1.1;
  final x = p.x * math.cos(a) - p.y * math.sin(a);
  final y = p.x * math.sin(a) + p.y * math.cos(a);
  final y2 = y * math.cos(b) - p.z * math.sin(b);
  final z2 = y * math.sin(b) + p.z * math.cos(b);
  return Vec3(x, y2, z2);
}

Vec3 moved(Vec3 p) => turned(p) + const Vec3(3, -5, 2);

void main() {
  const sphere = Sphere3(Vec3(10, 20, 30), 25);

  group('Sphere3', () {
    test('through a point: the squared distance, and the volume', () {
      final s = Sphere3.through(const Vec3(1, 2, 3), const Vec3(1, 5, 7));
      expect(s.radiusSquared, 25);
      expect(s.radius, 5);
      expect(s.volume, closeTo(4 / 3 * math.pi * 125, 1e-9));
    });
  });

  group('meetLine', () {
    test('a line through the centre meets at ±r, the smaller first', () {
      final meets = sphere.meetLine(sphere.centre, Vec3.unitX)!;
      expect(meets.$1, -5);
      expect(meets.$2, 5);
    });

    test('the parameters are measured from the origin handed in', () {
      final meets = sphere.meetLine(const Vec3(-90, 20, 30), Vec3.unitX)!;
      expect(meets.$1, closeTo(95, 1e-12));
      expect(meets.$2, closeTo(105, 1e-12));
    });

    test('a tangent line gives one parameter twice', () {
      final meets = sphere.meetLine(const Vec3(0, 25, 30), Vec3.unitX)!;
      expect(meets.$1, meets.$2);
      expect(meets.$1, 10);
    });

    test('a line that misses has no meet', () {
      expect(sphere.meetLine(const Vec3(0, 25.001, 30), Vec3.unitX), isNull);
      expect(sphere.meetLine(const Vec3(0, 0, 0), Vec3.unitZ), isNull);
    });

    test('a chord off the centre', () {
      // 3 off the axis of a sphere of radius 5: half-chord 4.
      final meets = sphere.meetLine(const Vec3(10, 23, 30), Vec3.unitZ)!;
      expect(meets.$1, closeTo(-4, 1e-12));
      expect(meets.$2, closeTo(4, 1e-12));
    });

    Glados3(any.vec3, any.vec3, any.vec3).test(
      'every meet is on the sphere, in order, and a rigid motion moves '
      'nothing along the line',
      (centre, a, b) {
        final direction = (b - a).normalizedOrNull;
        if (direction == null) {
          return;
        }
        final s = Sphere3(centre, 2500);
        final meets = s.meetLine(a, direction);
        final movedMeets = Sphere3(
          moved(centre),
          2500,
        ).meetLine(moved(a), turned(direction));
        if (meets == null) {
          // A miss by rounding on one side only is not a disagreement.
          if (movedMeets != null) {
            expect(movedMeets.$2 - movedMeets.$1, lessThan(1e-3));
          }
          return;
        }
        expect(meets.$1, lessThanOrEqualTo(meets.$2));
        for (final t in [meets.$1, meets.$2]) {
          expect((a + direction * t).distanceTo(centre), closeTo(50, 1e-6));
        }
        if (movedMeets == null) {
          expect(meets.$2 - meets.$1, lessThan(1e-3));
          return;
        }
        // A grazing chord's ends move like the root of a rounding error.
        if (meets.$2 - meets.$1 > 1) {
          expect(movedMeets.$1, closeTo(meets.$1, 1e-6));
          expect(movedMeets.$2, closeTo(meets.$2, 1e-6));
        }
      },
    );
  });

  group('sectionOf and sectionIn', () {
    final level = PlaneFrame(const Vec3(0, 0, 33), Vec3.unitX, Vec3.unitY);

    test('at distance d: the foot as centre, r² − d² as squared radius', () {
      final cut = sphere.sectionOf(level);
      expect(cut.centre, const Vec2(10, 20));
      expect(cut.radiusSquared, 16);
    });

    test('the conic is that circle in the plane\'s coordinates', () {
      final circle = sphere.sectionIn(level).toCircleEq()!;
      expect(circle.center.x, closeTo(10, 1e-12));
      expect(circle.center.y, closeTo(20, 1e-12));
      expect(circle.radius, closeTo(4, 1e-12));
    });

    test('a plane through the centre cuts a great circle', () {
      final frame = PlaneFrame.throughPoints(
        sphere.centre,
        sphere.centre + const Vec3(1, 1, 0),
        sphere.centre + const Vec3(0, 1, 1),
      )!;
      final cut = sphere.sectionOf(frame);
      expect(cut.centre.x, closeTo(0, 1e-12));
      expect(cut.centre.y, closeTo(0, 1e-12));
      expect(cut.radiusSquared, closeTo(25, 1e-12));
    });

    test('a plane that misses: a negative squared radius, a real conic '
        'with no real curve', () {
      final far = PlaneFrame(const Vec3(0, 0, 40), Vec3.unitX, Vec3.unitY);
      expect(sphere.sectionOf(far).radiusSquared, -75);
      final conic = sphere.sectionIn(far);
      expect(conic.isZero, isFalse);
      expect(conic.isReal(), isTrue);
      expect(conic.toCircleEq(), isNull);
      expect(ConicShape.of(conic).isParameterized, isFalse);
    });

    test('a plane that touches: squared radius zero', () {
      final touching = PlaneFrame(const Vec3(0, 0, 35), Vec3.unitX, Vec3.unitY);
      expect(sphere.sectionOf(touching).radiusSquared, 0);
    });

    Glados2(any.vec3, any.planeFrame).test(
      'the real points of a cut, lifted, are on the sphere',
      (centre, frame) {
        final s = Sphere3(centre, 2500);
        final cut = s.sectionOf(frame);
        if (cut.radiusSquared <= 0) {
          return;
        }
        final rho = math.sqrt(cut.radiusSquared);
        for (final angle in [0.0, 1.0, 2.5, 4.0]) {
          final onCut =
              cut.centre + Vec2(math.cos(angle), math.sin(angle)) * rho;
          expect(frame.lift(onCut).distanceTo(centre), closeTo(50, 1e-6));
        }
      },
    );

    Glados2(any.vec3, any.triangle3).test(
      'a rigid motion of sphere and plane leaves the cut where it was in '
      'the plane',
      (centre, t) {
        final frame = PlaneFrame.throughPoints(t.$1, t.$2, t.$3)!;
        final movedFrame = PlaneFrame.throughPoints(
          moved(t.$1),
          moved(t.$2),
          moved(t.$3),
        )!;
        final cut = Sphere3(centre, 2500).sectionOf(frame);
        final movedCut = Sphere3(moved(centre), 2500).sectionOf(movedFrame);
        expect(movedCut.centre.x, closeTo(cut.centre.x, 1e-6));
        expect(movedCut.centre.y, closeTo(cut.centre.y, 1e-6));
        expect(movedCut.radiusSquared, closeTo(cut.radiusSquared, 1e-5));
      },
    );
  });

  group('throughPoints (intent 019)', () {
    final random = math.Random(19);
    double within(double size) => (random.nextDouble() * 2 - 1) * size;
    Vec3 direction() {
      while (true) {
        final v = Vec3(within(1), within(1), within(1));
        if (v.norm > 0.1 && v.norm <= 1) {
          return v.normalizedOrNull!;
        }
      }
    }

    test('1000 random spheres are found again from four of their points', () {
      for (var i = 0; i < 1000; i++) {
        final centre = Vec3(within(100), within(100), within(100));
        final radius = 0.5 + random.nextDouble() * 50;
        final points = [
          for (var k = 0; k < 4; k++) centre + direction() * radius,
        ];
        // How flat the four are decides how well they say the centre.
        final height =
            (points[1] - points[0])
                .cross(points[2] - points[0])
                .dot(points[3] - points[0])
                .abs() /
            (radius * radius * radius);
        final s = Sphere3.throughPoints(points)!;
        for (final p in points) {
          expect((p - s.centre).norm, closeTo(s.radius, 1e-12 * s.radius));
        }
        if (height > 1e-2) {
          expect(s.centre.distanceTo(centre), lessThan(1e-10));
          expect(s.radius, closeTo(radius, 1e-10));
        }
      }
    });

    const flat = [Vec3(0, 0, 0), Vec3(4, 1, 0), Vec3(1, 5, 0), Vec3(-3, 2, 0)];

    test('four points in one plane have none, however the plane lies', () {
      expect(Sphere3.throughPoints(flat), isNull);
      // Here they are in it only to the last bit.
      expect(Sphere3.throughPoints([for (final p in flat) moved(p)]), isNull);
      // Four on one circle are no better.
      expect(
        Sphere3.throughPoints(const [
          Vec3(1, 0, 0),
          Vec3(0, 1, 0),
          Vec3(-1, 0, 0),
          Vec3(0, -1, 0),
        ]),
        isNull,
      );
      expect(
        Sphere3.throughPoints([flat[0], flat[1], flat[2], flat[2]]),
        isNull,
      );
      expect(Sphere3.throughPoints(flat.sublist(0, 3)), isNull);
    });

    test('a hair out of the plane they have a very large one, through all '
        'four, on the side the point went', () {
      for (final height in [1e-3, 1e-6, 1e-9, -1e-6]) {
        final points = [...flat.take(3), Vec3(-3, 2, height)];
        final s = Sphere3.throughPoints(points)!;
        expect(s.radius, greaterThan(1 / height.abs()));
        for (final p in points) {
          expect((p - s.centre).norm, closeTo(s.radius, 1e-15 * s.radius * 8));
        }
      }
      double side(double height) =>
          Sphere3.throughPoints([...flat.take(3), Vec3(-3, 2, height)])!
              .centre
              .z;
      expect(side(1e-6).sign, -side(-1e-6).sign);
    });

    test('more points than four: on one sphere or not', () {
      const cube = [
        Vec3(0, 0, 0),
        Vec3(2, 0, 0),
        Vec3(2, 2, 0),
        Vec3(0, 2, 0),
        Vec3(0, 0, 2),
        Vec3(2, 0, 2),
        Vec3(2, 2, 2),
        Vec3(0, 2, 2),
      ];
      final s = Sphere3.throughPoints([for (final p in cube) moved(p)])!;
      expect(s.radius, closeTo(math.sqrt(3), 1e-14));
      expect(s.centre.distanceTo(moved(const Vec3(1, 1, 1))), lessThan(1e-14));
      expect(
        Sphere3.throughPoints([...cube.take(7), const Vec3(0, 2, 2 + 1e-9)]),
        isNull,
      );
    });
  });

  group('meetSphere (intent 019)', () {
    test('two of radius r at distance r: r√3⁄2, halfway', () {
      const r = 7.0;
      final a = moved(Vec3.zero);
      final b = moved(const Vec3(0, 0, r));
      final meet = Sphere3(a, r * r).meetSphere(Sphere3(b, r * r))!;
      expect(
        math.sqrt(meet.radiusSquared),
        closeTo(r * math.sqrt(3) / 2, 1e-13),
      );
      expect(meet.frame.origin.distanceTo((a + b) / 2), lessThan(1e-14));
      expect(meet.frame.normal.distanceTo((b - a) / r), lessThan(1e-14));
    });

    Glados2(any.vec3, any.vec3).test(
      'the same place from either sphere, with the normal turned round, and '
      'the same circle as the plane cuts from each',
      (c1, c2) {
        if (c1.distanceTo(c2) < 1) {
          return;
        }
        final s1 = Sphere3(c1, 900);
        final s2 = Sphere3(c2, 2500);
        final one = s1.meetSphere(s2)!;
        final two = s2.meetSphere(s1)!;
        expect(one.frame.origin, two.frame.origin);
        expect(one.radiusSquared, two.radiusSquared);
        expect((one.frame.normal + two.frame.normal).norm, lessThan(1e-14));
        for (final sphere in [s1, s2]) {
          final cut = sphere.sectionOf(one.frame);
          final scale = 1 + one.radiusSquared.abs();
          expect(cut.radiusSquared, closeTo(one.radiusSquared, 1e-11 * scale));
          expect(cut.centre.norm, lessThan(1e-10));
        }
      },
    );

    test('touching: exactly zero; apart and one inside the other: negative, '
        'and the plane is there', () {
      const small = Sphere3(Vec3.zero, 9);
      SphereMeet meet(double at) =>
          small.meetSphere(Sphere3(Vec3(at, 0, 0), 25))!;
      expect(meet(8).radiusSquared, 0);
      expect(meet(8).frame.origin, const Vec3(3, 0, 0));
      expect(meet(2).radiusSquared, 0);
      expect(meet(2).frame.origin, const Vec3(-3, 0, 0));
      expect(meet(8.001).radiusSquared, lessThan(0));
      expect(meet(1).radiusSquared, lessThan(0));
      expect(meet(7.9).radiusSquared, greaterThan(0));
    });

    test('about one centre there is none', () {
      expect(
        const Sphere3(
          Vec3(1, 2, 3),
          4,
        ).meetSphere(const Sphere3(Vec3(1, 2, 3), 9)),
        isNull,
      );
    });

    test('a sphere of 1e9 beside one of 1 keeps its digits', () {
      // The large surface passes k above the small centre, all but flat:
      // the plane is at k + (1 − k²) ⁄ 2D.
      const big = 1e9;
      for (final k in [0.0, 0.25, -0.5]) {
        final meet = const Sphere3(
          Vec3.zero,
          1,
        ).meetSphere(Sphere3(const Vec3(big, 0, 0), (big - k) * (big - k)))!;
        expect(meet.frame.origin.x, closeTo(k, 2e-7));
        expect(meet.radiusSquared, closeTo(1 - k * k, 4e-7));
      }
    });
  });
}
