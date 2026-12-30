// Intent 015: the region in which a plane cuts a cone or a cylinder.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/proj_point.dart';
import 'package:regula/domain/projective/space/plane_frame.dart';
import 'package:regula/domain/projective/space/round_section.dart';

ConeShape _cone(double r, Vec3 apex, {Vec3 centre = Vec3.zero}) =>
    ConeShape(centre, Vec3.unitX, Vec3.unitY, r, apex - centre);

CylinderShape _cylinder(double r, Vec3 far, {Vec3 centre = Vec3.zero}) =>
    CylinderShape(centre, Vec3.unitX, Vec3.unitY, r, far - centre);

/// The plane through [origin] with [normal], its axes turned by [turn]
/// so that nothing leans on them being the world's.
PlaneFrame _plane(Vec3 origin, Vec3 normal, {double turn = 0.7}) {
  final level = PlaneFrame.horizontal(origin, normal)!;
  final cos = math.cos(turn);
  final sin = math.sin(turn);
  return PlaneFrame(
    origin,
    level.u * cos + level.v * sin,
    level.v * cos - level.u * sin,
  );
}

/// The area by the solid's own account: the stretch of each of many
/// parallel lines of the plane that is inside it. Shares nothing with
/// the cut.
double _areaBySpans(DiscSolidShape solid, PlaneFrame frame, RoundCut cut) {
  final ys = [for (final p in cut.outline(1e-9)) p.y];
  final low = ys.reduce(math.min);
  final high = ys.reduce(math.max);
  // Past what the cut claims, so that a cut too small is caught.
  final from = low - (high - low) * 0.05;
  final to = high + (high - low) * 0.05;
  const lines = 4000;
  final step = (to - from) / lines;
  var sum = 0.0;
  for (var i = 0; i < lines; i++) {
    final span = solid.span(
      frame.lift(Vec2(0, from + (i + 0.5) * step)),
      frame.u,
    );
    if (span != null) {
      sum += (span.$2 - span.$1) * step;
    }
  }
  return sum;
}

/// How far [p] is from the side of [solid], measured level with its
/// base, or infinity past an end.
double _offSide(DiscSolidShape solid, Vec3 p) {
  final level = solid.normal.dot(p - solid.centre) / solid.height;
  if (level < -1e-9 || level > 1 + 1e-9) {
    return double.infinity;
  }
  final reach = solid is ConeShape ? 1 - level : 1.0;
  final off = p - solid.centre - solid.rise * level;
  return (off.norm - solid.radius * reach).abs();
}

void _expectSound(DiscSolidShape solid, PlaneFrame frame, RoundCut cut) {
  final size = solid.radius + solid.rise.norm;
  for (var i = 0; i < cut.edges.length; i++) {
    final next = cut.edges[(i + 1) % cut.edges.length];
    expect(cut.edges[i].end, next.start, reason: 'the boundary is closed');
  }
  for (final arc in cut.arcs) {
    for (final p in arc.polyline(size * 1e-3)) {
      expect(_offSide(solid, frame.lift(p)), lessThan(1e-9 * size));
    }
  }
  for (final edge in cut.edges.whereType<CutChord>()) {
    // A chord is in the solid from end to end.
    for (final t in const [0.25, 0.5, 0.75]) {
      final p = frame.lift(edge.start.lerp(edge.end, t));
      final level = solid.normal.dot(p - solid.centre) / solid.height;
      final reach = solid is ConeShape ? 1 - level : 1.0;
      final off = p - solid.centre - solid.rise * level;
      expect(level, inInclusiveRange(-1e-9, 1 + 1e-9));
      expect(off.norm, lessThanOrEqualTo(solid.radius * reach + 1e-9 * size));
    }
  }
}

