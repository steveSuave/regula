// Intent 004, milestone 5, stage B: hidden ink is asked of the occluder.
// Step 8 holds the rewrite equal, to the bit, to the function it
// replaces on flat faces.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';

void main() {
  group('flat faces answer what they answered', () {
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

    test('a table of strokes and faces, bit for bit', () {
      final random = math.Random(5);
      var hiddenSomewhere = 0;
      var throughAPlane = 0;
      for (var n = 0; n < 4000; n++) {
        final faces = [
          for (var i = 0; i <= n % 4; i++) face(random, 3 + (n + i) % 5),
        ];
        final a = Offset(random.nextDouble() * 400, random.nextDouble() * 400);
        final b = Offset(random.nextDouble() * 400, random.nextDouble() * 400);
        final depthA = random.nextDouble() * 300 - 150;
        final depthB = random.nextDouble() * 300 - 150;
        const margin = 1e-4;
        final was = hiddenIntervalsAsMilestone3(
          a,
          b,
          depthA,
          depthB,
          faces,
          margin: margin,
        );
        final now = hiddenIntervals(
          a,
          b,
          depthA,
          depthB,
          faces,
          margin: margin,
        );
        expect(now, was, reason: 'case $n');
        if (was.isNotEmpty) {
          hiddenSomewhere++;
        }
        if (was.any((i) => i.$1 > 0 && i.$2 < 1)) {
          throughAPlane++;
        }
      }
      // The table is not vacuous.
      expect(hiddenSomewhere, greaterThan(1000));
      expect(throughAPlane, greaterThan(100));
    });

    test('ink in a face\'s own plane, and an edge of it, bit for bit', () {
      final random = math.Random(8);
      for (var n = 0; n < 2000; n++) {
        final f = face(random, 3 + n % 5);
        // Two points of the face's plane: inside it, on its outline, or
        // at its corners.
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
        const margin = 1e-4;
        final was = hiddenIntervalsAsMilestone3(a, b, f.depth(a), f.depth(b), [
          f,
        ], margin: margin);
        final now = hiddenIntervals(a, b, f.depth(a), f.depth(b), [
          f,
        ], margin: margin);
        expect(now, was, reason: 'case $n');
        expect(now, isEmpty, reason: 'a face hides nothing that lies in it');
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
}
