// Intent 019, stage C: when the corners of a solid are on one sphere, and
// when its faces touch one. The families are the harness's
// (`intent/019-more-spheres/harness`), built with the operations the app
// builds solids with, near the origin and far from it.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/sphere3.dart';

typedef Solid = ({List<Vec3> vertices, List<List<int>> loops});

/// A place and three axes, square to one another.
class Placed {
  Placed(math.Random random, double off)
    : origin = Vec3(
        (random.nextDouble() * 2 - 1) * off,
        (random.nextDouble() * 2 - 1) * off,
        (random.nextDouble() * 2 - 1) * off,
      ) {
    n = _direction(random);
    final w = _direction(random);
    u = (w - n * w.dot(n)).normalizedOrNull!;
    v = n.cross(u);
  }

  /// The axes of the coordinates themselves.
  Placed.plain()
    : origin = Vec3.zero,
      u = Vec3.unitX,
      v = Vec3.unitY,
      n = Vec3.unitZ;

  final Vec3 origin;
  late final Vec3 u;
  late final Vec3 v;
  late final Vec3 n;

  Vec3 at(double x, double y, [double h = 0]) => origin + u * x + v * y + n * h;

  static Vec3 _direction(math.Random random) {
    while (true) {
      final d = Vec3(
        random.nextDouble() * 2 - 1,
        random.nextDouble() * 2 - 1,
        random.nextDouble() * 2 - 1,
      );
      if (d.norm > 0.1 && d.norm < 1) {
        return d / d.norm;
      }
    }
  }
}

Solid prism(List<Vec3> base, Vec3 top) {
  final n = base.length;
  final along = top - base.first;
  return (
    vertices: [...base, top, for (final b in base.skip(1)) b + along],
    loops: [
      [for (var i = 0; i < n; i++) i],
      [for (var i = 0; i < n; i++) n + i],
      for (var i = 0; i < n; i++) [i, (i + 1) % n, n + (i + 1) % n, n + i],
    ],
  );
}

Solid pyramid(List<Vec3> base, Vec3 apex) {
  final n = base.length;
  return (
    vertices: [...base, apex],
    loops: [
      [for (var i = 0; i < n; i++) i],
      for (var i = 0; i < n; i++) [i, (i + 1) % n, n],
    ],
  );
}

Solid box(Placed p, double a, double b, double h) =>
    prism([p.at(0, 0), p.at(a, 0), p.at(a, b), p.at(0, b)], p.at(0, 0, h));

/// [n] directions round a circle with no gap of nearly nothing and none of
/// nearly a half turn.
List<double> angles(math.Random random, int n) {
  while (true) {
    final t = [for (var i = 0; i < n; i++) random.nextDouble() * 2 * math.pi]
      ..sort();
    final gaps = [
      for (var i = 0; i < n; i++) (t[(i + 1) % n] - t[i]) % (2 * math.pi),
    ];
    if (gaps.reduce(math.min) > 0.05 && gaps.reduce(math.max) < 3) {
      return t;
    }
  }
}

List<Vec3> cyclic(math.Random random, Placed p, int n, double r) => [
  for (final t in angles(random, n)) p.at(r * math.cos(t), r * math.sin(t)),
];

/// A polygon whose sides touch the circle of radius [r].
List<Vec3> tangential(math.Random random, Placed p, int n, double r) {
  final t = angles(random, n);
  return [
    for (var i = 0; i < n; i++)
      () {
        final gap = (t[(i + 1) % n] - t[i]) % (2 * math.pi);
        final middle = t[i] + gap / 2;
        final far = r / math.cos(gap / 2);
        return p.at(far * math.cos(middle), far * math.sin(middle));
      }(),
  ];
}

Sphere3? outer(Solid solid) => Sphere3.throughPoints(solid.vertices);
Sphere3? inner(Solid solid) => Sphere3.insideFaces(solid.vertices, solid.loops);