void main() {
  final slant = 1 / math.sqrt2;

  group('the acceptance fixtures', () {
    test('a cylinder at 45°, clear of both ends: an ellipse of area '
        'π r² √2', () {
      final cylinder = _cylinder(3, const Vec3(0, 0, 20));
      final frame = _plane(const Vec3(0, 0, 10), Vec3(slant, 0, slant));
      final cut = cutDiscSolid(cylinder, frame)!;
      expect(cut.kind, RoundCutKind.ellipse);
      expect((cut.cutsBase, cut.cutsFarEnd), (false, false));
      expect(cut.edges.single, isA<CutArc>());
      expect(cut.area, closeTo(9 * math.pi * math.sqrt2, 1e-11));
      // The semi-axes r and r√2, about the middle of the axis.
      final centre = frame.pull(const Vec3(0, 0, 10));
      final reach = [for (final p in cut.outline(1e-7)) p.distanceTo(centre)];
      expect(reach.reduce(math.min), closeTo(3, 1e-4));
      expect(reach.reduce(math.max), closeTo(3 * math.sqrt2, 1e-4));
    });

    test('a cone parallel to a line of its side, through the base\'s '
        'centre: a parabola of area 2√2⁄3 r²', () {
      final cone = _cone(5, const Vec3(0, 0, 5));
      final frame = _plane(Vec3.zero, Vec3(slant, 0, slant));
      final cut = cutDiscSolid(cone, frame)!;
      expect(cut.kind, RoundCutKind.parabola);
      expect(cut.cutsBase, isTrue);
      expect(cut.arcs, hasLength(1));
      expect(cut.area, closeTo(2 * math.sqrt2 / 3 * 25, 1e-11));
      // The chord is a diameter of the base.
      final chord = cut.edges.whereType<CutChord>().single;
      expect(chord.start.distanceTo(chord.end), closeTo(10, 1e-12));
    });

    test('a cone through its axis: a triangle of area r²', () {
      final cone = _cone(5, const Vec3(0, 0, 5));
      final frame = _plane(Vec3.zero, Vec3.unitX);
      final cut = cutDiscSolid(cone, frame)!;
      expect(cut.kind, RoundCutKind.triangle);
      expect(cut.arcs, isEmpty);
      expect(cut.edges, hasLength(3));
      expect(cut.area, closeTo(25, 1e-12));
      final top = frame.pull(const Vec3(0, 0, 5));
      expect(cut.edges.first.start.distanceTo(top), lessThan(1e-12));
    });
  });

  group('each shape, right and leaning', () {
    for (final (name, lean) in [
      ('right', Vec3.zero),
      ('leaning', const Vec3(1.5, -0.75, 0)),
    ]) {
      final cone = _cone(3, const Vec3(0, 0, 6) + lean);
      final cylinder = _cylinder(3, const Vec3(0, 0, 6) + lean);

      void check(
        DiscSolidShape solid,
        PlaneFrame frame,
        RoundCutKind kind, {
        required int arcs,
        required bool base,
        required bool far,
      }) {
        final cut = cutDiscSolid(solid, frame);
        expect(cut, isNotNull);
        expect(cut!.kind, kind);
        expect(cut.arcs, hasLength(arcs));
        expect((cut.cutsBase, cut.cutsFarEnd), (base, far));
        _expectSound(solid, frame, cut);
        expect(
          _areaBySpans(solid, frame, cut),
          closeTo(cut.area, 1e-3 * cut.area),
        );
      }

      test('$name: level with the base is a circle', () {
        final level = _plane(const Vec3(0, 0, 2), Vec3.unitZ);
        check(
          cone,
          level,
          RoundCutKind.circle,
          arcs: 1,
          base: false,
          far: false,
        );
        expect(cutDiscSolid(cone, level)!.area, closeTo(4 * math.pi, 1e-12));
        check(
          cylinder,
          level,
          RoundCutKind.circle,
          arcs: 1,
          base: false,
          far: false,
        );
      });

      test('$name: aslant through the side only is an ellipse', () {
        final frame = _plane(
          const Vec3(0, 0, 3) + lean * 0.5,
          const Vec3(0.3, 0.1, 1),
        );
        for (final solid in [cone, cylinder]) {
          check(
            solid,
            frame,
            RoundCutKind.ellipse,
            arcs: 1,
            base: false,
            far: false,
          );
        }
      });

      test('$name: a cone\'s ellipse, parabola and hyperbola closed by the '
          'base', () {
        check(
          cone,
          _plane(const Vec3(1, 0, 0), const Vec3(0.6, 0, 1)),
          RoundCutKind.ellipse,
          arcs: 1,
          base: true,
          far: false,
        );
        // Through the base's centre, along the line of the side from the
        // rim at (−3, 0, 0) to the apex and along the rim's tangent there.
        final side = cone.apex - const Vec3(-3, 0, 0);
        check(
          cone,
          _plane(Vec3.zero, Vec3.unitY.cross(side)),
          RoundCutKind.parabola,
          arcs: 1,
          base: true,
          far: false,
        );
        check(
          cone,
          _plane(const Vec3(1, 0, 0), Vec3.unitX),
          RoundCutKind.hyperbola,
          arcs: 1,
          base: true,
          far: false,
        );
      });

      test('$name: a cylinder\'s ellipse cut by the base, by the far end, '
          'and by both', () {
        check(
          cylinder,
          _plane(const Vec3(0, 0, 0.5), const Vec3(0.5, 0, 1)),
          RoundCutKind.ellipse,
          arcs: 1,
          base: true,
          far: false,
        );
        check(
          cylinder,
          _plane(const Vec3(0, 0, 5.5) + lean, const Vec3(0.5, 0, 1)),
          RoundCutKind.ellipse,
          arcs: 1,
          base: false,
          far: true,
        );
        check(
          cylinder,
          _plane(const Vec3(0, 0, 3) + lean * 0.5, const Vec3(3, 1, 1)),
          RoundCutKind.ellipse,
          arcs: 2,
          base: true,
          far: true,
        );
      });

      test('$name: through the apex a triangle, along the axis a '
          'parallelogram', () {
        final along = cone.rise.cross(const Vec3(1, 2, 0));
        check(
          cone,
          _plane(const Vec3(0.5, 0, 0) + cone.rise, along),
          RoundCutKind.hyperbola,
          arcs: 1,
          base: true,
          far: false,
        );
        check(
          cone,
          _plane(cone.apex, along),
          RoundCutKind.triangle,
          arcs: 0,
          base: true,
          far: false,
        );
        check(
          cylinder,
          _plane(const Vec3(0.5, 0, 0), along),
          RoundCutKind.parallelogram,
          arcs: 0,
          base: true,
          far: true,
        );
      });
    }
  });

  group('misses and touches', () {
    final cone = _cone(3, const Vec3(0, 0, 4));
    final cylinder = _cylinder(3, const Vec3(0, 0, 4));

    test('a plane beside, above or below has no section', () {
      for (final solid in [cone, cylinder]) {
        for (final frame in [
          _plane(const Vec3(3.1, 0, 0), Vec3.unitX),
          _plane(const Vec3(0, 0, 4.1), Vec3.unitZ),
          _plane(const Vec3(0, 0, -0.1), Vec3.unitZ),
          _plane(const Vec3(0, 0, -4), const Vec3(1, 0, 1)),
        ]) {
          expect(cutDiscSolid(solid, frame), isNull);
        }
      }
    });

    test('a plane that would cut only the other half of the double cone '
        'has none', () {
      expect(
        cutDiscSolid(cone, _plane(const Vec3(0, 0, 6), const Vec3(1, 0, 3))),
        isNull,
      );
    });

    test('a plane that touches has none: at the apex, at the rim, along '
        'a line of the side', () {
      expect(cutDiscSolid(cone, _plane(cone.apex, Vec3.unitZ)), isNull);
      expect(
        cutDiscSolid(cone, _plane(cone.apex, const Vec3(4, 0, 3))),
        isNull,
      );
      expect(
        cutDiscSolid(
          cylinder,
          _plane(const Vec3(3, 0, 0), const Vec3(1, 0, -1)),
        ),
        isNull,
      );
      expect(
        cutDiscSolid(cylinder, _plane(const Vec3(3, 0, 0), Vec3.unitX)),
        isNull,
      );
    });

    test('a flat solid has none, and no conic', () {
      final flat = _cone(3, const Vec3(1, 1, 0));
      final frame = _plane(Vec3.zero, Vec3.unitX);
      expect(cutDiscSolid(flat, frame), isNull);
      expect(discSolidConic(flat, frame), isNull);
    });
  });

  group('what counts as exact, from both sides', () {
    final cone = _cone(3, const Vec3(0, 0, 4));
    final cylinder = _cylinder(3, const Vec3(0, 0, 4));

    test('through the apex', () {
      RoundCut at(double off) =>
          cutDiscSolid(cone, _plane(Vec3(off, 0, 0), Vec3.unitX))!;
      expect(at(1e-15).kind, RoundCutKind.triangle);
      for (final off in const [1e-3, 1e-6, 1e-9, -1e-6]) {
        expect(at(off).kind, RoundCutKind.hyperbola, reason: '$off');
        // And it goes to the triangle.
        expect(at(off).area, closeTo(12, 20 * off.abs() + 1e-5));
      }
    });

    test('along a cylinder\'s axis', () {
      RoundCut at(double tilt) => cutDiscSolid(
        cylinder,
        _plane(const Vec3(0, 0, 2), Vec3(1, 0, tilt)),
      )!;
      expect(at(1e-15).kind, RoundCutKind.parallelogram);
      for (final tilt in const [1e-3, 1e-6, 1e-9]) {
        final cut = at(tilt);
        expect(cut.kind, RoundCutKind.ellipse, reason: '$tilt');
        expect(cut.arcs, hasLength(2));
        expect(cut.area, closeTo(24, 1e-4), reason: '$tilt');
      }
    });

    test('in an end', () {
      for (final (solid, height) in [
        (cone, 0.0),
        (cylinder, 0.0),
        (cylinder, 4.0),
      ]) {
        final out = height == 0 ? -1.0 : 1.0;
        final end = cutDiscSolid(
          solid,
          _plane(Vec3(0, 0, height + out * 1e-15), Vec3.unitZ),
        );
        expect(end?.kind, RoundCutKind.circle);
        expect(end!.area, closeTo(9 * math.pi, 1e-11));
        expect(
          cutDiscSolid(
            solid,
            _plane(Vec3(0, 0, height + out * 1e-6), Vec3.unitZ),
          ),
          isNull,
        );
      }
    });

    test('a parabola and a circle are named only when they are', () {
      RoundCutKind parallelTo(double tilt) =>
          cutDiscSolid(cone, _plane(Vec3.zero, Vec3(4, 0, 3 + tilt)))!.kind;
      expect(parallelTo(0), RoundCutKind.parabola);
      expect(parallelTo(1e-6), RoundCutKind.ellipse);
      expect(parallelTo(-1e-6), RoundCutKind.hyperbola);

      RoundCutKind level(double tilt) => cutDiscSolid(
        cylinder,
        _plane(const Vec3(0, 0, 2), Vec3(tilt, 0, 1)),
      )!.kind;
      expect(level(1e-15), RoundCutKind.circle);
      expect(level(1e-3), RoundCutKind.ellipse);
    });

    test('a leaning cylinder has a second family of circles', () {
      // Mirrored in the plane square to its axis, the base is a circle
      // again, and not a level one.
      final leaning = _cylinder(1, const Vec3(4, 0, 8));
      final axis = leaning.rise.normalizedOrNull!;
      final mirrored = Vec3.unitZ - axis * (2 * Vec3.unitZ.dot(axis));
      final cut = cutDiscSolid(leaning, _plane(const Vec3(2, 0, 4), mirrored))!;
      expect(cut.kind, RoundCutKind.circle);
      expect(cut.area, closeTo(math.pi, 1e-11));
    });
  });

  group('the conic of the whole side', () {
    test('holds the curved edges, and is there when the plane misses', () {
      final cone = _cone(3, const Vec3(1, 0, 4));
      final frame = _plane(const Vec3(0.5, 0, 0), const Vec3(1, 0.2, 0.3));
      final conic = discSolidConic(cone, frame)!;
      for (final p in cutDiscSolid(cone, frame)!.arcs.single.polyline(0.01)) {
        expect(conic.containsPoint(ProjPoint.real(p.x, p.y, 1)), isTrue);
      }
      final missing = _plane(const Vec3(0, 0, -1), const Vec3(0.1, 0, 1));
      expect(cutDiscSolid(cone, missing), isNull);
      expect(discSolidConic(cone, missing)!.isDegenerate(), isFalse);
    });

    test('is a pair of lines through the apex and along the axis', () {
      final cone = _cone(3, const Vec3(0, 0, 4));
      expect(
        discSolidConic(cone, _plane(Vec3.zero, Vec3.unitX))!.isDegenerate(),
        isTrue,
      );
      final cylinder = _cylinder(3, const Vec3(0, 0, 4));
      expect(
        discSolidConic(
          cylinder,
          _plane(const Vec3(1, 0, 0), Vec3.unitX),
        )!.isDegenerate(),
        isTrue,
      );
    });
  });

  group('a conic piece', () {
    test('the ratio is Archimedes\' at 1, and one function through it', () {
      expect(conicCapRatio(1), closeTo(2 / 3, 1e-16));
      // A quarter and an eighth of a unit disc: ½(φ − sin φ) over the
      // triangle on its chord and its two tangents.
      for (final turn in [math.pi / 2, math.pi / 4]) {
        final cap = (turn - math.sin(turn)) / 2;
        final triangle = math.pow(math.sin(turn / 2), 3) / math.cos(turn / 2);
        expect(
          conicCapRatio(math.cos(turn / 2)),
          closeTo(cap / triangle, 1e-14),
        );
      }
      // The series and the closed forms where they hand over.
      for (final w in const [0.9, 1.1]) {
        expect(conicCapRatio(w - 1e-9), closeTo(conicCapRatio(w + 1e-9), 1e-8));
      }
      expect(conicCapRatio(1e6), closeTo(1, 1e-9));
    });

    test('splitting keeps the curve and the area', () {
      for (final w in const [0.3, 1.0, 40.0]) {
        final piece = ConicPiece(
          const Vec2(0, 0),
          const Vec2(3, 4),
          const Vec2(6, 1),
          w,
        );
        final (a, b) = piece.split();
        final kept =
            a.signedCap +
            b.signedCap +
            (a.end - piece.start).cross(piece.end - piece.start) / 2;
        expect(kept, closeTo(piece.signedCap, 1e-12));
        expect(
          a.end.distanceTo((piece.start + piece.end) / 2),
          closeTo(piece.rise, 1e-12),
        );
      }
    });
  });

  test('the farthest point in a direction: what a fine walk of the outline '
      'finds, for every shape', () {
    final cone = _cone(3, const Vec3(1, 0, 4));
    final cylinder = _cylinder(3, const Vec3(1, 0, 4));
    for (final (solid, origin, normal) in [
      (cone, const Vec3(0, 0, 1), const Vec3(0.3, 0, 1)),
      (cone, const Vec3(0.5, 0, 0), const Vec3(1, 0.2, 0.3)),
      (cone, const Vec3(1.001, 0, 4), const Vec3(1, 0, 0)),
      (cone, const Vec3(1, 0, 4), const Vec3(1, 0, 0)),
      (cylinder, const Vec3(0.5, 0, 2), const Vec3(0.4, 0, 1)),
      (cylinder, const Vec3(0.5, 0, 2), const Vec3(3, 0, 1)),
    ]) {
      final cut = cutDiscSolid(solid, _plane(origin, normal))!;
      final outline = cut.outline(1e-7);
      for (var i = 0; i < 48; i++) {
        final angle = i * math.pi / 24;
        final direction = Vec2(math.cos(angle), math.sin(angle)) * 2.5;
        final most = outline.map(direction.dot).reduce(math.max);
        final found = cut.farthest(direction);
        expect(found.dot(direction), closeTo(most, 1e-5));
        expect(found.dot(direction), greaterThanOrEqualTo(most - 1e-12));
        expect(outline.map(found.distanceTo).reduce(math.min), lessThan(5e-3));
      }
    }
  });

  test('a polyline is within its flatness of the curve, near the apex '
      'too', () {
    final cone = _cone(100, const Vec3(0, 0, 150));
    for (final off in const [40.0, 1.0, 1e-3, 1e-6]) {
      final frame = _plane(Vec3(off, 0, 0), Vec3.unitX);
      final cut = cutDiscSolid(cone, frame)!;
      final coarse = cut.outline(0.1);
      expect(coarse.length, lessThan(400), reason: '$off');
      final fine = cut.arcs.single.polyline(1e-4);
      double toCoarse(Vec2 p) {
        var best = double.infinity;
        for (var i = 0; i < coarse.length; i++) {
          final a = coarse[i];
          final d = coarse[(i + 1) % coarse.length] - a;
          final t = d.normSquared == 0
              ? 0.0
              : ((p - a).dot(d) / d.normSquared).clamp(0.0, 1.0);
          best = math.min(best, p.distanceTo(a + d * t));
        }
        return best;
      }

      for (final p in fine) {
        expect(toCoarse(p), lessThan(0.1 + 1e-9), reason: '$off');
      }
    }
  });

  test('random solids and planes: on the surface, closed, and of the area '
      'the solid says', () {
    final random = math.Random(15);
    double between(double a, double b) => a + (b - a) * random.nextDouble();
    final seen = <(RoundCutKind, int)>{};
    var cuts = 0;
    var misses = 0;
    for (var i = 0; i < 600; i++) {
      // A base in any plane, not only a level one.
      final base = _plane(
        Vec3(between(-50, 50), between(-50, 50), between(-50, 50)),
        Vec3(between(-1, 1), between(-1, 1), between(0.1, 1)),
        turn: between(0, 6),
      );
      final r = between(5, 60);
      final rise =
          base.u * between(-40, 40) +
          base.v * between(-40, 40) +
          base.normal * (between(10, 120) * (random.nextBool() ? 1 : -1));
      final solid = random.nextBool()
          ? ConeShape(base.origin, base.u, base.v, r, rise)
          : CylinderShape(base.origin, base.u, base.v, r, rise);
      final frame = _plane(
        base.origin +
            rise * random.nextDouble() +
            base.u * between(-r, r) +
            base.v * between(-r, r),
        Vec3(between(-1, 1), between(-1, 1), between(-1, 1)),
        turn: between(0, 6),
      );
      final cut = cutDiscSolid(solid, frame);
      if (cut == null) {
        // Then no line of the plane goes into the solid.
        misses++;
        final foot = frame.pull(solid.centre + solid.rise * 0.5);
        final reach = r + rise.norm;
        for (var y = -40; y <= 40; y++) {
          expect(
            solid.span(frame.lift(foot + Vec2(0, reach * y / 40)), frame.u),
            isNull,
          );
        }
        continue;
      }
      cuts++;
      seen.add((cut.kind, cut.edges.length));
      _expectSound(solid, frame, cut);
      if (cut.area > 1) {
        expect(
          _areaBySpans(solid, frame, cut),
          closeTo(cut.area, 2e-3 * cut.area + 0.01),
          reason: 'case $i: ${cut.kind}, ${cut.edges.length} edges',
        );
      }
    }
    expect(cuts, greaterThan(300));
    expect(misses, greaterThan(5));
    expect(
      seen,
      containsAll([
        (RoundCutKind.ellipse, 1),
        (RoundCutKind.ellipse, 2),
        (RoundCutKind.ellipse, 4),
        (RoundCutKind.hyperbola, 2),
      ]),
    );
  });

  // Intent 020: the corners and the straight edges by name.
  group('the length of the boundary', () {
    double relative(double got, double want) => ((got - want) / want).abs();

    test('an arc of a circle is its radius times its turn', () {
      const r = 7.0;
      for (final turn in [1e-3, 0.4, math.pi / 2, 2.0, 3.0]) {
        final half = turn / 2;
        final piece = ConicPiece(
          const Vec2(r, 0),
          Vec2(math.cos(half), math.sin(half)) * (r / math.cos(half)),
          Vec2(math.cos(turn), math.sin(turn)) * r,
          math.cos(half),
        );
        expect(relative(piece.length, r * turn), lessThan(1e-13));
        // The speed is the derivative of the point.
        const h = 1e-6;
        expect(
          piece.speedAt(0.3),
          closeTo(
            piece.pointAt(0.3 + h).distanceTo(piece.pointAt(0.3 - h)) / (2 * h),
            1e-6,
          ),
        );
      }
    });

    test('a cylinder cut level: 2πr', () {
      final cut = cutDiscSolid(
        _cylinder(3, const Vec3(0, 0, 20)),
        _plane(const Vec3(0, 0, 10), Vec3.unitZ),
      )!;
      expect(cut.kind, RoundCutKind.circle);
      expect(relative(cut.perimeter, 6 * math.pi), lessThan(1e-13));
    });

    test('an ellipse, against the complete elliptic integral by the '
        'arithmetic–geometric mean', () {
      // 2π (a² − Σ 2ⁿ⁻¹ cₙ²) ⁄ M(a, b), with c₀² = a² − b².
      double ellipse(double a, double b) {
        final square = a * a;
        var sum = (a * a - b * b) / 2;
        var power = 1.0;
        while ((a - b).abs() > 1e-15 * a) {
          final c = (a - b) / 2;
          (a, b) = ((a + b) / 2, math.sqrt(a * b));
          sum += power * c * c;
          power *= 2;
        }
        return 2 * math.pi * (square - sum) / a;
      }

      expect(ellipse(2, 2), closeTo(4 * math.pi, 1e-14));
      for (final (r, lean) in [(3.0, math.pi / 4), (1.0, 1.4), (40.0, 0.05)]) {
        // Tall enough to clear both ends at any of these leans.
        final cut = cutDiscSolid(
          _cylinder(r, Vec3(0, 0, 40 * r)),
          _plane(Vec3(0, 0, 20 * r), Vec3(math.sin(lean), 0, math.cos(lean))),
        )!;
        expect(cut.kind, RoundCutKind.ellipse);
        expect(
          relative(cut.perimeter, ellipse(r / math.cos(lean), r)),
          lessThan(1e-12),
        );
      }
    });

    test('a parabola closed by a diameter, against its closed form', () {
      final cut = cutDiscSolid(
        _cone(5, const Vec3(0, 0, 5)),
        _plane(Vec3.zero, Vec3(slant, 0, slant)),
      )!;
      expect(cut.kind, RoundCutKind.parabola);
      // In the plane the curve is d = (25 − y²) ⁄ (5√2) over the chord
      // y from −5 to 5: a parabola y² = 2p·(h − d) with p = 5√2⁄2.
      const p = 5 * math.sqrt2 / 2;
      const y = 5.0;
      final slope = y / p;
      final half =
          y / 2 * math.sqrt(1 + slope * slope) +
          p / 2 * math.log(slope + math.sqrt(1 + slope * slope));
      expect(relative(cut.perimeter, 10 + 2 * half), lessThan(1e-13));
      expect(relative(cut.arcs.single.length, 2 * half), lessThan(1e-13));
    });

    test('a sharp hyperbola, against Simpson\'s rule on its own '
        'equation', () {
      // A plane along the axis and a hundredth off it: nearly the two
      // lines of the side, with a turn of that size at the top.
      const off = 0.01;
      final cut = cutDiscSolid(
        _cone(5, const Vec3(0, 0, 50)),
        _plane(const Vec3(off, 0, 0), Vec3.unitX),
      )!;
      expect(cut.kind, RoundCutKind.hyperbola);
      // On the plane z = 50 (1 − √(y² + off²) ⁄ 5): the integrand is
      // √(1 + 100 y² ⁄ (y² + off²)).
      final reach = math.sqrt(25 - off * off);
      double speed(double y) =>
          math.sqrt(1 + 100 * y * y / (y * y + off * off));
      const panels = 2000000;
      final step = 2 * reach / panels;
      var sum = speed(-reach) + speed(reach);
      var lost = 0.0;
      for (var i = 1; i < panels; i++) {
        final term = (i.isOdd ? 4 : 2) * speed(-reach + i * step) - lost;
        final next = sum + term;
        lost = (next - sum) - term;
        sum = next;
      }
      final arc = sum * step / 3;
      expect(relative(cut.arcs.single.length, arc), lessThan(1e-12));
      expect(relative(cut.perimeter, arc + 2 * reach), lessThan(1e-12));
    });

    test('a triangle and a parallelogram: their sides', () {
      final triangle = cutDiscSolid(
        _cone(5, const Vec3(0, 0, 5)),
        _plane(Vec3.zero, Vec3.unitX),
      )!;
      expect(triangle.perimeter, closeTo(10 + 10 * math.sqrt2, 1e-12));
      final strip = cutDiscSolid(
        _cylinder(5, const Vec3(0, 0, 7)),
        _plane(const Vec3(3, 0, 0), Vec3.unitX),
      )!;
      expect(strip.kind, RoundCutKind.parallelogram);
      expect(strip.perimeter, closeTo(2 * 8 + 2 * 7, 1e-12));
    });

    test('a piece of an ellipse closed by the base is its arc and its '
        'chord, and the arc agrees with a fine polyline', () {
      final cut = cutDiscSolid(
        _cylinder(3, const Vec3(1, 0, 20)),
        _plane(const Vec3(0, 0, 1), Vec3(slant, 0, slant)),
      )!;
      expect(cut.cutsBase, isTrue);
      final arc = cut.arcs.single;
      final points = arc.polyline(1e-9);
      var along = 0.0;
      for (var i = 1; i < points.length; i++) {
        along += points[i - 1].distanceTo(points[i]);
      }
      // A polyline is short by about its flatness for each of its parts.
      expect(arc.length, greaterThan(along));
      expect(relative(arc.length, along), lessThan(1e-6));
      final chord = cut.edges.whereType<CutChord>().single;
      expect(
        cut.perimeter,
        closeTo(arc.length + chord.start.distanceTo(chord.end), 1e-12),
      );
    });
  });

  group('the names of a cut\'s corners and straight edges', () {
    double offRim(DiscSolidShape solid, PlaneFrame frame, Vec2 p, bool far) {
      final at = frame.lift(p);
      final centre = far ? solid.far : solid.centre;
      return math.max(
        ((at - centre).norm - solid.radius).abs(),
        solid.normal.dot(at - centre).abs(),
      );
    }

    test('a cone cut by its base: two corners on the rim, and the chord '
        'between them in their order', () {
      final cone = _cone(1, const Vec3(0.3, 0.2, 2));
      final frame = _plane(const Vec3(0.2, 0, 0.5), const Vec3(1, 0.3, 0.4));
      final cut = cutDiscSolid(cone, frame)!;
      final a = cut.rimCorner(0)!;
      final b = cut.rimCorner(1)!;
      expect(a.distanceTo(b), greaterThan(0.5));
      expect(offRim(cone, frame, a, false), lessThan(1e-12));
      expect(offRim(cone, frame, b, false), lessThan(1e-12));
      expect(cut.sideEnds(CutChord.baseChord), (a, b));
      expect(cut.rimCorner(0, far: true), isNull);
      expect(cut.sideEnds(CutChord.farChord), isNull);
      expect(cut.sideEnds(CutChord.sideLine0), isNull);
      expect(cut.sideEnds(CutChord.sideLine1), isNull);
    });

    test('a whole ellipse has none', () {
      final cut = cutDiscSolid(
        _cylinder(1, const Vec3(0, 0, 4)),
        _plane(const Vec3(0, 0, 2), const Vec3(0.2, 0.1, 1)),
      )!;
      expect(cut.rimCorner(0), isNull);
      expect(cut.rimCorner(1), isNull);
      for (var side = 0; side < 4; side++) {
        expect(cut.sideEnds(side), isNull);
      }
    });

    test('a triangle: each line of the side runs from its rim corner to '
        'the apex', () {
      const apex = Vec3(0.4, -0.2, 2);
      final cone = _cone(1, apex);
      final frame = _plane(apex, const Vec3(1, 0.5, 0.1));
      final cut = cutDiscSolid(cone, frame)!;
      expect(cut.kind, RoundCutKind.triangle);
      final top = frame.pull(apex);
      for (var k = 0; k < 2; k++) {
        final (from, to) = cut.sideEnds(CutChord.sideLine0 + k)!;
        expect(from, cut.rimCorner(k));
        expect(to.distanceTo(top), lessThan(1e-12));
      }
      expect(cut.sideEnds(CutChord.baseChord), (
        cut.rimCorner(0),
        cut.rimCorner(1),
      ));
    });

    test('a parallelogram: each line of the side joins the two rims\' '
        'corners of one number', () {
      const far = Vec3(0.5, 0.3, 3);
      final cylinder = _cylinder(1, far);
      // Along the axis direction, off the axis.
      final frame = _plane(
        const Vec3(0.3, 0, 0),
        far.cross(const Vec3(0.2, 1, 0)),
      );
      final cut = cutDiscSolid(cylinder, frame)!;
      expect(cut.kind, RoundCutKind.parallelogram);
      final rise = Vec2(far.dot(frame.u), far.dot(frame.v));
      for (var k = 0; k < 2; k++) {
        final base = cut.rimCorner(k)!;
        final top = cut.rimCorner(k, far: true)!;
        expect(offRim(cylinder, frame, base, false), lessThan(1e-12));
        expect(offRim(cylinder, frame, top, true), lessThan(1e-12));
        expect(top.distanceTo(base + rise), lessThan(1e-12));
        expect(cut.sideEnds(CutChord.sideLine0 + k), (base, top));
      }
      expect(cut.sideEnds(CutChord.farChord), (
        cut.rimCorner(0, far: true),
        cut.rimCorner(1, far: true),
      ));
    });

    test('a cylinder cut by both ends has four corners, each on its rim', () {
      final cylinder = _cylinder(1, const Vec3(0.2, 0, 1));
      final frame = _plane(const Vec3(0, 0, 0.5), const Vec3(1, 0.2, 0.3));
      final cut = cutDiscSolid(cylinder, frame)!;
      expect(cut.cutsBase && cut.cutsFarEnd, isTrue);
      final corners = <Vec2>[];
      for (final far in [false, true]) {
        for (var k = 0; k < 2; k++) {
          final p = cut.rimCorner(k, far: far)!;
          expect(offRim(cylinder, frame, p, far), lessThan(1e-12));
          corners.add(p);
        }
      }
      for (var i = 0; i < 4; i++) {
        for (var j = i + 1; j < 4; j++) {
          expect(corners[i].distanceTo(corners[j]), greaterThan(0.1));
        }
      }
    });

    test('while the plane turns, a rim\'s corner keeps its number: it '
        'moves with the plane and is gone before the two could change '
        'places', () {
      final random = math.Random(15);
      for (var trial = 0; trial < 40; trial++) {
        final far = Vec3(
          random.nextDouble() - 0.5,
          random.nextDouble() - 0.5,
          1 + random.nextDouble(),
        );
        final solid = trial.isEven ? _cone(1, far) : _cylinder(1, far);
        // Turned about a line through this point, all the way round,
        // through level with the base twice.
        final through = Vec3(
          0.6 * (random.nextDouble() - 0.5),
          0.6 * (random.nextDouble() - 0.5),
          0.1 + 0.3 * random.nextDouble(),
        );
        final spin = 2 * math.pi * random.nextDouble();
        const steps = 4000;
        var seen = 0;
        var gone = 0;
        Vec3? last0;
        Vec3? last1;
        for (var i = 0; i <= steps; i++) {
          final tilt = 2 * math.pi * i / steps + 0.001;
          final normal = Vec3(
            math.sin(tilt) * math.cos(spin),
            math.sin(tilt) * math.sin(spin),
            math.cos(tilt),
          );
          final frame = PlaneFrame.horizontal(through, normal)!;
          final cut = cutDiscSolid(solid, frame);
          final p0 = cut?.rimCorner(0);
          final p1 = cut?.rimCorner(1);
          expect(p0 == null, p1 == null);
          if (p0 == null || p1 == null) {
            gone++;
            last0 = null;
            last1 = null;
            continue;
          }
          seen++;
          final now0 = frame.lift(p0);
          final now1 = frame.lift(p1);
          if (last0 != null && last1 != null) {
            // Nearer where it was than where the other was.
            expect(
              now0.distanceTo(last0),
              lessThan(now0.distanceTo(last1)),
              reason: 'trial $trial, step $i',
            );
            expect(now1.distanceTo(last1), lessThan(now1.distanceTo(last0)));
          }
          last0 = now0;
          last1 = now1;
        }
        expect(seen, greaterThan(steps ~/ 4));
        expect(gone, greaterThan(0));
      }
    });
  });
}
