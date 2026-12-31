// Intent 021, stage C: what a cap, a frustum and a wedge measure.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/round_part_measure.dart';
import 'package:regula/domain/projective/space/space_metric.dart';

void main() {
  const u = Vec3.unitX;
  const v = Vec3.unitY;

  /// Both sides of the plane through [origin] square to [normal].
  (CutRoundShape, CutRoundShape) bothSides(
    WholeRoundShape whole,
    Vec3 origin,
    Vec3 normal,
  ) {
    final n = normal / normal.norm;
    return (
      CutRoundShape(whole, origin, n),
      CutRoundShape(whole, origin, n * -1.0),
    );
  }

  double wholeVolume(DiscSolidShape solid) =>
      math.pi *
      solid.radius *
      solid.radius *
      solid.height.abs() /
      (solid is ConeShape ? 3 : 1);

  double wholeSide(DiscSolidShape solid) => solid is ConeShape
      ? coneLateralArea(solid.radius, solid.height, solid.lean)
      : cylinderLateralArea(solid.radius, solid.height, solid.lean);

  double wholeEnds(DiscSolidShape solid) =>
      math.pi * solid.radius * solid.radius * (solid is ConeShape ? 1 : 2);

  /// The volume of [shape] by slices level with the base, each a disc
  /// with a segment of it over the plane: another route to the number.
  double bySlices(CutRoundShape shape) {
    final solid = shape.whole as DiscSolidShape;
    final r = solid.radius;
    final a = shape.normal.dot(solid.u);
    final b = shape.normal.dot(solid.v);
    final lean = math.sqrt(a * a + b * b);
    double keptAt(double level) {
      final rho = r * (solid is ConeShape ? 1 - level : 1);
      final over = shape.heightOf(solid.centre + solid.rise * level);
      final swing = lean * rho;
      if (rho <= 0) {
        return 0;
      }
      if (swing == 0) {
        return over >= 0 ? math.pi * rho * rho : 0;
      }
      final t = -over * rho / swing;
      if (t >= rho) {
        return 0;
      }
      if (t <= -rho) {
        return math.pi * rho * rho;
      }
      return rho * rho * math.acos(t / rho) - t * math.sqrt(rho * rho - t * t);
    }

    double sum(int n) {
      var total = 0.0;
      for (var i = 0; i < n; i++) {
        total += keptAt((i + 0.5) / n);
      }
      return total / n * solid.height.abs();
    }

    var n = 2000;
    var value = sum(n);
    for (var round = 0; round < 6; round++) {
      n *= 2;
      final finer = sum(n);
      final settled = (finer - value).abs() <= 1e-7 * wholeVolume(solid);
      value = finer;
      if (settled) {
        break;
      }
    }
    return value;
  }

  /// The kept side of [shape] by small patches, each counted when its
  /// middle is over the plane: coarse, and independent.
  double sideByPatches(CutRoundShape shape) {
    final solid = shape.whole as DiscSolidShape;
    const turns = 1200;
    const steps = 300;
    var total = 0.0;
    for (var i = 0; i < turns; i++) {
      final a0 = 2 * math.pi * i / turns;
      final a1 = 2 * math.pi * (i + 1) / turns;
      for (var j = 0; j < steps; j++) {
        Vec3 at(double angle, double level) {
          final foot = solid.rim(angle);
          final top = solid is ConeShape ? solid.far : foot + solid.rise;
          return foot + (top - foot) * level;
        }

        final l0 = j / steps;
        final l1 = (j + 1) / steps;
        final p = at(a0, l0);
        final q = at(a1, l0);
        final s = at(a0, l1);
        final t = at(a1, l1);
        final middle = (p + q + s + t) / 4.0;
        if (shape.heightOf(middle) >= 0) {
          total +=
              (q - p).cross(s - p).norm / 2 + (s - t).cross(q - t).norm / 2;
        }
      }
    }
    return total;
  }

  group('the cut shape', () {
    const ball = SphereShape(Vec3(1, 2, 3), 5);
    final cap = CutRoundShape(ball, const Vec3(1, 2, 6), Vec3.unitZ);

    test('holds what the solid holds on the kept side of the plane', () {
      expect(cap.contains(const Vec3(1, 2, 7)), isTrue);
      expect(cap.contains(const Vec3(1, 2, 6)), isTrue);
      expect(cap.contains(const Vec3(1, 2, 5)), isFalse);
      expect(cap.contains(const Vec3(1, 2, 9)), isFalse);
      expect(cap.heightOf(const Vec3(0, 0, 8)), 2);
    });

    test('a line\'s stretch inside is the solid\'s, cut at the plane', () {
      // Up the axis: the sphere from −2 to 8, the cap from 6.
      final up = cap.span(const Vec3(1, 2, 0), Vec3.unitZ)!;
      expect(up.$1, closeTo(6, 1e-12));
      expect(up.$2, closeTo(8, 1e-12));
      final down = cap.span(const Vec3(1, 2, 10), Vec3.unitZ * -1.0)!;
      expect(down.$1, closeTo(2, 1e-12));
      expect(down.$2, closeTo(4, 1e-12));
      // Level with the plane, over it and under it.
      final over = cap.span(const Vec3(-9, 2, 7), Vec3.unitX)!;
      expect(over.$2 - over.$1, closeTo(2 * 3, 1e-12));
      expect(cap.span(const Vec3(-9, 2, 5), Vec3.unitX), isNull);
      // Through the part the plane took away.
      expect(cap.span(const Vec3(1, 2, 0), Vec3.unitX), isNull);
      // A miss of the sphere is a miss.
      expect(cap.span(const Vec3(20, 2, 7), Vec3.unitZ), isNull);
    });

    test('the kept part of a turn: all, a stretch about the crest, none', () {
      expect(CutRoundShape.keptTurn(2, 1, 1)!.sweep, closeTo(2 * math.pi, 0));
      expect(CutRoundShape.keptTurn(-2, 1, 1), isNull);
      // Touching from under keeps nothing; from over, everything.
      expect(CutRoundShape.keptTurn(-1, 1, 0), isNull);
      expect(CutRoundShape.keptTurn(1, 1, 0)!.sweep, 2 * math.pi);
      expect(CutRoundShape.keptTurn(0, 0, 0), isNull);
      expect(CutRoundShape.keptTurn(1, 0, 0)!.sweep, 2 * math.pi);
      final half = CutRoundShape.keptTurn(0, 0, 3)!;
      expect(half.from, closeTo(0, 1e-12));
      expect(half.sweep, closeTo(math.pi, 1e-12));
      final third = CutRoundShape.keptTurn(-1, 2, 0)!;
      expect(third.from, closeTo(-math.pi / 3, 1e-12));
      expect(third.sweep, closeTo(2 * math.pi / 3, 1e-12));
    });

    test('the kept part of a rim, and whether anything is kept', () {
      const can = CylinderShape(Vec3.zero, u, v, 2, Vec3(0, 0, 10));
      // The plane x = 1, keeping the side x ≥ 1.
      final wedge = CutRoundShape(can, const Vec3(1, 0, 0), Vec3.unitX);
      for (final far in [false, true]) {
        final rim = wedge.keptRim(far: far)!;
        expect(rim.from, closeTo(-math.pi / 3, 1e-12));
        expect(rim.sweep, closeTo(2 * math.pi / 3, 1e-12));
      }
      expect(wedge.isEmpty, isFalse);
      expect(
        CutRoundShape(can, const Vec3(2, 0, 0), Vec3.unitX).isEmpty,
        isTrue,
      );
      expect(
        CutRoundShape(can, const Vec3(-2, 0, 0), Vec3.unitX).isEmpty,
        isFalse,
      );
      const cone = ConeShape(Vec3.zero, u, v, 2, Vec3(0, 0, 10));
      final tip = CutRoundShape(cone, const Vec3(0, 0, 9), Vec3.unitZ);
      expect(tip.keptRim(), isNull);
      expect(tip.keptRim(far: true), isNull);
      expect(tip.isEmpty, isFalse);
      expect(
        CutRoundShape(cone, const Vec3(0, 0, 10), Vec3.unitZ).isEmpty,
        isTrue,
      );
      expect(cap.keptRim(), isNull);
      // A flat solid has no inside.
      const flat = ConeShape(Vec3.zero, u, v, 2, Vec3(5, 0, 0));
      expect(
        CutRoundShape(flat, const Vec3(0, 0, -1), Vec3.unitZ).isEmpty,
        isTrue,
      );
    });
  });

  group('a sphere', () {
    const r = 5.0;
    const ball = SphereShape(Vec3(1, 2, 3), r);

    test('a cap of height h holds π h² (3r − h) ⁄ 3 under 2π r h', () {
      for (final h in const [0.5, 2.0, 5.0, 7.5, 9.9]) {
        final (cap, rest) = bothSides(ball, Vec3(1, 2, 3 + r - h), Vec3.unitZ);
        final m = measureRoundPart(cap)!;
        expect(m.volume, closeTo(math.pi * h * h * (3 * r - h) / 3, 1e-10));
        expect(m.side, closeTo(2 * math.pi * r * h, 1e-10));
        expect(m.ends, 0);
        final across = r * r - (r - h) * (r - h);
        expect(m.cut, closeTo(math.pi * across, 1e-10));
        expect(m.surface, closeTo(m.side + m.cut, 0));
        final o = measureRoundPart(rest)!;
        expect(m.volume + o.volume, closeTo(4 * math.pi * r * r * r / 3, 1e-9));
        expect(m.side + o.side, closeTo(4 * math.pi * r * r, 1e-9));
        expect(o.cut, closeTo(m.cut, 1e-12));
      }
    });

    test('through the centre: half of it', () {
      final (half, _) = bothSides(
        ball,
        const Vec3(1, 2, 3),
        const Vec3(1, -2, 0.5),
      );
      final m = measureRoundPart(half)!;
      expect(m.volume, closeTo(2 * math.pi * r * r * r / 3, 1e-10));
      expect(m.cut, closeTo(math.pi * r * r, 1e-10));
    });

    test('a plane that misses: whole on one side, nothing on the other', () {
      final (over, under) = bothSides(ball, const Vec3(0, 0, -20), Vec3.unitZ);
      final m = measureRoundPart(over)!;
      expect(m.volume, closeTo(4 * math.pi * r * r * r / 3, 1e-9));
      expect(m.side, closeTo(4 * math.pi * r * r, 1e-9));
      expect(m.cut, 0);
      expect(measureRoundPart(under), isNull);
      // Touching: the same.
      final (on, off) = bothSides(ball, const Vec3(1, 2, -2), Vec3.unitZ);
      expect(measureRoundPart(on)!.cut, 0);
      expect(measureRoundPart(off), isNull);
    });
  });

  group('a right cone and a right cylinder, against their closed forms', () {
    const r = 3.0;
    const h = 8.0;
    const cone = ConeShape(Vec3.zero, u, v, r, Vec3(0, 0, h));
    const can = CylinderShape(Vec3.zero, u, v, r, Vec3(0, 0, h));

    test('a cone level at half its height: 1 : 7, and a quarter of its '
        'side', () {
      final (top, frustum) = bothSides(
        cone,
        const Vec3(0, 0, h / 2),
        Vec3.unitZ,
      );
      final t = measureRoundPart(top)!;
      final f = measureRoundPart(frustum)!;
      final whole = math.pi * r * r * h / 3;
      final side = math.pi * r * math.sqrt(r * r + h * h);
      expect(t.volume, closeTo(whole / 8, 1e-10));
      expect(f.volume, closeTo(whole * 7 / 8, 1e-10));
      expect(t.side, closeTo(side / 4, 1e-10));
      expect(f.side, closeTo(side * 3 / 4, 1e-10));
      expect(t.ends, 0);
      expect(f.ends, closeTo(math.pi * r * r, 1e-12));
      expect(t.cut, closeTo(math.pi * r * r / 4, 1e-10));
      expect(f.cut, closeTo(t.cut, 1e-12));
      // A frustum's surface: its side and both its ends.
      expect(f.surface, closeTo(side * 3 / 4 + math.pi * r * r * 5 / 4, 1e-9));
    });

    test('a cone through its apex and a diameter of its base: halves', () {
      final (one, other) = bothSides(cone, Vec3.zero, Vec3.unitX);
      for (final m in [measureRoundPart(one)!, measureRoundPart(other)!]) {
        expect(m.volume, closeTo(math.pi * r * r * h / 6, 1e-10));
        expect(
          m.side,
          closeTo(math.pi * r * math.sqrt(r * r + h * h) / 2, 1e-10),
        );
        expect(m.ends, closeTo(math.pi * r * r / 2, 1e-10));
        // The section is the triangle on the diameter.
        expect(m.cut, closeTo(r * h, 1e-10));
      }
    });

    test('a cylinder level at a third: 1 : 2', () {
      final (top, bottom) = bothSides(can, const Vec3(0, 0, h / 3), Vec3.unitZ);
      final t = measureRoundPart(top)!;
      final b = measureRoundPart(bottom)!;
      expect(t.volume, closeTo(math.pi * r * r * h * 2 / 3, 1e-10));
      expect(b.volume, closeTo(math.pi * r * r * h / 3, 1e-10));
      expect(t.side, closeTo(2 * math.pi * r * h * 2 / 3, 1e-10));
      expect(b.side, closeTo(2 * math.pi * r * h / 3, 1e-10));
      expect(t.ends, closeTo(math.pi * r * r, 1e-12));
      expect(b.ends, closeTo(math.pi * r * r, 1e-12));
      expect(t.cut, closeTo(math.pi * r * r, 1e-10));
    });

    test('a cylinder\'s hoof, through a diameter of the base and a point '
        'of the far rim: ⅔ r² h under 2 r h of the side', () {
      // The plane through the y axis and (r, 0, h).
      final (hoof, rest) = bothSides(can, Vec3.zero, const Vec3(h, 0, -r));
      final m = measureRoundPart(hoof)!;
      expect(m.volume, closeTo(2 * r * r * h / 3, 1e-10));
      expect(m.side, closeTo(2 * r * h, 1e-10));
      // Half the base, and none of the far end: the plane only touches
      // its rim.
      expect(m.ends, closeTo(math.pi * r * r / 2, 1e-10));
      // Half an ellipse of half-axes r and √(r² + h²).
      expect(m.cut, closeTo(math.pi * r * math.sqrt(r * r + h * h) / 2, 1e-9));
      final o = measureRoundPart(rest)!;
      expect(o.volume, closeTo(math.pi * r * r * h - 2 * r * r * h / 3, 1e-10));
      expect(o.side, closeTo(2 * math.pi * r * h - 2 * r * h, 1e-10));
      expect(o.ends, closeTo(1.5 * math.pi * r * r, 1e-10));
    });

    test('a cylinder cut along its axis direction: a segment of the base, '
        'the height through', () {
      final (wedge, rest) = bothSides(can, const Vec3(1.5, 0, 0), Vec3.unitX);
      final m = measureRoundPart(wedge)!;
      final segment = r * r * math.acos(0.5) - 1.5 * math.sqrt(r * r - 2.25);
      expect(m.volume, closeTo(segment * h, 1e-10));
      expect(m.side, closeTo(2 * math.pi / 3 * r * h, 1e-10));
      expect(m.ends, closeTo(2 * segment, 1e-10));
      expect(m.cut, closeTo(2 * math.sqrt(r * r - 2.25) * h, 1e-10));
      final o = measureRoundPart(rest)!;
      expect(m.volume + o.volume, closeTo(math.pi * r * r * h, 1e-10));
    });

    test('a plane that misses: whole on one side, nothing on the other', () {
      for (final solid in <DiscSolidShape>[cone, can]) {
        final (over, under) = bothSides(
          solid,
          const Vec3(0, 0, -1),
          Vec3.unitZ,
        );
        final m = measureRoundPart(over)!;
        expect(m.volume, closeTo(wholeVolume(solid), 1e-10));
        expect(m.side, closeTo(wholeSide(solid), 1e-10));
        expect(m.ends, closeTo(wholeEnds(solid), 1e-12));
        expect(m.cut, 0);
        expect(measureRoundPart(under), isNull);
      }
    });

    test('the plane of the base itself: whole over it, the base being the '
        'section; nothing under', () {
      for (final solid in <DiscSolidShape>[cone, can]) {
        final (over, under) = bothSides(solid, Vec3.zero, Vec3.unitZ);
        final m = measureRoundPart(over)!;
        expect(m.volume, closeTo(wholeVolume(solid), 1e-10));
        expect(m.side, closeTo(wholeSide(solid), 1e-10));
        // Counted once: as the face the plane made, not as an end too.
        expect(m.cut, closeTo(math.pi * r * r, 1e-10));
        expect(m.ends, closeTo(wholeEnds(solid) - math.pi * r * r, 1e-12));
        expect(m.surface, closeTo(wholeSide(solid) + wholeEnds(solid), 1e-9));
        expect(measureRoundPart(under), isNull);
      }
      // And of a cylinder's far end.
      final (under, over) = bothSides(
        can,
        const Vec3(0, 0, h),
        Vec3.unitZ * -1.0,
      );
      final m = measureRoundPart(under)!;
      expect(m.volume, closeTo(wholeVolume(can), 1e-10));
      expect(m.surface, closeTo(wholeSide(can) + wholeEnds(can), 1e-9));
      expect(measureRoundPart(over), isNull);
    });
  });

  group('the two sides of any plane', () {
    final solids = <String, DiscSolidShape>{
      'a right cone': const ConeShape(Vec3(1, -2, 0.5), u, v, 3, Vec3(0, 0, 8)),
      'an oblique cone': const ConeShape(Vec3.zero, u, v, 3, Vec3(4, -1, 6)),
      'a cone leaning past its base': const ConeShape(
        Vec3.zero,
        u,
        v,
        2,
        Vec3(7, 0, 3),
      ),
      'a right cylinder': const CylinderShape(
        Vec3.zero,
        u,
        v,
        3,
        Vec3(0, 0, 8),
      ),
      'an oblique cylinder': const CylinderShape(
        Vec3(2, 2, 1),
        u,
        v,
        2.5,
        Vec3(-3, 2, 5),
      ),
      'a cone hanging down': const ConeShape(Vec3.zero, v, u, 3, Vec3(1, 1, 6)),
    };

    for (final MapEntry(key: name, value: solid) in solids.entries) {
      test('of $name add up to it: volume, side, ends; and share the '
          'section', () {
        final random = math.Random(21);
        var cuts = 0;
        for (var trial = 0; trial < 400; trial++) {
          // A plane through a point in or near the solid, any way up.
          final level = random.nextDouble() * 1.2 - 0.1;
          final angle = random.nextDouble() * 2 * math.pi;
          final out = random.nextDouble() * 1.3;
          final through =
              solid.centre +
              solid.rise * level +
              (solid.u * math.cos(angle) + solid.v * math.sin(angle)) *
                  (solid.radius * out);
          final normal = Vec3(
            random.nextDouble() * 2 - 1,
            random.nextDouble() * 2 - 1,
            random.nextDouble() * 2 - 1,
          );
          if (normal.norm < 0.2) {
            continue;
          }
          final (one, other) = bothSides(solid, through, normal);
          final a = measureRoundPart(one);
          final b = measureRoundPart(other);
          final reason = '$name, trial $trial';
          expect(a != null || b != null, isTrue, reason: reason);
          final volume = (a?.volume ?? 0) + (b?.volume ?? 0);
          final side = (a?.side ?? 0) + (b?.side ?? 0);
          final ends = (a?.ends ?? 0) + (b?.ends ?? 0);
          expect(
            volume,
            closeTo(wholeVolume(solid), 1e-9 * wholeVolume(solid)),
            reason: reason,
          );
          expect(
            side,
            closeTo(wholeSide(solid), 1e-9 * wholeSide(solid)),
            reason: reason,
          );
          expect(
            ends,
            closeTo(wholeEnds(solid), 1e-9 * wholeEnds(solid)),
            reason: reason,
          );
          if (a != null && b != null) {
            expect(a.cut, closeTo(b.cut, 1e-9 * (1 + a.cut)), reason: reason);
            if (a.cut > 0) {
              cuts++;
            }
            expect(a.volume, greaterThanOrEqualTo(0));
            expect(b.volume, greaterThanOrEqualTo(0));
          }
        }
        expect(cuts, greaterThan(200));
      });

      test('of $name are each what slices level with the base add up to, '
          'and what small patches of the side do', () {
        final random = math.Random(7);
        var checked = 0;
        while (checked < 6) {
          final level = random.nextDouble();
          final through = solid.centre + solid.rise * level;
          final normal = Vec3(
            random.nextDouble() * 2 - 1,
            random.nextDouble() * 2 - 1,
            random.nextDouble() * 2 - 1,
          );
          if (normal.norm < 0.2) {
            continue;
          }
          final (one, other) = bothSides(solid, through, normal);
          for (final shape in [one, other]) {
            final m = measureRoundPart(shape);
            if (m == null) {
              continue;
            }
            expect(
              m.volume,
              closeTo(bySlices(shape), 2e-6 * wholeVolume(solid)),
              reason: '$name, $shape',
            );
            if (checked < 2) {
              expect(
                m.side,
                closeTo(sideByPatches(shape), 4e-3 * wholeSide(solid)),
                reason: '$name, $shape',
              );
            }
          }
          checked++;
        }
      });
    }
  });

  group('near a change of shape', () {
    const r = 3.0;
    const h = 8.0;
    const cone = ConeShape(Vec3.zero, u, v, r, Vec3(0, 0, h));
    const can = CylinderShape(Vec3.zero, u, v, r, Vec3(0, 0, h));

    test('a plane nearly along a cylinder\'s axis: both sides add up, and '
        'are what the plane along it gives, to the lean', () {
      final (along, _) = bothSides(can, const Vec3(1, 0, 0), Vec3.unitX);
      final exact = measureRoundPart(along)!;
      for (final lean in const [1e-3, 1e-6, 1e-9, 1e-12, -1e-9, -1e-6]) {
        final (one, other) = bothSides(
          can,
          const Vec3(1, 0, h / 2),
          Vec3(1, 0, lean),
        );
        final a = measureRoundPart(one)!;
        final b = measureRoundPart(other)!;
        expect(a.volume + b.volume, closeTo(math.pi * r * r * h, 1e-10));
        expect(a.side + b.side, closeTo(2 * math.pi * r * h, 1e-10));
        expect(a.volume, closeTo(exact.volume, 200 * lean.abs() + 1e-8));
        expect(a.side, closeTo(exact.side, 200 * lean.abs() + 1e-8));
      }
    });

    test('a plane nearly through a cone\'s apex: both sides add up, and '
        'are what the plane through it gives, to the miss', () {
      final (through, _) = bothSides(
        cone,
        const Vec3(0, 0, h),
        const Vec3(1, 0, 0.2),
      );
      final exact = measureRoundPart(through)!;
      final whole = math.pi * r * r * h / 3;
      final side = math.pi * r * math.sqrt(r * r + h * h);
      for (final miss in const [1e-3, 1e-6, 1e-9, 1e-12, -1e-9, -1e-6, -1e-3]) {
        final (one, other) = bothSides(
          cone,
          Vec3(miss, 0, h),
          const Vec3(1, 0, 0.2),
        );
        final a = measureRoundPart(one)!;
        final b = measureRoundPart(other)!;
        expect(a.volume + b.volume, closeTo(whole, 1e-10), reason: '$miss');
        expect(a.side + b.side, closeTo(side, 1e-10), reason: '$miss');
        expect(a.volume, closeTo(exact.volume, 200 * miss.abs() + 1e-8));
        expect(a.side, closeTo(exact.side, 200 * miss.abs() + 1e-8));
      }
    });

    test('a plane nearly level with the base, through its rim', () {
      for (final solid in <DiscSolidShape>[cone, can]) {
        for (final tilt in const [
          1e-2,
          1e-3,
          1e-6,
          1e-9,
          -1e-9,
          -1e-6,
          -1e-3,
        ]) {
          final (one, other) = bothSides(
            solid,
            const Vec3(r, 0, 0),
            Vec3(tilt, 0, 1),
          );
          final a = measureRoundPart(one);
          final b = measureRoundPart(other);
          expect(
            (a?.volume ?? 0) + (b?.volume ?? 0),
            closeTo(wholeVolume(solid), 1e-10),
            reason: '$solid $tilt',
          );
          expect(
            (a?.side ?? 0) + (b?.side ?? 0),
            closeTo(wholeSide(solid), 1e-10),
            reason: '$solid $tilt',
          );
          expect(
            (a?.ends ?? 0) + (b?.ends ?? 0),
            closeTo(wholeEnds(solid), 1e-10),
            reason: '$solid $tilt',
          );
        }
      }
    });
  });
}
