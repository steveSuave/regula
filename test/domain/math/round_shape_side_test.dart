// Intent 030: the side of a cone or a cylinder as a place for a point.
// The point at an angle and a share of the height, and the reading of a
// pointer's line on the side: on it, past its ends, off its outline.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec3.dart';

const _x = Vec3(1, 0, 0);
const _y = Vec3(0, 1, 0);

final Map<String, DiscSolidShape> _shapes = {
  'right cone': const ConeShape(Vec3(0, 0, 0), _x, _y, 30, Vec3(0, 0, 80)),
  'oblique cone': const ConeShape(Vec3(5, -3, 2), _x, _y, 30, Vec3(45, 20, 60)),
  'right cylinder': const CylinderShape(
    Vec3(0, 0, 0),
    _x,
    _y,
    30,
    Vec3(0, 0, 80),
  ),
  'oblique cylinder': const CylinderShape(
    Vec3(5, -3, 2),
    _x,
    _y,
    30,
    Vec3(45, 20, 60),
  ),
  'wide cone': const ConeShape(Vec3(0, 0, 0), _x, _y, 30, Vec3(4, 0, 9)),
  'hanging cone': const ConeShape(Vec3(0, 0, 0), _x, _y, 30, Vec3(10, 0, -80)),
  'far cylinder': const CylinderShape(
    Vec3(1e6, -1e6, 1e6),
    _x,
    _y,
    30,
    Vec3(10, 0, 80),
  ),
  'huge cone': const ConeShape(Vec3(0, 0, 0), _x, _y, 1e6, Vec3(2e5, 0, 3e6)),
};

/// Unit directions towards the viewer: from above, from the side, from
/// below, slanted, and a spread of others.
List<Vec3> _views() {
  final random = math.Random(30);
  Vec3 unit(double x, double y, double z) => Vec3(x, y, z).normalizedOrNull!;
  return [
    unit(0, 0, 1),
    unit(0, 0, -1),
    unit(1, 0, 0),
    unit(0, -1, 0.02),
    unit(1, 1, 1),
    unit(-2, 1, 0.5),
    unit(0.3, 0.2, -1),
    unit(1, -1, -0.6),
    for (var i = 0; i < 12; i++)
      unit(
        random.nextDouble() * 2 - 1,
        random.nextDouble() * 2 - 1,
        random.nextDouble() * 2 - 1,
      ),
  ];
}

/// Two unit vectors square to [view] and to each other.
(Vec3, Vec3) _screen(Vec3 view) {
  final seed = view.x.abs() < 0.9 ? _x : _y;
  final e1 = seed.cross(view).normalizedOrNull!;
  return (e1, view.cross(e1));
}

double _size(DiscSolidShape shape) => shape.radius + shape.rise.norm;

/// How far [p] is from the side's whole surface, as a length.
double _offSide(DiscSolidShape shape, Vec3 p) {
  final level = shape.normal.dot(p - shape.centre) / shape.height;
  final off = (p - shape.centre - shape.rise * level).norm;
  final reach = shape.radius * (shape is ConeShape ? 1 - level : 1);
  return (off - reach).abs();
}

