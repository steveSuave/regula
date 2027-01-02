// Intent 004, milestone 5, stage B: hidden ink is asked of the occluder
// — a flat face, and a sphere. Intent 034: a sphere does not hide what
// is inside it.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';

void main() {
  group('a flat face', () {
    /// A face with [corners] corners about a random centre, convex or
    /// not, and an affine depth over the screen.
    Occluder face(math.Random random, int corners) {
      final centre = Offset(
        random.nextDouble() * 400,
        random.nextDouble() * 400,
      );
      final loop = [
        for (var i = 0; i < corners; i++)
          centre +
              Offset.fromDirection(
                2 * math.pi * i / corners + random.nextDouble() * 0.5,
                40 + random.nextDouble() * 160,
              ),
      ];
      final p = random.nextDouble() - 0.5;
      final q = random.nextDouble() - 0.5;
      final r = random.nextDouble() * 200 - 100;
      return (loop: loop, depth: (at) => p * at.dx + q * at.dy + r);
    }

    // Until stage B closed, two tests here held `hiddenIntervals` equal
    // to the bit to the function it replaced, kept beside it: on 4000
    // random strokes against one to four random faces, and on 2000
    // strokes lying in a face's own plane. They passed, and went with
    // the old function. What stays is the answer itself.
    test('random strokes: the intervals are the predicate', () {
      final random = math.Random(5);
      var checked = 0;
      for (var n = 0; n < 400; n++) {
        final faces = [
          for (var i = 0; i <= n % 4; i++)
            FaceHider(face(random, 3 + (n + i) % 5)),
        ];
        final a = Offset(random.nextDouble() * 400, random.nextDouble() * 400);
        final b = Offset(random.nextDouble() * 400, random.nextDouble() * 400);
        final depthA = random.nextDouble() * 300 - 150;
        final depthB = random.nextDouble() * 300 - 150;
        const margin = 1e-4;
        final got = hiddenBehind(a, b, depthA, depthB, faces, margin: margin);
        for (var i = 0; i <= 200; i++) {
          final t = i / 200;
          if (got.any(
            (run) => (t - run.$1).abs() < 1e-3 || (t - run.$2).abs() < 1e-3,
          )) {
            continue;
          }
          final at = Offset.lerp(a, b, t)!;
          final depth = depthA + (depthB - depthA) * t;
          expect(
            got.any((run) => t > run.$1 && t < run.$2),
            faces.any((f) => f.hides(at, depth, margin)),
            reason: 'case $n at $t',
          );
          checked++;
        }
      }
      expect(checked, greaterThan(60000));
    });

    test('ink in a face\'s own plane, and an edge of it, is not hidden', () {
      final random = math.Random(8);
      for (var n = 0; n < 500; n++) {
        final f = face(random, 3 + n % 5);
        Offset pick() => switch (random.nextInt(3)) {
          0 => f.loop[random.nextInt(f.loop.length)],
          1 => Offset.lerp(
            f.loop[0],
            f.loop[1 + random.nextInt(f.loop.length - 1)],
            random.nextDouble(),
          )!,
          _ => Offset(random.nextDouble() * 400, random.nextDouble() * 400),
        };
        final a = pick();
        final b = pick();
        expect(
          hiddenIntervals(a, b, f.depth(a), f.depth(b), [f], margin: 1e-4),
          isEmpty,
          reason: 'case $n',
        );
      }
    });

    test('a face of fewer than three corners hides nothing', () {
      final hider = FaceHider((
        loop: const [Offset.zero, Offset(10, 0)],
        depth: (_) => 5,
      ));
      expect(hider.hides(const Offset(5, 0), 0, 1e-6), isFalse);
      expect(
        hider.cutsAlong(Offset.zero, const Offset(10, 0), 0, 0, 1e-6, []),
        isFalse,
      );
    });

    test('a face\'s bounds are its outline\'s', () {
      final hider = FaceHider((
        loop: const [Offset(10, 20), Offset(60, 5), Offset(30, 90)],
        depth: (_) => 0,
      ));
      expect(hider.bounds, const Rect.fromLTRB(10, 5, 60, 90));
    });
  });

  group('a sphere hides what is behind it and on its far side, and not '
      'what is inside it', () {
    // On the screen a disc of 50 px about (200, 200); the centre at
    // depth 0, a pixel to the unit.
    final sphere = SphereHider(
      centre: const Offset(200, 200),
      radius: 50,
      depth: 0,
      scale: 1,
    );
    const margin = 1e-6;

    List<(double, double)> hidden(Offset a, Offset b, double da, double db) =>
        hiddenBehind(a, b, da, db, [sphere], margin: margin);

    test('a segment through the centre: from its far end to where it '
        'goes in through the far surface', () {
      // (x − 200, depth) = (2t − 1) · (50, 100): on the surface where
      // |2t − 1| · √12500 = 50.
      final goesIn = 0.5 - 25 / math.sqrt(12500);
      final got = hidden(
        const Offset(150, 200),
        const Offset(250, 200),
        -100,
        100,
      );
      expect(got, hasLength(1));
      expect(got.single.$1, 0);
      expect(got.single.$2, closeTo(goesIn, 1e-6));
    });

    test('a segment inside it is not hidden; a chord of it is hidden only '
        'within the margin of an end on the far surface', () {
      expect(
        hidden(const Offset(170, 200), const Offset(230, 200), -10, 20),
        isEmpty,
      );
      // What is left of a run at an end that touches the far surface:
      // the margin's worth of the stroke, which the painter absorbs
      // into its neighbour (`absorbSlivers`).
      void stubsOnly(List<(double, double)> runs, {required int atMost}) {
        expect(runs.length, lessThanOrEqualTo(atMost));
        for (final (from, to) in runs) {
          expect(to - from, lessThan(1e-6));
          expect(from == 0 || to == 1, isTrue);
        }
      }

      // From the far pole to a point of the near surface.
      final h = math.sqrt(2500 - 900);
      stubsOnly(
        hidden(const Offset(200, 200), const Offset(230, 200), -50, h),
        atMost: 1,
      );
      // And an edge between two points of the far surface, as a far
      // edge of a cube in its sphere is: inside all the way between.
      stubsOnly(
        hidden(const Offset(170, 200), const Offset(230, 200), -h, -h),
        atMost: 2,
      );
    });

    test('a point walked along the view: seen in front, on the near '
        'surface and inside; hidden on the far surface and behind', () {
      const at = Offset(220, 210);
      final h = math.sqrt(2500 - 400 - 100);
      expect(sphere.hides(at, h + 5, margin), isFalse, reason: 'in front');
      expect(sphere.hides(at, h, margin), isFalse, reason: 'near surface');
      for (final d in [h - 1e-3, h / 2, 0.0, -h / 2, -h + 1e-3]) {
        expect(sphere.hides(at, d, margin), isFalse, reason: 'inside, $d');
      }
      // The margin is on both sides of the far surface.
      expect(sphere.hides(at, -h + margin / 2, margin), isTrue);
      expect(sphere.hides(at, -h, margin), isTrue, reason: 'far surface');
      expect(sphere.hides(at, -h - margin / 2, margin), isTrue);
      expect(sphere.hides(at, -h - 5, margin), isTrue, reason: 'behind');
      expect(sphere.insideBy(at, 0), closeTo(h, 1e-12));
      expect(sphere.insideBy(const Offset(260, 200), 0), double.infinity);
    });

    test('a segment in front of it is not hidden', () {
      expect(
        hidden(const Offset(100, 200), const Offset(300, 200), 100, 100),
        isEmpty,
      );
      // Nor one that only reaches the near pole from in front.
      expect(
        hidden(const Offset(200, 200), const Offset(300, 200), 50, 200),
        isEmpty,
      );
    });

    test('a segment behind it is hidden exactly between its crossings of '
        'the outline', () {
      final got = hidden(
        const Offset(100, 200),
        const Offset(300, 200),
        -100,
        -100,
      );
      expect(got, hasLength(1));
      expect(got.single.$1, closeTo(0.25, 1e-12));
      expect(got.single.$2, closeTo(0.75, 1e-12));
      // And a chord of the disc off the middle.
      final chord = hidden(
        const Offset(100, 230),
        const Offset(300, 230),
        -100,
        -100,
      );
      expect(chord.single.$1, closeTo(0.5 - 0.2, 1e-12));
      expect(chord.single.$2, closeTo(0.5 + 0.2, 1e-12));
    });

    test('a segment tangent to it on the near side is not hidden', () {
      expect(
        hidden(const Offset(150, 200), const Offset(250, 200), 50, 50),
        isEmpty,
      );
      // Tangent on the far side, it is: the whole sphere is in front of
      // the point it touches at.
      final far = hidden(
        const Offset(150, 200),
        const Offset(250, 200),
        -50,
        -50,
      );
      expect(far.single.$1, closeTo(0, 1e-9));
      expect(far.single.$2, closeTo(1, 1e-9));
    });

    test('a segment that misses the disc is not asked twice', () {
      expect(
        sphere.cutsAlong(
          const Offset(0, 0),
          const Offset(400, 0),
          -100,
          -100,
          margin,
          [],
        ),
        isFalse,
      );
    });

    test('a point of its surface: seen on the near side, hidden on the '
        'far side, up to the outline', () {
      for (final rho in [0.0, 10.0, 40.0, 49.0, 49.99, 49.999999]) {
        final at = Offset(200 + rho, 200);
        final h = math.sqrt(2500 - rho * rho);
        expect(sphere.hides(at, h, margin), isFalse, reason: 'near, $rho');
        expect(sphere.hides(at, -h, margin), isTrue, reason: 'far, $rho');
        // Inside, unless the sphere is thinner there than the margin.
        expect(sphere.hides(at, 0, margin), isFalse, reason: 'inside, $rho');
        expect(sphere.hides(at, h + 1, margin), isFalse, reason: 'front');
        expect(sphere.hides(at, -h - 1, margin), isTrue, reason: 'behind');
      }
      // On the outline and outside it, nothing is in front.
      expect(sphere.hides(const Offset(250, 200), 0, margin), isFalse);
      expect(sphere.hides(const Offset(260, 200), -500, margin), isFalse);
    });

    test('the scale is the pixels in a unit of depth', () {
      // The same sphere drawn at 4 px to the unit: radius 12.5 units.
      final zoomed = SphereHider(
        centre: const Offset(200, 200),
        radius: 50,
        depth: 0,
        scale: 4,
      );
      expect(zoomed.inFrontOf(const Offset(200, 200), 0), closeTo(12.5, 1e-12));
      expect(zoomed.inFrontOf(const Offset(200, 200), -100), 25);
      expect(zoomed.inFrontOf(const Offset(230, 200), 20), 0);
      final got = hiddenBehind(
        const Offset(150, 200),
        const Offset(250, 200),
        -25,
        25,
        [zoomed],
        margin: margin,
      );
      expect(got.single.$2, closeTo(0.5 - 25 / math.sqrt(12500), 1e-6));
    });

    test('random strokes: the intervals are the predicate, to a pixel', () {
      final random = math.Random(9);
      var checked = 0;
      var hiddenSomewhere = 0;
      for (var n = 0; n < 600; n++) {
        final scale = 0.5 + random.nextDouble() * 4;
        final ball = SphereHider(
          centre: Offset(
            150 + random.nextDouble() * 100,
            150 + random.nextDouble() * 100,
          ),
          radius: 20 + random.nextDouble() * 100,
          depth: random.nextDouble() * 40 - 20,
          scale: scale,
        );
        final a = Offset(random.nextDouble() * 400, random.nextDouble() * 400);
        final b = Offset(random.nextDouble() * 400, random.nextDouble() * 400);
        final reach = 150 / scale;
        final da = (random.nextDouble() * 2 - 1) * reach;
        final db = (random.nextDouble() * 2 - 1) * reach;
        final got = hiddenBehind(a, b, da, db, [ball], margin: margin);
        if (got.isNotEmpty) {
          hiddenSomewhere++;
        }
        final length = (b - a).distance;
        if (length < 1) {
          continue;
        }
        // A pixel of the stroke, as a parameter.
        final pixel = 1 / length;
        for (var i = 0; i <= 500; i++) {
          final t = i / 500;
          if (got.any(
            (run) => (t - run.$1).abs() < pixel || (t - run.$2).abs() < pixel,
          )) {
            continue;
          }
          final brute = ball.hides(
            Offset.lerp(a, b, t)!,
            da + (db - da) * t,
            margin,
          );
          final said = got.any((run) => t > run.$1 && t < run.$2);
          expect(said, brute, reason: 'case $n at $t');
          checked++;
        }
      }
      expect(checked, greaterThan(200000));
      // Fewer than before intent 034: a stroke that stays inside is
      // not hidden anywhere.
      expect(hiddenSomewhere, greaterThan(120));
    });

    test('a face and a sphere together: hidden over their union', () {
      final wall = FaceHider((
        loop: const [
          Offset(240, 100),
          Offset(340, 100),
          Offset(340, 300),
          Offset(240, 300),
        ],
        depth: (_) => 0,
      ));
      final got = hiddenBehind(
        const Offset(100, 200),
        const Offset(400, 200),
        -100,
        -100,
        [sphere, wall],
        margin: margin,
      );
      // The disc from 150 to 250, the wall from 240 to 340.
      expect(got, hasLength(1));
      expect(got.single.$1, closeTo(50 / 300, 1e-12));
      expect(got.single.$2, closeTo(240 / 300, 1e-12));
    });
  });
}
