// Intent 019: the solve on the best rows.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/projective/space/pivoted_solve.dart';

void main() {
  test('it is the solution of a square system', () {
    final x = pivotedSolve(
      [
        [2, 1, 0],
        [0, 3, -1],
        [1, 0, 4],
      ],
      // Of (1, −2, 3).
      [0, -9, 13],
      flat: 0,
    )!;
    expect(x[0], closeTo(1, 1e-15 * 8));
    expect(x[1], closeTo(-2, 1e-15 * 8));
    expect(x[2], closeTo(3, 1e-15 * 8));
  });

  test('rows that do not span have none, and neither has nothing', () {
    expect(pivotedSolve([], [], flat: 0), isNull);
    expect(
      pivotedSolve(
        [
          [1, 0],
          [2, 0],
        ],
        [1, 2],
        flat: 1e-12,
      ),
      isNull,
    );
    // Within what the caller calls flat, and just past it.
    List<double>? solve(double lift) => pivotedSolve(
      [
        [1, 0],
        [2, lift],
      ],
      [1, 2 + lift],
      flat: 1e-9,
    );
    expect(solve(1e-10), isNull);
    expect(solve(1e-8)![1], closeTo(1, 1e-6));
  });

  test('the longest independent rows are read, and the others are not '
      'averaged in', () {
    // The third disagrees with the two long ones, and is not asked.
    final x = pivotedSolve(
      [
        [0.1, 0.1],
        [5, 0],
        [0, 7],
      ],
      [99, 5, 7],
      flat: 0,
    )!;
    expect(x, [1, 1]);
  });

  test('a row left over holds as well as the ones read, however flat the '
      'system is', () {
    final random = math.Random(5);
    double any() => random.nextDouble() * 2 - 1;
    for (var i = 0; i < 2000; i++) {
      final thin = math.pow(10, -8 * random.nextDouble()).toDouble();
      // Rows near one plane, turned so that no axis is special.
      final u = [any(), any(), any()];
      final v = [any(), any(), any()];
      final n = [
        u[1] * v[2] - u[2] * v[1],
        u[2] * v[0] - u[0] * v[2],
        u[0] * v[1] - u[1] * v[0],
      ];
      if (n.fold(0.0, (s, e) => s + e * e) < 0.05) {
        continue;
      }
      final wanted = [any(), any(), any()];
      final rows = [
        for (var k = 0; k < 7; k++)
          () {
            final a = any();
            final b = any();
            final c = any() * thin;
            return [for (var j = 0; j < 3; j++) a * u[j] + b * v[j] + c * n[j]];
          }(),
      ];
      double dot(List<double> a, List<double> b) =>
          a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
      final values = [for (final row in rows) dot(row, wanted)];
      final x = pivotedSolve(rows, values, flat: 1e-14)!;
      for (var k = 0; k < rows.length; k++) {
        expect(dot(rows[k], x), closeTo(values[k], 2e-14));
      }
    }
  });
}