void main() {
  const offsets = [0.0, 100.0, 1e6];

  group('the acceptance figures', () {
    test('a cube of side a: a√3⁄2 around it and a⁄2 inside', () {
      for (final a in [2.0, 120.0]) {
        final cube = box(Placed.plain(), a, a, a);
        final middle = Vec3(a / 2, a / 2, a / 2);
        expect(outer(cube)!.radius, closeTo(a * math.sqrt(3) / 2, 1e-12));
        expect(inner(cube)!.radius, closeTo(a / 2, 1e-12));
        expect(outer(cube)!.centre.distanceTo(middle), lessThan(1e-12));
        expect(inner(cube)!.centre.distanceTo(middle), lessThan(1e-12));
      }
    });

    test('a regular tetrahedron of edge a: a√6⁄4 and a√6⁄12, about one '
        'centre', () {
      const a = 120.0;
      final p = Placed.plain();
      final solid = pyramid([
        p.at(0, 0),
        p.at(a, 0),
        p.at(a / 2, a * math.sqrt(3) / 2),
      ], p.at(a / 2, a * math.sqrt(3) / 6, a * math.sqrt(2 / 3)));
      expect(outer(solid)!.radius, closeTo(a * math.sqrt(6) / 4, 1e-11));
      expect(inner(solid)!.radius, closeTo(a * math.sqrt(6) / 12, 1e-11));
      expect(
        outer(solid)!.centre.distanceTo(inner(solid)!.centre),
        lessThan(1e-11),
      );
    });
  });

  group('around', () {
    for (final off in offsets) {
      test('a solid on a cyclic base has one, however flat or tall, $off '
          'from the origin', () {
        final random = math.Random(19);
        for (final h in [1e-3, 1.0, 1e3]) {
          for (var i = 0; i < 200; i++) {
            final p = Placed(random, off);
            final r = 1 + 4 * random.nextDouble();
            final base = cyclic(random, p, 4 + random.nextInt(9), r);
            final solid = i.isEven
                ? prism(base, base.first + p.n * (h * r))
                : pyramid(
                    base,
                    p.at(
                      10 * random.nextDouble() - 5,
                      10 * random.nextDouble() - 5,
                      h * r,
                    ),
                  );
            expect(outer(solid), isNotNull, reason: '$h, $i');
          }
        }
      });
    }

    test('a flat pyramid at the origin, a millionth as high as wide', () {
      final random = math.Random(4);
      for (var i = 0; i < 300; i++) {
        final p = Placed(random, 0);
        final base = cyclic(random, p, 4 + random.nextInt(9), 3);
        expect(outer(pyramid(base, p.at(1, 2, 3e-6))), isNotNull);
      }
    });

    test('a corner moved by a billionth has none, but for the odd one '
        'moved along the sphere', () {
      final random = math.Random(5);
      var kept = 0;
      for (var i = 0; i < 500; i++) {
        final cube = box(Placed(random, 0), 4, 4, 4);
        final k = random.nextInt(8);
        final vertices = [...cube.vertices];
        vertices[k] = vertices[k] + Placed(random, 0).n * 4e-9;
        kept += Sphere3.throughPoints(vertices) == null ? 0 : 1;
      }
      expect(kept, lessThan(10));
    });

    test('a skew prism and a flat solid have none', () {
      final p = Placed.plain();
      final square = [p.at(0, 0), p.at(4, 0), p.at(4, 4), p.at(0, 4)];
      expect(outer(prism(square, p.at(1, 0, 4))), isNull);
      expect(outer(prism(square, p.at(0, 0))), isNull);
      expect(outer(pyramid(square, p.at(1, 1))), isNull);
      // Any tetrahedron that is not flat has one.
      expect(outer(pyramid(square.sublist(1), p.at(9, -7, 1e-6))), isNotNull);
    });
  });

  group('inside', () {
    for (final off in offsets) {
      test('cubes, prisms twice the inradius high and pyramids over the '
          'incentre have one, $off from the origin', () {
        final random = math.Random(20);
        for (var i = 0; i < 300; i++) {
          final p = Placed(random, off);
          final r = 1 + 4 * random.nextDouble();
          expect(inner(box(p, r, r, r))!.radius, closeTo(r / 2, 1e-8));
          final base = tangential(random, p, 3 + random.nextInt(8), r);
          final right = inner(prism(base, base.first + p.n * (2 * r)));
          expect(right, isNotNull, reason: 'prism $i');
          expect(right!.radius, closeTo(r, 1e-8));
          final h = r * math.pow(10, 4 * random.nextDouble() - 2);
          final pointed = inner(pyramid(base, p.at(0, 0, h.toDouble())));
          expect(pointed, isNotNull, reason: 'pyramid $i');
          // The section through the axis: r_in = r h ⁄ (r + √(r² + h²)).
          expect(
            pointed!.radius,
            closeTo(r * h / (r + math.sqrt(r * r + h * h)), 1e-8),
          );
        }
      });
    }

    test('any tetrahedron has one, that touches all four faces from '
        'inside', () {
      final random = math.Random(6);
      for (var i = 0; i < 500; i++) {
        final p = Placed(random, 10);
        double any() => 10 * random.nextDouble() - 5;
        final solid = pyramid([
          p.at(any(), any()),
          p.at(any(), any()),
          p.at(any(), any()),
        ], p.at(any(), any(), 0.1 + any().abs()));
        final sphere = inner(solid)!;
        for (var k = 0; k < 4; k++) {
          final loop = solid.loops[k];
          final [a, b, c] = [for (final j in loop) solid.vertices[j]];
          final n = (b - a).cross(c - a).normalizedOrNull!;
          final height = (sphere.centre - a).dot(n);
          final other = solid.vertices[[3, 2, 0, 1][k]];
          expect(height.abs(), closeTo(sphere.radius, 1e-8));
          expect(height * (other - a).dot(n), greaterThan(0));
        }
      }
    });

    test('a box a billionth off a cube has none', () {
      expect(inner(box(Placed.plain(), 3, 3, 3 * (1 + 1e-9))), isNull);
      expect(inner(box(Placed.plain(), 3, 3, 3)), isNotNull);
    });

    test('a solid with a dent has none, though spheres touch the planes of '
        'its faces', () {
      final p = Placed.plain();
      // An L of two unit squares by one, a unit high.
      final l = [
        for (final (x, y) in const [
          (0.0, 0.0),
          (2.0, 0.0),
          (2.0, 1.0),
          (1.0, 1.0),
          (1.0, 2.0),
          (0.0, 2.0),
        ])
          p.at(x, y),
      ];
      expect(inner(prism(l, p.at(0, 0, 1))), isNull);
      // An arrowhead's four side lines touch one circle, two of them past
      // the dent. Over its centre c a pyramid's faces are in four planes
      // that touch one sphere, and two of the faces do not reach it.
      final arrow = [p.at(0, 0), p.at(4, -3), p.at(1, 0), p.at(4, 3)];
      const c = math.sqrt1_2 / (3 / 5 + math.sqrt1_2);
      for (final h in [0.5, 1.0, 2.0, 4.0]) {
        expect(inner(pyramid(arrow, p.at(c, 0, h))), isNull);
      }
    });

    test('a flat solid and one with a face of no area have none', () {
      final p = Placed.plain();
      final square = [p.at(0, 0), p.at(4, 0), p.at(4, 4), p.at(0, 4)];
      expect(inner(prism(square, p.at(0, 0))), isNull);
      expect(inner(prism(square, p.at(0, 0, 1e-13))), isNull);
      expect(inner(pyramid(square, p.at(1, 1))), isNull);
      expect(
        inner(pyramid([square[0], square[0], square[2]], p.at(0, 0, 4))),
        isNull,
      );
    });
  });
}
