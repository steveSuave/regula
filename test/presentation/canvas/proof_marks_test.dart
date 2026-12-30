import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/rational.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/prover/fact_naming.dart';
import 'package:regula/domain/prover/predicate.dart';
import 'package:regula/presentation/canvas/proof_marks.dart';

/// Intent 014, requirement 1: each kind of statement has its mark, and
/// a mark needs no object under it. The points below are in no
/// construction and have no segment, line or circle between them.
void main() {
  FreePoint p(String id, double x, double y) =>
      FreePoint(id: id, position: Vec2(x, y));

  List<ProofMark> marks(
    PredicateKind kind,
    List<GeoPoint> points, {
    Rational? value,
  }) => proofMarks(Predicate(kind, points, value: value));

  List<StrokeMark> strokes(List<ProofMark> all, [StatementSide? side]) => [
    for (final mark in all.whereType<StrokeMark>())
      if (side == null || mark.side == side) mark,
  ];

  double sector(ArcMark arc) {
    final u = arc.toward1 - arc.vertex, v = arc.toward2 - arc.vertex;
    return math.acos((u.dot(v) / (u.norm * v.norm)).clamp(-1.0, 1.0));
  }

  const first = StatementSide.first;
  const second = StatementSide.second;

  test('collinear: one line through the outer points, run past them', () {
    final all = marks(PredicateKind.coll, [
      p('b', 1, 1),
      p('a', 0, 0),
      p('c', 3, 3),
    ]);
    final line = all.single as StrokeMark;
    expect({line.from, line.to}, {const Vec2(0, 0), const Vec2(3, 3)});
    expect(line.overshoot, isTrue);
    expect(line.side, first);
  });

  test('parallel: both lines, arrowheads the same way', () {
    final all = marks(PredicateKind.para, [
      p('a', 0, 0),
      p('b', 2, 0),
      // Named against the first line's direction.
      p('c', 5, 1),
      p('d', 3, 1),
    ]);
    final [ab, cd] = strokes(all);
    expect(ab.arrow && cd.arrow, isTrue);
    expect((ab.side, cd.side), (first, second));
    expect((ab.to - ab.from).dot(cd.to - cd.from), greaterThan(0));
  });

  test('perpendicular: both lines and a square where they cross, with a '
      'dash on to the crossing when it is beyond a segment', () {
    final all = marks(PredicateKind.perp, [
      p('a', 0, 0),
      p('b', 4, 0),
      p('c', 1, 1),
      p('d', 1, 3),
    ]);
    final square = all.whereType<SquareMark>().single;
    expect(square.vertex.closeTo(const Vec2(1, 0)), isTrue);
    expect(
      (square.toward1 - square.vertex).dot(square.toward2 - square.vertex),
      closeTo(0, 1e-12),
    );
    final dashed = strokes(all).where((s) => s.dashed).single;
    expect(dashed.side, second);
    expect({dashed.from, dashed.to}, {const Vec2(1, 1), const Vec2(1, 0)});
    expect(strokes(all).where((s) => !s.dashed), hasLength(2));
  });

  test('equal lengths: both segments, one tick each, one per side', () {
    final all = marks(PredicateKind.cong, [
      p('a', 0, 0),
      p('b', 1, 0),
      p('c', 5, 5),
      p('d', 5, 6),
    ]);
    final [ab, cd] = strokes(all);
    expect((ab.ticks, cd.ticks), (1, 1));
    expect((ab.side, cd.side), (first, second));
  });

  test('concyclic: the circle through the points', () {
    final all = marks(PredicateKind.cyclic, [
      p('a', 1, 0),
      p('b', 0, 1),
      p('c', -1, 0),
      p('d', 0, -1),
    ]);
    final circle = all.single as CircleMark;
    expect(circle.centre.closeTo(Vec2.zero, 1e-9), isTrue);
    expect(circle.radius, closeTo(1, 1e-9));
  });

  test('midpoint: the two halves, a tick on each', () {
    final all = marks(PredicateKind.midp, [
      p('m', 1, 0),
      p('a', 0, 0),
      p('b', 2, 0),
    ]);
    final halves = strokes(all);
    expect(halves, hasLength(2));
    expect(halves.every((s) => s.ticks == 1 && s.side == first), isTrue);
  });

  test('equal ratios: one tick on the first pair, two on the second; '
      'within a pair the second segment is dashed', () {
    final all = strokes(
      marks(PredicateKind.eqratio, [
        for (var i = 0; i < 8; i++) p('p$i', i.toDouble(), (i * i).toDouble()),
      ]),
    );
    expect(all.map((s) => s.ticks), [1, 1, 2, 2]);
    expect(all.map((s) => s.dashed), [false, true, false, true]);
    expect(all.map((s) => s.side), [first, first, second, second]);
  });

  test('similar triangles: outlines, and one, two, three arcs at '
      'matching corners', () {
    final all = marks(PredicateKind.simtri, [
      p('a', 0, 0),
      p('b', 4, 0),
      p('c', 0, 3),
      p('d', 10, 0),
      p('e', 18, 0),
      p('f', 10, 6),
    ]);
    expect(strokes(all, first), hasLength(3));
    expect(strokes(all, second), hasLength(3));
    final arcs = all.whereType<ArcMark>().toList();
    expect(arcs.map((a) => a.count), [1, 2, 3, 1, 2, 3]);
    for (var i = 0; i < 3; i++) {
      expect(sector(arcs[i]), closeTo(sector(arcs[i + 3]), 1e-9));
      expect((arcs[i].side, arcs[i + 3].side), (first, second));
    }
  });

  test('congruent triangles: outlines with one, two, three ticks on '
      'matching sides', () {
    final all = strokes(
      marks(PredicateKind.contri, [
        p('a', 0, 0),
        p('b', 4, 0),
        p('c', 0, 3),
        p('d', 10, 0),
        p('e', 14, 0),
        p('f', 10, 3),
      ]),
    );
    expect(all.map((s) => s.ticks), [1, 2, 3, 1, 2, 3]);
    expect(all.whereType<ArcMark>(), isEmpty);
  });

  group('equal angles', () {
    // Angle abc is 45° at b; def is the same angle, moved.
    late FreePoint a, b, c, d, e, f;
    setUp(() {
      a = p('a', 2, 0);
      b = p('b', 0, 0);
      c = p('c', 2, 2);
      d = p('d', 12, 5);
      e = p('e', 10, 5);
      f = p('f', 12, 7);
    });

    test('an arc in each angle, and both its arms, with no line drawn '
        'there', () {
      final all = marks(PredicateKind.eqangle, [a, b, b, c, d, e, e, f]);
      expect(strokes(all, first), hasLength(2));
      expect(strokes(all, second), hasLength(2));
      final [one, two] = all.whereType<ArcMark>().toList();
      expect((one.count, two.count), (1, 1));
      expect(one.vertex, b.position);
      expect(two.vertex, e.position);
      expect(sector(one), closeTo(sector(two), 1e-9));
    });

    test('angles that add up to 180°: one arc against two, and the arcs '
        'agree with the sentence', () {
      f.chartPosition = const Vec2(8, 3);
      final statement = Predicate(PredicateKind.eqangle, [
        a,
        b,
        b,
        c,
        d,
        e,
        e,
        f,
      ]);
      final [one, two] = proofMarks(statement).whereType<ArcMark>().toList();
      expect((one.count, two.count), (1, 2));
      expect(sector(one) + sector(two), closeTo(math.pi, 1e-9));
      expect(readPredicate(statement), endsWith('add up to 180°'));
    });

    test('lines that share no named point: the turn from the first to '
        'the second, the same size on both sides, arms dashed in', () {
      // ab horizontal, gh at 45° above it, crossing beyond both; the
      // second side is angle def, three-point.
      final g = p('g', 6, 1), h = p('h', 7, 2);
      final all = marks(PredicateKind.eqangle, [a, b, g, h, d, e, e, f]);
      final [one, two] = all.whereType<ArcMark>().toList();
      expect(one.vertex.closeTo(const Vec2(5, 0), 1e-9), isTrue);
      expect(sector(one), closeTo(math.pi / 4, 1e-9));
      expect(sector(two), closeTo(sector(one), 1e-9));
      expect(strokes(all, first).where((s) => s.dashed), isNotEmpty);
    });

    test('lines that do not cross are drawn without an arc', () {
      final g = p('g', 0, 4), h = p('h', 2, 4);
      final all = marks(PredicateKind.eqangle, [a, b, g, h, d, e, e, f]);
      expect(all.whereType<ArcMark>().where((m) => m.side == first), isEmpty);
      expect(strokes(all, first), hasLength(2));
    });
  });

  test('an arm both angles share is marked shared on the second side, so '
      'both colours can show', () {
    // Base angles of the isosceles triangle abc: angle cba and angle
    // acb share the side bc.
    final a = p('a', 0, 3), b = p('b', -2, 0), c = p('c', 2, 0);
    final all = strokes(marks(PredicateKind.eqangle, [c, b, b, a, a, c, c, b]));
    expect(all.where((s) => s.shared), hasLength(1));
    final shared = all.singleWhere((s) => s.shared);
    expect(shared.side, second);
    expect({shared.from, shared.to}, {b.position, c.position});
  });

  test('stated angle, ratio and length draw what they state', () {
    final a = p('a', 0, 0), b = p('b', 2, 0), c = p('c', 0, 0);
    final d = p('d', 0, 2);
    final angle = marks(PredicateKind.aconst, [
      a,
      b,
      c,
      d,
    ], value: Rational.fromInts(1, 2));
    expect(
      sector(angle.whereType<ArcMark>().single),
      closeTo(math.pi / 2, 1e-9),
    );
    final ratio = strokes(
      marks(PredicateKind.rconst, [a, b, c, d], value: Rational.whole(1)),
    );
    expect(ratio.map((s) => s.dashed), [false, true]);
    final length = marks(PredicateKind.lconst, [
      a,
      b,
    ], value: Rational.whole(2));
    expect(length.single, isA<StrokeMark>());
  });

  test('a part with no position this frame is left out, and the rest is '
      'drawn', () {
    final gone = p('c', 5, 5)..height = 1;
    expect(gone.position, isNull);
    final all = marks(PredicateKind.cong, [
      p('a', 0, 0),
      p('b', 1, 0),
      gone,
      p('d', 5, 6),
    ]);
    expect(strokes(all), hasLength(1));
    expect(strokes(all).single.side, first);
  });
}
