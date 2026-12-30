// Intent 025: kernel values are written relative to an origin near the
// figure, and the conversions between the kernel and the world take it.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/circle_eq.dart';
import 'package:regula/domain/math/line_eq.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/conic_matrix.dart';
import 'package:regula/domain/projective/kernel_origin.dart';
import 'package:regula/domain/projective/proj_line.dart';
import 'package:regula/domain/projective/proj_point.dart';
import 'package:regula/domain/projective/tolerances.dart';
import 'package:regula/domain/projective/tracing/drag_path.dart';

const _origin = KernelOrigin(774, -324);
const _eps = projectiveEpsilon;

void main() {
  group('at zero a conversion returns its argument', () {
    test('a point, a line and a circle are the same objects', () {
      const p = Vec2(-0.0, 3);
      final l = LineEq(1, 2, -0.0);
      final c = CircleEq(const Vec2(-0.0, -0.0), 2);
      expect(identical(KernelOrigin.zero.toKernel(p), p), isTrue);
      expect(identical(KernelOrigin.zero.toWorld(p), p), isTrue);
      expect(identical(KernelOrigin.zero.lineToKernel(l), l), isTrue);
      expect(identical(KernelOrigin.zero.lineToWorld(l), l), isTrue);
      expect(identical(KernelOrigin.zero.circleToKernel(c), c), isTrue);
      expect(identical(KernelOrigin.zero.circleToWorld(c), c), isTrue);
    });

    test('a negative zero is lifted as it is, not as a difference', () {
      final p = ProjPoint.lift(const Vec2(-0.0, -0.0));
      expect(p.x.re.isNegative, isTrue);
      expect(p.y.re.isNegative, isTrue);
      final k = ConicMatrix.lift(CircleEq(const Vec2(0, 5), 1));
      // −centre.x is −0.0, as it was before conversions took an origin.
      expect(k.xw.re.isNegative, isTrue);
    });

    test('zero is recognised whatever its sign', () {
      expect(const KernelOrigin(-0.0, 0).isZero, isTrue);
      expect(_origin.isZero, isFalse);
      expect(const KernelOrigin(0, 0), KernelOrigin.zero);
    });
  });

  group('with an origin the kernel value is relative to it', () {
    test('a point', () {
      final p = ProjPoint.lift(const Vec2(776, -321), _origin);
      expect(p, ProjPoint.real(2, 3));
      expect(p.toVec2(_eps, _origin), const Vec2(776, -321));
      expect(p.toVec2(), const Vec2(2, 3));
    });

    test('a point that is not real or not finite has no world position', () {
      expect(ProjPoint.real(1, 2, 0).toVec2(_eps, _origin), isNull);
      expect(
        const ProjPoint(
          Complex(1, 1),
          Complex.zero,
          Complex.one,
        ).toVec2(_eps, _origin),
        isNull,
      );
    });

    test('a line, and its orientation where the projection carries one', () {
      // x = 776 in the world is x = 2 beside the origin.
      final world = LineEq(1, 0, -776);
      final l = ProjLine.lift(world, _origin);
      expect(l, ProjLine.real(1, 0, -2));
      final back = l.toLineEq(_eps, _origin)!;
      expect(back.distanceTo(const Vec2(776, 10)), 0);
      expect(back.distanceTo(const Vec2(777, 10)), 1);
      expect(l.toLineEq()!.distanceTo(const Vec2(2, 10)), 0);
      for (final sign in [1.0, -1.0]) {
        final oriented = ProjLine.real(
          sign,
          0,
          -2 * sign,
        ).toOrientedLineEq(_eps, _origin)!;
        expect(oriented.a, sign);
        expect(oriented.c, -776 * sign);
      }
    });

    test('a line moved keeps every point it had', () {
      final l = LineEq.throughPoints(const Vec2(1, 2), const Vec2(4, 6));
      final moved = l.translated(const Vec2(774, -324));
      expect(moved.a, l.a);
      expect(moved.b, l.b);
      expect(moved.distanceTo(const Vec2(775, -322)), closeTo(0, 1e-12));
      expect(moved.distanceTo(const Vec2(778, -318)), closeTo(0, 1e-12));
    });

    test('a circle keeps its radius where centre² would have buried it', () {
      final world = CircleEq(const Vec2(774, -324), 2);
      final k = ConicMatrix.lift(world, _origin);
      // Beside the origin the last entry is −radius², exactly.
      expect(k.ww, const Complex(-4));
      expect(k.xw, Complex.zero);
      final back = k.toCircleEq(_eps, _origin)!;
      expect(back.center, const Vec2(774, -324));
      expect(back.radius, 2);
      expect(k.toCircleEq()!.center, Vec2.zero);
    });

    test('a drag path is walked beside the origin and read in the world', () {
      const path = DragPath(Vec2(774, -324), Vec2(778, -320), _origin);
      expect(path.at(0.5), const Vec2(776, -322));
      expect(path.evaluate(const Complex(0.5)), ProjPoint.real(2, 2));
      expect(path.evaluate(Complex.zero), ProjPoint.real(0, 0));
      const plain = DragPath(Vec2(1, 2), Vec2(3, 4));
      expect(plain.origin, KernelOrigin.zero);
      expect(plain.evaluate(Complex.one), ProjPoint.real(3, 4));
    });
  });
}
