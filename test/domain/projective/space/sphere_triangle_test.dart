// Intent 031, stage B: the triangle on a sphere as a kernel value.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/sphere_triangle.dart';

void main() {
  SphereTriangle triangle(
    Vec3 a,
    Vec3 b,
    Vec3 c, {
    Vec3 centre = Vec3.zero,
    double radius = 1,
  }) => SphereTriangle.of(centre: centre, radius: radius, a: a, b: b, c: c)!;

  Vec3 randomUnit(math.Random random) {
    while (true) {
      final v = Vec3(
        random.nextDouble() * 2 - 1,
        random.nextDouble() * 2 - 1,
        random.nextDouble() * 2 - 1,
      );
      if (v.norm > 0.1 && v.norm <= 1) {
        return v / v.norm;
      }
    }
  }

  /// Rodrigues: [v] turned about the unit [axis] by [angle].
  Vec3 turned(Vec3 v, Vec3 axis, double angle) =>
      v * math.cos(angle) +
      axis.cross(v) * math.sin(angle) +
      axis * (axis.dot(v) * (1 - math.cos(angle)));

  /// The area of a region given by points along its edge, as a fan of
  /// triangles from its first point.
  double fanArea(List<Vec3> edge, Vec3 centre, double radius) {
    var sum = 0.0;
    final first = edge.first - centre;
    for (var i = 1; i + 1 < edge.length; i++) {
      final piece = SphereTriangle.of(
        centre: centre,
        radius: radius,
        a: first,
        b: edge[i] - centre,
        c: edge[i + 1] - centre,
      );
      sum += piece?.area ?? 0;
    }
    return sum;
  }

  test('the octant: an excess of a quarter turn, three right angles, an '
      'eighth of the sphere', () {
    final t = triangle(Vec3.unitX, Vec3.unitY, Vec3.unitZ, radius: 3);
    expect(t.excess, closeTo(math.pi / 2, 1e-15));
    expect(t.area, closeTo(4 * math.pi * 9 / 8, 1e-13));
    for (var i = 0; i < 3; i++) {
      expect(t.angleAt(i), closeTo(math.pi / 2, 1e-15));
    }
  });

  test('the corners are read as directions: any lengths give the same '
      'triangle', () {
    final t = triangle(
      const Vec3(5, 0, 0),
      const Vec3(0, 0.1, 0),
      const Vec3(0, 0, 70),
    );
    expect(t.a, Vec3.unitX);
    expect(t.excess, closeTo(math.pi / 2, 1e-15));
  });

  test('the excess is the three angles less a half turn, and does not '
      'change with a turn of the sphere or the order of the corners', () {
    final random = math.Random(31);
    for (var i = 0; i < 500; i++) {
      final a = randomUnit(random);
      final b = randomUnit(random);
      final c = randomUnit(random);
      final t = triangle(a, b, c);
      final angles = t.angleAt(0) + t.angleAt(1) + t.angleAt(2);
      expect(t.excess, closeTo(angles - math.pi, 1e-9), reason: '$a $b $c');
      expect(t.excess, inExclusiveRange(0, 2 * math.pi));
      final axis = randomUnit(random);
      final angle = random.nextDouble() * 7;
      final moved = triangle(
        turned(a, axis, angle),
        turned(b, axis, angle),
        turned(c, axis, angle),
      );
      expect(moved.excess, closeTo(t.excess, 1e-9));
      for (final other in [
        triangle(b, c, a),
        triangle(c, a, b),
        triangle(a, c, b),
        triangle(c, b, a),
      ]) {
        expect(other.excess, closeTo(t.excess, 1e-12));
      }
      expect(triangle(a, c, b).angleAt(0), closeTo(t.angleAt(0), 1e-12));
      expect(triangle(b, c, a).angleAt(2), closeTo(t.angleAt(0), 1e-12));
    }
  });

  test('a thin triangle has the flat triangle\'s area to its digits', () {
    const size = 1e-8;
    final a = Vec3.unitZ;
    final b = const Vec3(3 * size, 0, 1);
    final c = const Vec3(0, 4 * size, 1);
    final t = triangle(a, b, c, radius: 2);
    // A right triangle with legs 3e-8 and 4e-8 on the unit sphere, times
    // the squared radius.
    const flat = 0.5 * 3 * size * 4 * size * 4;
    expect((t.area - flat).abs() / flat, lessThan(1e-12));
    expect(t.angleAt(0), closeTo(math.pi / 2, 1e-12));
  });

  test('three corners near one great circle: a sliver on one side, nearly '
      'a half sphere on the other, and nothing exactly on it', () {
    const lift = 1e-9;
    final sliver = triangle(Vec3.unitX, Vec3.unitY, Vec3(1, 1, lift));
    expect(sliver.excess, inExclusiveRange(0, 1e-8));
    // The three a third of the way round from each other, lifted a
    // little: the cap above them.
    Vec3 at(double angle) => Vec3(math.cos(angle), math.sin(angle), lift);
    final half = triangle(at(0), at(2 * math.pi / 3), at(4 * math.pi / 3));
    expect(half.excess, closeTo(2 * math.pi, 1e-7));
    expect(half.excess, lessThan(2 * math.pi));
    expect(half.contains(Vec3.unitZ), isTrue);
    expect(half.contains(-Vec3.unitZ), isFalse);

    for (final onOne in [
      [Vec3.unitX, Vec3.unitY, const Vec3(-1, 0, 0)],
      [Vec3.unitX, Vec3.unitY, const Vec3(1, 1, 0)],
      [Vec3.unitX, Vec3.unitX, Vec3.unitY],
      [Vec3.unitX, const Vec3(-1, 0, 0), Vec3.unitY],
    ]) {
      expect(
        SphereTriangle.of(
          centre: Vec3.zero,
          radius: 1,
          a: onOne[0],
          b: onOne[1],
          c: onOne[2],
        ),
        isNull,
      );
    }
  });

  test('a corner at the centre or a radius that is none gives nothing', () {
    SphereTriangle? of(Vec3 a, double radius) => SphereTriangle.of(
      centre: Vec3.zero,
      radius: radius,
      a: a,
      b: Vec3.unitY,
      c: Vec3.unitZ,
    );
    expect(of(Vec3.zero, 1), isNull);
    expect(of(Vec3.unitX, 0), isNull);
    expect(of(Vec3.unitX, -1), isNull);
    expect(of(Vec3.unitX, double.nan), isNull);
    expect(of(Vec3.unitX, double.infinity), isNull);
  });

  test('inside: the middle is in and the place opposite it is out; the '
      'corners and the sides are in', () {
    final random = math.Random(7);
    for (var i = 0; i < 300; i++) {
      final a = randomUnit(random);
      final b = randomUnit(random);
      final c = randomUnit(random);
      final t = triangle(a, b, c);
      final middle = a + b + c;
      expect(t.contains(middle), isTrue);
      expect(t.contains(-middle), isFalse);
      expect(t.contains(a * 0.98 + middle * 0.02), isTrue);
      expect(t.contains(-a), isFalse);
      // Just past a side, going out from the middle.
      final past = (a + b) * 1.02 - c * 0.02;
      expect(t.contains(past), isFalse, reason: '$a $b $c');
      expect(t.nearestCorner(a * 50 + middle), 0);
      expect(t.nearestCorner(c * 50 + b), 2);
    }
  });

  test('the part that faces a viewer and the part that faces away have '
      'the triangle\'s area between them, and their edges are on the '
      'sphere', () {
    final random = math.Random(5);
    const centre = Vec3(4, -2, 9);
    const radius = 2.5;
    var wholly = 0;
    var split = 0;
    for (var i = 0; i < 400; i++) {
      final a = randomUnit(random);
      final b = randomUnit(random);
      final c = randomUnit(random);
      final t = triangle(a, b, c, centre: centre, radius: radius);
      final views = [
        Vec3.unitX,
        Vec3.unitY,
        Vec3.unitZ,
        randomUnit(random) * 3,
      ];
      for (final view in views) {
        final near = t.partFacing(view);
        final far = t.partFacing(-view);
        for (final point in near) {
          expect(point.distanceTo(centre), closeTo(radius, 1e-12));
          expect((point - centre).dot(view), greaterThan(-1e-9));
        }
        for (final point in far) {
          expect(point.distanceTo(centre), closeTo(radius, 1e-12));
          expect((point - centre).dot(view), lessThan(1e-9));
        }
        final sides = [a.dot(view), b.dot(view), c.dot(view)];
        if (sides.every((s) => s > 0)) {
          expect(far, isEmpty);
          wholly++;
        } else if (sides.every((s) => s < 0)) {
          expect(near, isEmpty);
          wholly++;
        } else {
          split++;
        }
        final sum =
            (near.isEmpty ? 0.0 : fanArea(near, centre, radius)) +
            (far.isEmpty ? 0.0 : fanArea(far, centre, radius));
        expect(
          sum,
          closeTo(t.area, 1e-7 * radius * radius),
          reason: '$a $b $c from $view',
        );
      }
    }
    expect(wholly, greaterThan(100));
    expect(split, greaterThan(100));
  });

  test('the edge of a part is close set: no chord is longer than the step '
      'asks', () {
    final t = triangle(Vec3.unitX, Vec3.unitY, Vec3.unitZ, radius: 100);
    final edge = t.partFacing(const Vec3(1, 1, 1), step: 0.05);
    expect(edge.length, greaterThan(3 * (math.pi / 2 / 0.05).floor()));
    for (var i = 0; i < edge.length; i++) {
      final next = edge[(i + 1) % edge.length];
      expect(edge[i].distanceTo(next), lessThanOrEqualTo(100 * 0.05));
    }
    expect(t.partFacing(Vec3.zero), isEmpty);
    expect(t.partFacing(const Vec3(-1, -1, -1)), isEmpty);
  });
}