void main() {
  for (final MapEntry(key: name, value: shape) in _shapes.entries) {
    group(name, () {
      final size = _size(shape);

      test('a point at a pair is on the side, between the ends', () {
        for (var i = 0; i < 40; i++) {
          final angle = -3 + i * 0.16;
          for (final along in [0.0, 0.25, 0.5, 0.9, 1.0]) {
            final p = shape.sidePoint(angle, along);
            expect(_offSide(shape, p), lessThan(1e-9 * size + 1e-9));
            final level = shape.normal.dot(p - shape.centre) / shape.height;
            expect(level, closeTo(along, 1e-9));
          }
        }
      });

      test('the ends: the rim at 0, the apex or the far rim at 1', () {
        expect(
          (shape.sidePoint(1.1, 0) - shape.rim(1.1)).norm,
          lessThan(1e-9 * size),
        );
        final end = shape is ConeShape
            ? shape.far
            : shape.rim(1.1) + shape.rise;
        expect((shape.sidePoint(1.1, 1) - end).norm, lessThan(1e-9 * size));
        // Past an end is the end.
        expect(shape.sidePoint(1.1, 1.7), shape.sidePoint(1.1, 1));
        expect(shape.sidePoint(1.1, -0.4), shape.sidePoint(1.1, 0));
      });

      test('the normal is square to the side and points out', () {
        for (var i = 0; i < 24; i++) {
          final angle = -3 + i * 0.27;
          final n = shape.sideNormal(angle);
          final along =
              shape.sidePoint(angle, 0.8) - shape.sidePoint(angle, 0.1);
          final round =
              shape.sidePoint(angle + 1e-6, 0.3) -
              shape.sidePoint(angle - 1e-6, 0.3);
          expect(n.dot(along).abs(), lessThan(1e-9 * n.norm * along.norm));
          // A difference of two places a million units out keeps few digits.
          expect(n.dot(round).abs(), lessThan(1e-3 * n.norm * round.norm));
          final inside = shape.centre + shape.rise * 0.3;
          expect(n.dot(shape.sidePoint(angle, 0.3) - inside), greaterThan(0));
        }
      });

      test('a pointer through a point of the side reads that point', () {
        for (final view in _views()) {
          for (var i = 0; i < 12; i++) {
            final angle = -3 + i * 0.52;
            for (final along in [0.15, 0.5, 0.85]) {
              final p = shape.sidePoint(angle, along);
              final facing = shape.sideNormal(angle).dot(view);
              if (facing.abs() < 0.05 * shape.sideNormal(angle).norm) {
                continue;
              }
              final read = shape.sideUnder(
                p + view * (0.37 * size),
                view,
                facing: facing > 0,
              );
              expect(read, isNotNull);
              final back = shape.sidePoint(read!.angle!, read.along!);
              expect((back - p).norm, lessThan(1e-6 * size), reason: '$view');
              // A tap there is the side's exactly when it faces the viewer.
              final tapped = shape.sideFacing(p, view);
              if (facing > 0) {
                expect(tapped, isNotNull);
                expect(
                  (shape.sidePoint(tapped!.angle, tapped.along) - p).norm,
                  lessThan(1e-6 * size),
                );
              } else if (tapped != null) {
                expect(
                  shape.sideNormal(tapped.angle).dot(view),
                  greaterThan(0),
                );
              }
            }
          }
        }
      });

      test('the two parts under one pointer are the two meets', () {
        final view = const Vec3(1, 0.2, 0.3).normalizedOrNull!;
        final through = shape.centre + shape.rise * 0.4;
        final front = shape.sideUnder(through, view, facing: true)!;
        final back = shape.sideUnder(through, view, facing: false)!;
        final p = shape.sidePoint(front.angle!, front.along!);
        final q = shape.sidePoint(back.angle!, back.along!);
        if ((p - q).norm < 1e-9 * size) {
          // The view looks into this cone: one meet, and no other part.
          expect(shape, isA<ConeShape>());
          return;
        }
        expect(shape.sideNormal(front.angle!).dot(view), greaterThan(0));
        expect(shape.sideNormal(back.angle!).dot(view), lessThan(0));
        // Both on the pointer's line.
        for (final at in [p, q]) {
          final off = at - through;
          expect((off - view * off.dot(view)).norm, lessThan(1e-6 * size));
        }
        expect((p - q).dot(view), greaterThan(0));
      });

      test('a pointer swept across the picture never makes the point jump', () {
        const steps = 4000;
        for (final view in _views()) {
          final (e1, e2) = _screen(view);
          final middle = shape.centre + shape.rise * 0.5;
          for (final facing in [true, false]) {
            for (var line = 0; line < 8; line++) {
              final turn = line * math.pi / 8 + 0.1;
              final along = e1 * math.cos(turn) + e2 * math.sin(turn);
              final across = e2 * math.cos(turn) - e1 * math.sin(turn);
              final shift = across * (size * (line.isEven ? 0.07 : -0.21));
              double? angle;
              double? share;
              Vec3? last;
              for (var k = 0; k <= steps; k++) {
                final s = (k / steps - 0.5) * 3 * size;
                final read = shape.sideUnder(
                  middle + shift + along * s,
                  view,
                  facing: facing,
                );
                if (read == null) {
                  continue;
                }
                angle = read.angle ?? angle ?? 0;
                share = read.along ?? share ?? 0.5;
                final at = shape.sidePoint(angle, share);
                expect(share, inInclusiveRange(0, 1));
                if (last != null) {
                  // A step of the pointer is 0.00075 of the size. At the
                  // outline the point moves as its square root. Measured
                  // as the picture shows it: depth is not seen.
                  final moved = at - last;
                  expect(
                    (moved - view * moved.dot(view)).norm,
                    lessThan(0.12 * size),
                    reason: 'view $view, facing $facing, line $line, step $k',
                  );
                }
                last = at;
              }
            }
          }
        }
      });

      test('a pointer past a rim leaves the point on it, at its angle', () {
        final view = const Vec3(1, -0.3, 0.1).normalizedOrNull!;
        final p = shape.sidePoint(0.4, 0.3);
        final facing = shape.sideNormal(0.4).dot(view) > 0;
        final down = shape.sidePoint(0.4, 0) - shape.sidePoint(0.4, 1);
        final read = shape.sideUnder(p + down * 0.6, view, facing: facing)!;
        expect(read.along, 0);
        expect(read.angle, closeTo(0.4, 1e-9));
      });
    });
  }

  test('a pointer beyond a cone\'s apex is the apex, and says no angle', () {
    final cone = _shapes['right cone']! as ConeShape;
    final view = const Vec3(1, 0, 0.1).normalizedOrNull!;
    final read = cone.sideUnder(
      cone.apex + const Vec3(0, 0.5, 20),
      view,
      facing: true,
    )!;
    expect(read.along, 1);
    expect(read.angle, isNull);
  });

  test('a cylinder seen along its axis: the pointer says an angle only', () {
    final cylinder = _shapes['right cylinder']!;
    final read = cylinder.sideUnder(
      const Vec3(3, 4, 500),
      const Vec3(0, 0, 1),
      facing: true,
    )!;
    expect(read.along, isNull);
    expect(read.angle, closeTo(math.atan2(4, 3), 1e-12));
    // And a tap there is on an end, not on the side.
    expect(
      cylinder.sideFacing(const Vec3(3, 4, 500), const Vec3(0, 0, 1)),
      isNull,
    );
  });

  test('a cone seen from above its apex is all side; from below, none', () {
    final cone = _shapes['right cone']!;
    final above = cone.sideFacing(const Vec3(10, 5, 500), const Vec3(0, 0, 1))!;
    expect(
      (cone.sidePoint(above.angle, above.along) -
              Vec3(10, 5, 80 * (1 - math.sqrt(125) / 30)))
          .norm,
      lessThan(1e-9),
    );
    expect(
      cone.sideFacing(const Vec3(10, 5, 500), const Vec3(0, 0, -1)),
      isNull,
    );
    // Beside it, nothing.
    expect(
      cone.sideFacing(const Vec3(40, 5, 500), const Vec3(0, 0, 1)),
      isNull,
    );
  });

  test('a tap on a flat end of a cylinder is not on its side', () {
    final cylinder = _shapes['right cylinder']!;
    final view = const Vec3(1, 0, 1).normalizedOrNull!;
    // Through the middle of the far end.
    expect(cylinder.sideFacing(const Vec3(0, 0, 80), view), isNull);
    // Through the side, half way up.
    final side = cylinder.sideFacing(const Vec3(30, 0, 40), view)!;
    expect(side.along, closeTo(0.5, 1e-12));
    expect(side.angle, closeTo(0, 1e-12));
  });

  test('a flat solid has no side to read', () {
    const flat = ConeShape(Vec3(0, 0, 0), _x, _y, 30, Vec3(10, 0, 0));
    expect(flat.sideFacing(const Vec3(1, 1, 5), const Vec3(0, 0, 1)), isNull);
    expect(
      flat.sideUnder(const Vec3(1, 1, 5), const Vec3(0, 0, 1), facing: true),
      isNull,
    );
    // The point at a pair is still a point.
    expect(flat.sidePoint(0, 0.5), const Vec3(20, 0, 0));
  });
}
