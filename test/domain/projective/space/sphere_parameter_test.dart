// Intent 022: where a point is on a sphere, and where a pointer is on one.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/space/sphere3.dart';
import 'package:regula/domain/projective/space/sphere_parameter.dart';

/// The harness's directions: three in ten by a pole, three in ten by the
/// level circle where the two pictures meet, the rest anywhere.
Vec3 direction(math.Random random) {
  final kind = random.nextDouble();
  final sign = random.nextBool() ? 1.0 : -1.0;
  final double z;
  if (kind < 0.3) {
    z = sign * (1 - math.pow(10, -17 + 16 * random.nextDouble()));
  } else if (kind < 0.6) {
    z = sign * math.pow(10, -300 + 299 * random.nextDouble());
  } else {
    z = 2 * random.nextDouble() - 1;
  }
  final angle = 2 * math.pi * random.nextDouble();
  final s = math.sqrt(math.max(0, 1 - z * z));
  return Vec3(s * math.cos(angle), s * math.sin(angle), z).normalizedOrNull!;
}

void main() {
  group('SphereParameter', () {
    test('the six directions of the axes', () {
      expect(SphereParameter(Complex.zero, 0).direction, const Vec3(0, 0, -1));
      expect(SphereParameter(Complex.zero, 1).direction, const Vec3(0, 0, 1));
      expect(SphereParameter(Complex.one, 0).direction, const Vec3(1, 0, 0));
      expect(SphereParameter(Complex.one, 1).direction, const Vec3(1, 0, 0));
      expect(SphereParameter(Complex.i, 0).direction, const Vec3(0, 1, 0));
      expect(SphereParameter(Complex.i, 1).direction, const Vec3(0, -1, 0));
    });

    test('a direction is read inside the unit disc, to rounding, level '
        'counting as down', () {
      final random = math.Random(1);
      for (var i = 0; i < 200000; i++) {
        final d = direction(random);
        final p = SphereParameter.ofDirection(d)!;
        expect(p.pole, d.z <= 0 ? 0 : 1);
        expect(p.u.re * p.u.re + p.u.im * p.u.im, lessThanOrEqualTo(1 + 1e-15));
      }
      expect(SphereParameter.ofDirection(Vec3.unitX)!.pole, 0);
    });

    test('the harness: a direction comes back, and is a unit, to '
        'rounding', () {
      final random = math.Random(2);
      var offUnit = 0.0;
      var oneTrip = 0.0;
      var twoTrips = 0.0;
      for (var i = 0; i < 200000; i++) {
        final d = direction(random);
        final back = SphereParameter.ofDirection(d)!.direction;
        final again = SphereParameter.ofDirection(back)!.direction;
        offUnit = math.max(offUnit, (back.norm - 1).abs());
        oneTrip = math.max(oneTrip, d.distanceTo(back));
        twoTrips = math.max(twoTrips, back.distanceTo(again));
      }
      expect(offUnit, lessThan(1e-15));
      expect(oneTrip, lessThan(1e-15));
      expect(twoTrips, lessThan(1e-15));
    });

    test('a vector that is no unit is read as the unit along it', () {
      final p = SphereParameter.ofDirection(const Vec3(3, 0, -4))!;
      expect(p.direction.distanceTo(const Vec3(0.6, 0, -0.8)), lessThan(1e-15));
    });

    test('no direction has no parameter', () {
      expect(SphereParameter.ofDirection(Vec3.zero), isNull);
      expect(SphereParameter.ofDirection(const Vec3(double.nan, 0, 1)), isNull);
      expect(
        SphereParameter.ofDirection(const Vec3(double.infinity, 0, 1)),
        isNull,
      );
    });

    test('outside the unit disc it names what its reciprocal names from '
        'the other pole', () {
      final random = math.Random(3);
      for (var i = 0; i < 2000; i++) {
        final u = Complex.polar(
          1 + 5 * random.nextDouble(),
          2 * math.pi * random.nextDouble(),
        );
        for (final pole in [0, 1]) {
          final far = SphereParameter(u, pole).direction;
          final near = SphereParameter(Complex.one / u, 1 - pole).direction;
          expect(far.distanceTo(near), lessThan(1e-15));
        }
      }
    });

    test('a number too large to square is still a point: the pole', () {
      final d = SphereParameter(const Complex(1e200, -3e250), 0).direction;
      expect(d.distanceTo(const Vec3(0, 0, 1)), lessThan(1e-200));
      final e = SphereParameter(const Complex(1e-200, 3e-250), 1).direction;
      expect(e.distanceTo(const Vec3(0, 0, 1)), lessThan(1e-199));
    });

    test('a value that is no point is refused', () {
      expect(() => SphereParameter(Complex.zero, 2), throwsArgumentError);
      expect(
        () => SphereParameter(const Complex(double.nan), 0),
        throwsArgumentError,
      );
      expect(
        () => SphereParameter(const Complex(0, double.infinity), 1),
        throwsArgumentError,
      );
    });

    test('equal is equal to the bit', () {
      final a = SphereParameter(const Complex(0.25, -0.5), 1);
      expect(a, SphereParameter(const Complex(0.25, -0.5), 1));
      expect(a, isNot(SphereParameter(const Complex(0.25, -0.5), 0)));
      expect(
        a,
        isNot(SphereParameter(const Complex(0.25000000000000006, -0.5), 1)),
      );
    });

    test('no place is a bad one: a step of the hand moves the number by '
        'between half of it and all of it', () {
      final random = math.Random(4);
      for (var i = 0; i < 20000; i++) {
        final d = direction(random);
        // A step along the surface, across d.
        final side = d.cross(direction(random)).normalizedOrNull;
        if (side == null) {
          continue;
        }
        const step = 1e-6;
        final moved = (d + side * step).normalizedOrNull!;
        final from = SphereParameter.ofDirection(d)!;
        final to = SphereParameter.ofDirection(moved)!;
        if (from.pole != to.pole) {
          continue;
        }
        final du = math.sqrt(
          math.pow(to.u.re - from.u.re, 2) + math.pow(to.u.im - from.u.im, 2),
        );
        expect(du / step, inInclusiveRange(0.49, 1.01));
      }
    });
  });

  group('Sphere3.pointUnder', () {
    final random = math.Random(5);
    Vec3 anywhere(double scale) => Vec3(
      (2 * random.nextDouble() - 1) * scale,
      (2 * random.nextDouble() - 1) * scale,
      (2 * random.nextDouble() - 1) * scale,
    );

    test('it is on the sphere, and on the pointer while the pointer is '
        'over the sphere', () {
      for (final offset in [0.0, 100.0, 1e6]) {
        for (var i = 0; i < 2000; i++) {
          final centre = anywhere(10) + Vec3(offset, -offset, offset);
          final radius = 0.1 + 10 * random.nextDouble();
          final sphere = Sphere3(centre, radius * radius);
          final view = direction(random);
          final origin = centre + anywhere(radius);
          for (final near in [true, false]) {
            final at = sphere.pointUnder(origin, view, near: near)!;
            expect(
              (at.distanceTo(centre) - radius).abs(),
              lessThan(1e-12 * (radius + offset + 1)),
            );
            final off = at - origin;
            final across = off - view * off.dot(view);
            final from = origin - centre;
            final miss = (from - view * from.dot(view)).norm;
            if (miss <= radius) {
              expect(across.norm, lessThan(1e-9 * (radius + offset + 1)));
              final side = (at - centre).dot(view);
              expect(near ? side : -side, greaterThanOrEqualTo(0));
            }
          }
        }
      }
    });

    test('near and far are mirror images in the plane through the centre '
        'across the view', () {
      const sphere = Sphere3(Vec3(1, 2, 3), 25);
      final view = const Vec3(1, 2, -2) / 3;
      final origin = const Vec3(2, 4, 40);
      final near = sphere.pointUnder(origin, view, near: true)! - sphere.centre;
      final far = sphere.pointUnder(origin, view, near: false)! - sphere.centre;
      expect(
        (near - view * (2 * near.dot(view))).distanceTo(far),
        lessThan(1e-12),
      );
    });

    test('off the sphere it is the point of the outline nearest the '
        'pointer', () {
      const sphere = Sphere3(Vec3(0, 0, 10), 4);
      const view = Vec3.unitZ;
      final at = sphere.pointUnder(const Vec3(30, 40, -7), view, near: true)!;
      expect(at.distanceTo(const Vec3(1.2, 1.6, 10)), lessThan(1e-12));
      expect(sphere.pointUnder(const Vec3(30, 40, -7), view, near: false), at);
    });

    test('it does not jump across the outline, from either side', () {
      const sphere = Sphere3(Vec3(5, -3, 2), 9);
      final view = const Vec3(2, -1, 2) / 3;
      final across = view.cross(Vec3.unitX).normalizedOrNull!;
      for (final near in [true, false]) {
        Vec3 at(double reach) => sphere.pointUnder(
          sphere.centre + across * reach,
          view,
          near: near,
        )!;
        for (final step in [1e-3, 1e-6, 1e-9]) {
          // On the surface a step across the outline is the square root
          // of that step on screen: a sphere seen edge-on.
          expect(
            at(3 - step).distanceTo(at(3 + step)),
            lessThan(4 * math.sqrt(step)),
          );
        }
        expect(at(3).distanceTo(sphere.centre + across * 3), lessThan(1e-7));
      }
    });

    test('a view along each axis', () {
      const sphere = Sphere3(Vec3(1, 1, 1), 1);
      for (final view in [Vec3.unitX, Vec3.unitY, Vec3.unitZ]) {
        final near = sphere.pointUnder(sphere.centre, view, near: true)!;
        final far = sphere.pointUnder(sphere.centre, view, near: false)!;
        expect(near, sphere.centre + view);
        expect(far, sphere.centre - view);
      }
    });

    test('a sphere of radius a million, a million from the origin', () {
      final sphere = Sphere3(const Vec3(1e6, 1e6, 0), 1e12);
      final view = const Vec3(0, 0, 1);
      final at = sphere.pointUnder(
        const Vec3(1e6 + 3, 1e6 - 4, 0),
        view,
        near: true,
      )!;
      expect(at.x, 1e6 + 3);
      expect(at.y, 1e6 - 4);
      expect(at.z, closeTo(math.sqrt(1e12 - 25), 1e-3));
    });

    test('a sphere of no radius has no point', () {
      expect(
        const Sphere3(
          Vec3.zero,
          0,
        ).pointUnder(Vec3.unitX, Vec3.unitZ, near: true),
        isNull,
      );
    });
  });
}
