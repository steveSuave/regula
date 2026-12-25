// Intent 004, milestone 5: what a round solid is to a line through it.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec3.dart';

void main() {
  // On the base plane about the origin, radius 3, rising 4 up the z
  // axis.
  const cone = ConeShape(Vec3.zero, Vec3.unitX, Vec3.unitY, 3, Vec3(0, 0, 4));
  const cylinder = CylinderShape(
    Vec3.zero,
    Vec3.unitX,
    Vec3.unitY,
    3,
    Vec3(0, 0, 4),
  );
  const sphere = SphereShape(Vec3(1, 2, 3), 5);

  void expectSpan((double, double)? got, double from, double to) {
    expect(got, isNotNull);
    expect(got!.$1, closeTo(from, 1e-9));
    expect(got.$2, closeTo(to, 1e-9));
  }

  group('a sphere', () {
    test('a line through the centre is inside for a diameter', () {
      expectSpan(sphere.span(const Vec3(1, 2, -10), Vec3.unitZ), 8, 18);
      // The parameter is in units of the direction given.
      expectSpan(sphere.span(const Vec3(1, 2, -10), const Vec3(0, 0, 2)), 4, 9);
    });

    test('a line that misses, and one that only touches, have no stretch '
        'inside', () {
      expect(sphere.span(const Vec3(7, 2, 0), Vec3.unitZ), isNull);
      expect(sphere.span(const Vec3(6, 2, 0), Vec3.unitZ), isNull);
    });

    test('holds its surface and its inside', () {
      expect(sphere.contains(const Vec3(1, 2, 3)), isTrue);
      expect(sphere.contains(const Vec3(6, 2, 3)), isTrue);
      expect(sphere.contains(const Vec3(6.001, 2, 3)), isFalse);
    });
  });

  group('a cylinder', () {
    test('along its axis: from one end to the other', () {
      expectSpan(cylinder.span(const Vec3(0, 0, -5), Vec3.unitZ), 5, 9);
      expectSpan(cylinder.span(const Vec3(2, 1, 10), Vec3.unitZ), -10, -6);
    });

    test('across it: a chord of its section', () {
      expectSpan(cylinder.span(const Vec3(-10, 0, 2), Vec3.unitX), 7, 13);
      final half = math.sqrt(9 - 1);
      expectSpan(
        cylinder.span(const Vec3(-10, 1, 2), Vec3.unitX),
        10 - half,
        10 + half,
      );
    });

    test('aslant: in through the side and out through an end', () {
      // From (−3, 0, 1) at 45° up: leaves through the top at z = 4.
      expectSpan(
        cylinder.span(const Vec3(-5, 0, -1), const Vec3(1, 0, 1)),
        2,
        5,
      );
    });

    test('beside it, above it, and level with it outside its ends: no '
        'stretch', () {
      expect(cylinder.span(const Vec3(3.1, 0, 0), Vec3.unitZ), isNull);
      expect(cylinder.span(const Vec3(-10, 0, 4.1), Vec3.unitX), isNull);
      expect(cylinder.span(const Vec3(-10, 3, 2), Vec3.unitX), isNull);
    });

    test('oblique: the sections slide with the rise', () {
      const leaning = CylinderShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        3,
        Vec3(4, 0, 4),
      );
      expect(leaning.height, 4);
      // At half height the section is centred at (2, 0, 2).
      expectSpan(leaning.span(const Vec3(-10, 0, 2), Vec3.unitX), 9, 15);
      expect(leaning.contains(const Vec3(4.9, 0, 2)), isTrue);
      expect(leaning.contains(const Vec3(-1.1, 0, 2)), isFalse);
      // Straight up from the base's centre it leaves through the side.
      expectSpan(leaning.span(Vec3.zero, Vec3.unitZ), 0, 3);
    });
  });

  group('a cone', () {
    test('along its axis: from the base to the apex', () {
      expectSpan(cone.span(const Vec3(0, 0, -5), Vec3.unitZ), 5, 9);
    });

    test('across it: the section shrinks with height', () {
      expectSpan(cone.span(const Vec3(-10, 0, 0), Vec3.unitX), 7, 13);
      expectSpan(cone.span(const Vec3(-10, 0, 2), Vec3.unitX), 8.5, 11.5);
      expect(cone.span(const Vec3(-10, 0, 4), Vec3.unitX), isNull);
      expect(cone.span(const Vec3(-10, 0, 4.5), Vec3.unitX), isNull);
    });

    test('straight up off the axis: out through the side', () {
      // At distance 1.5 from the axis the side is at half height.
      expectSpan(cone.span(const Vec3(1.5, 0, -1), Vec3.unitZ), 1, 3);
    });

    test('along a generator from outside: only touching, no stretch', () {
      // The line through the apex along the side, extended.
      expect(
        cone.span(const Vec3(3, 0, 0), const Vec3(-3, 0, 4)),
        anyOf(isNull, predicate<(double, double)?>((s) => s!.$2 - s.$1 < 1e-6)),
      );
    });

    test('a line that would meet the other nappe does not', () {
      // Above the apex the cone's mirror image opens; nothing of the
      // solid is there.
      expect(cone.span(const Vec3(-10, 0, 6), Vec3.unitX), isNull);
      // Down through the apex region from above, off the axis, into
      // the solid: enters through the side, leaves through the base.
      expectSpan(cone.span(const Vec3(1.5, 0, 10), -Vec3.unitZ), 8, 10);
    });

    test('apex below the base plane: the same cone, upside down', () {
      const down = ConeShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        3,
        Vec3(0, 0, -4),
      );
      expect(down.height, -4);
      expectSpan(down.span(const Vec3(0, 0, -10), Vec3.unitZ), 6, 10);
      expect(down.contains(const Vec3(0, 0, -2)), isTrue);
      expect(down.contains(const Vec3(0, 0, 2)), isFalse);
    });
  });

  test('a flat cone and a flat cylinder have no inside', () {
    const flatCone = ConeShape(
      Vec3.zero,
      Vec3.unitX,
      Vec3.unitY,
      3,
      Vec3(1, 0, 0),
    );
    const flatCylinder = CylinderShape(
      Vec3.zero,
      Vec3.unitX,
      Vec3.unitY,
      3,
      Vec3.zero,
    );
    expect(flatCone.height, 0);
    expect(flatCone.span(const Vec3(0, 0, -1), Vec3.unitZ), isNull);
    expect(flatCylinder.span(const Vec3(0, 0, -1), Vec3.unitZ), isNull);
    expect(flatCone.contains(Vec3.zero), isFalse);
  });

  test('the rim, the far point and the normal', () {
    expect(cone.rim(0), const Vec3(3, 0, 0));
    expect(cone.rim(math.pi / 2).y, closeTo(3, 1e-12));
    expect(cone.apex, const Vec3(0, 0, 4));
    expect(cylinder.far, const Vec3(0, 0, 4));
    expect(cone.normal, Vec3.unitZ);
  });

  test('equal by value, and a cone is not a cylinder', () {
    expect(
      cone,
      const ConeShape(Vec3.zero, Vec3.unitX, Vec3.unitY, 3, Vec3(0, 0, 4)),
    );
    expect(cone == (cylinder as RoundShape), isFalse);
    expect(
      cylinder.hashCode,
      const CylinderShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        3,
        Vec3(0, 0, 4),
      ).hashCode,
    );
  });

  test('random lines through random solids: the ends of the stretch are '
      'on the surface, its middle inside, and just past them outside', () {
    final random = math.Random(12);
    double next(double scale) => (random.nextDouble() * 2 - 1) * scale;
    var met = 0;
    var missed = 0;
    for (var n = 0; n < 3000; n++) {
      // A frame in a random plane.
      final normal = Vec3(next(1), next(1), next(1)).normalizedOrNull;
      final seed = Vec3(next(1), next(1), next(1));
      final u = normal == null
          ? null
          : (seed - normal * seed.dot(normal)).normalizedOrNull;
      if (normal == null || u == null) {
        continue;
      }
      final v = normal.cross(u);
      final centre = Vec3(next(50), next(50), next(50));
      final radius = 1 + random.nextDouble() * 30;
      final rise = normal * next(60) + u * next(40) + v * next(40);
      final shape = switch (n % 3) {
        0 => ConeShape(centre, u, v, radius, rise),
        1 => CylinderShape(centre, u, v, radius, rise),
        _ => SphereShape(centre, radius),
      };
      final origin = centre + Vec3(next(60), next(60), next(60));
      // Two lines in three are aimed at the solid's neighbourhood, so
      // that hits and misses are both common.
      final target =
          centre +
          rise * random.nextDouble() +
          Vec3(next(radius), next(radius), next(radius));
      final direction =
          (n % 5 < 3 ? target - origin : Vec3(next(1), next(1), next(1)))
              .normalizedOrNull;
      if (direction == null) {
        continue;
      }
      final span = shape.span(origin, direction);
      if (span == null) {
        missed++;
        // Then no point of the line is well inside.
        for (var i = -40; i <= 40; i++) {
          final p = origin + direction * (i * 5.0);
          if (shape.contains(p)) {
            // Only within rounding of the surface.
            final nudged = [
              for (final d in [Vec3.unitX, Vec3.unitY, Vec3.unitZ])
                for (final sign in [-1.0, 1.0]) p + d * (sign * 1e-6),
            ];
            expect(
              nudged.any((q) => !shape.contains(q)),
              isTrue,
              reason: 'case $n',
            );
          }
        }
        continue;
      }
      met++;
      expect(span.$2, greaterThan(span.$1));
      final length = span.$2 - span.$1;
      final step = math.min(1e-6 * (1 + length), length / 4);
      expect(
        shape.contains(origin + direction * ((span.$1 + span.$2) / 2)),
        isTrue,
        reason: 'case $n: the middle',
      );
      expect(
        shape.contains(origin + direction * (span.$1 + step)),
        isTrue,
        reason: 'case $n: just in',
      );
      expect(
        shape.contains(origin + direction * (span.$2 - step)),
        isTrue,
        reason: 'case $n: just before out',
      );
      expect(
        shape.contains(origin + direction * (span.$1 - step)),
        isFalse,
        reason: 'case $n: just before in',
      );
      expect(
        shape.contains(origin + direction * (span.$2 + step)),
        isFalse,
        reason: 'case $n: just out',
      );
    }
    expect(met, greaterThan(500));
    expect(missed, greaterThan(500));
  });

  group('meetLine', () {
    test('through the side twice, the side and an end, both ends', () {
      expectSpan(cylinder.meetLine(const Vec3(-10, 0, 2), Vec3.unitX), 7, 13);
      expectSpan(cone.meetLine(const Vec3(-10, 0, 2), Vec3.unitX), 8.5, 11.5);
      expectSpan(cone.meetLine(const Vec3(1.5, 0, -1), Vec3.unitZ), 1, 3);
      expectSpan(cylinder.meetLine(const Vec3(2, 1, 10), -Vec3.unitZ), 6, 10);
      // In through the base at x = 1, out through the side at x = 3.
      expectSpan(
        cylinder.meetLine(const Vec3(0, 0, -1), const Vec3(1, 0, 1)),
        1,
        3,
      );
    });

    test('the parameter is the direction\'s own, of any length', () {
      expectSpan(
        cylinder.meetLine(const Vec3(-10, 0, 2), const Vec3(2, 0, 0)),
        3.5,
        6.5,
      );
      expect(cylinder.meetLine(Vec3.zero, Vec3.zero), isNull);
    });

    test('along a line of the side: from the rim to the far end', () {
      expectSpan(
        cone.meetLine(const Vec3(3, 0, 0), const Vec3(-3, 0, 4)),
        0,
        1,
      );
      expectSpan(cylinder.meetLine(const Vec3(3, 0, -1), Vec3.unitZ), 1, 5);
    });

    test('across an end: from rim to rim', () {
      expectSpan(cone.meetLine(const Vec3(-10, 0, 0), Vec3.unitX), 7, 13);
      expectSpan(cylinder.meetLine(const Vec3(-10, 0, 4), Vec3.unitX), 7, 13);
    });

    test('through the apex: into the cone from it, or no meet', () {
      expectSpan(cone.meetLine(const Vec3(0, 0, -5), Vec3.unitZ), 5, 9);
      expectSpan(
        cone.meetLine(const Vec3(0, 0, 4), const Vec3(1, 0, -4)),
        0,
        1,
      );
      expect(cone.meetLine(const Vec3(0, 0, 4), Vec3.unitX), isNull);
      expect(cone.meetLine(const Vec3(0, 0, 4), const Vec3(4, 0, -4)), isNull);
    });

    test('a line that only touches, or misses, has no meet', () {
      // The side of the cylinder, the rims, and past the ends.
      expect(cylinder.meetLine(const Vec3(-10, 3, 2), Vec3.unitX), isNull);
      expect(cylinder.meetLine(const Vec3(-10, 3, 0), Vec3.unitX), isNull);
      expect(
        cylinder.meetLine(const Vec3(3, 0, 0), const Vec3(1, 0, 1)),
        isNull,
      );
      expect(cone.meetLine(const Vec3(3, 0, 0), Vec3.unitY), isNull);
      expect(cylinder.meetLine(const Vec3(-10, 0, 4.1), Vec3.unitX), isNull);
      // The cone's mirror image above the apex is not the solid.
      expect(cone.meetLine(const Vec3(-10, 0, 6), Vec3.unitX), isNull);
      // Beside a line of the side and parallel to it, in the plane that
      // touches the cone along it.
      expect(cone.meetLine(const Vec3(3, 1, 0), const Vec3(-3, 0, 4)), isNull);
    });

    test('a flat solid has none', () {
      const flat = ConeShape(
        Vec3.zero,
        Vec3.unitX,
        Vec3.unitY,
        3,
        Vec3(1, 0, 0),
      );
      expect(flat.meetLine(const Vec3(0, 0, -1), Vec3.unitZ), isNull);
    });

    test('a parameter origin 1e6 away costs no more than its own digits', () {
      final direction = const Vec3(1, 2, 2) / 3;
      const through = Vec3(0.5, -0.5, 1);
      for (final shape in <DiscSolidShape>[cone, cylinder]) {
        final (a, b) = shape.meetLine(through, direction)!;
        final origin = through - direction * 1e6;
        final (from, to) = shape.meetLine(origin, direction)!;
        expect(from - 1e6, closeTo(a, 1e-8));
        expect(to - 1e6, closeTo(b, 1e-8));
      }
    });

    final random = math.Random(15);
    double next(double scale) => (random.nextDouble() * 2 - 1) * scale;

    /// A solid of a random size, lean and plane, never nearly flat.
    DiscSolidShape solid(bool tapers) {
      while (true) {
        final n = Vec3(next(1), next(1), next(1)).normalizedOrNull;
        final u = n?.cross(Vec3(next(1), next(1), next(1))).normalizedOrNull;
        if (n == null || u == null) {
          continue;
        }
        final v = n.cross(u);
        final centre = Vec3(next(50), next(50), next(50));
        final radius = 1 + random.nextDouble() * 30;
        final up =
            (5 + random.nextDouble() * 60) * (random.nextBool() ? 1 : -1);
        final rise = n * up + u * next(40) + v * next(40);
        return tapers
            ? ConeShape(centre, u, v, radius, rise)
            : CylinderShape(centre, u, v, radius, rise);
      }
    }

    test('agrees with span on random lines', () {
      var met = 0;
      var missed = 0;
      for (var i = 0; i < 20000; i++) {
        final shape = solid(i.isEven);
        final origin = shape.centre + Vec3(next(90), next(90), next(90));
        final aim =
            shape.centre +
            shape.rise * random.nextDouble() +
            Vec3(next(1), next(1), next(1)) * (1.5 * shape.radius);
        final direction = (aim - origin).normalizedOrNull!;
        final span = shape.span(origin, direction);
        final meets = shape.meetLine(origin, direction);
        expect(meets == null, span == null, reason: '$i: $shape');
        if (span == null || meets == null) {
          missed++;
          continue;
        }
        met++;
        // A graze multiplies rounding by the inverse of its length.
        final near = 1e-9 / math.min(1, span.$2 - span.$1);
        expect(meets.$1, closeTo(span.$1, near), reason: '$i: $shape');
        expect(meets.$2, closeTo(span.$2, near), reason: '$i: $shape');
      }
      expect(met, greaterThan(4000));
      expect(missed, greaterThan(4000));
    });

    test('a line of the side, of any solid, from any origin on it', () {
      for (var i = 0; i < 4000; i++) {
        final shape = solid(i.isEven);
        final foot = shape.rim(next(math.pi));
        final top = i.isEven ? shape.far : foot + shape.rise;
        final length = top.distanceTo(foot);
        final direction = (top - foot) / length;
        final back = i % 3 == 0 ? 0.0 : next(i % 3 == 1 ? 100 : 1e6);
        final meets = shape.meetLine(foot - direction * back, direction);
        expect(meets, isNotNull, reason: '$i: $shape');
        expect(meets!.$1 - back, closeTo(0, 1e-7), reason: '$i: $shape');
        expect(meets.$2 - back, closeTo(length, 1e-7), reason: '$i: $shape');
      }
    });

    test('a line across an end, of any solid', () {
      for (var i = 0; i < 4000; i++) {
        final shape = solid(i % 4 == 0);
        final up = i % 4 == 1 ? shape.rise : Vec3.zero;
        final a = shape.rim(next(math.pi)) + up;
        final b = shape.rim(next(math.pi)) + up;
        final length = a.distanceTo(b);
        if (length < 0.1) {
          continue;
        }
        final direction = (b - a) / length;
        final back = next(100);
        final meets = shape.meetLine(a - direction * back, direction);
        expect(meets, isNotNull, reason: '$i: $shape');
        expect(meets!.$1 - back, closeTo(0, 1e-7), reason: '$i: $shape');
        expect(meets.$2 - back, closeTo(length, 1e-7), reason: '$i: $shape');
      }
    });

    test('a millionth off is not on: beside the side, past an end, beside '
        'the apex', () {
      // In by a millionth: the whole length. Out by it: nothing.
      const off = 1e-6;
      expectSpan(
        cylinder.meetLine(const Vec3(3 - off, 0, -1), Vec3.unitZ),
        1,
        5,
      );
      expect(cylinder.meetLine(const Vec3(3 + off, 0, -1), Vec3.unitZ), isNull);
      expect(
        cylinder.meetLine(const Vec3(-10, 0, 4 + off), Vec3.unitX),
        isNull,
      );
      expect(cylinder.meetLine(const Vec3(-10, 0, -off), Vec3.unitX), isNull);
      // Straight down beside the apex, the line comes in where the side
      // is that far from the axis: 4/3 of it under the apex.
      final (from, to) = cone.meetLine(const Vec3(off, 0, 10), -Vec3.unitZ)!;
      expect(from, closeTo(6 + off * 4 / 3, 1e-13));
      expect(from, isNot(6));
      expect(to, closeTo(10, 1e-13));
      // Level, a millionth under the apex: a chord of 3/2 of it.
      final (a, b) = cone.meetLine(const Vec3(-10, 0, 4 - off), Vec3.unitX)!;
      expect(b - a, closeTo(1.5 * off, 1e-13));
    });
  });
}
