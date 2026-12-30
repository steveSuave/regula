import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/prover/angle_reading.dart';
import 'package:regula/domain/prover/carriers.dart';
import 'package:regula/domain/prover/diagram_filter.dart';
import 'package:regula/domain/prover/fact.dart';
import 'package:regula/domain/prover/fact_database.dart';
import 'package:regula/domain/prover/fact_naming.dart';
import 'package:regula/domain/prover/hypotheses.dart';
import 'package:regula/domain/prover/predicate.dart';
import 'package:regula/domain/prover/prover.dart';
import 'package:regula/domain/prover/rule_engine.dart';

/// Intent 014, requirement 3: an angle statement is true by size in the
/// figure as it stands.
///
/// `eqangle` compares lines mod π, so the three-point angles one of its
/// spellings names are equal or add up to 180°. [AngleReading] chooses a
/// spelling that reads equal when one exists, and says which of the two
/// holds otherwise.
void main() {
  FreePoint p(String id, double x, double y) =>
      FreePoint(id: id, position: Vec2(x, y));

  group('namedAngle', () {
    final a = p('a', 0, 0), b = p('b', 1, 0), c = p('c', 1, 1);
    final d = p('d', 5, 5);

    test('two pairs sharing one point name an angle at it', () {
      final angle = namedAngle(a, b, b, c)!;
      expect(angle.vertex, same(b));
      expect(angle.arm1, same(a));
      expect(angle.arm2, same(c));
      // Wherever the shared point stands in each pair.
      expect(namedAngle(b, a, c, b)!.vertex, same(b));
    });

    test('pairs sharing no point, or both, name none', () {
      expect(namedAngle(a, b, c, d), isNull);
      expect(namedAngle(a, b, b, a), isNull);
    });

    test('its size is read from the figure', () {
      expect(angleSize(namedAngle(a, b, b, c)!), closeTo(math.pi / 2, 1e-12));
      final onTop = p('e', 1, 0);
      expect(angleSize((vertex: b, arm1: a, arm2: onTop)), isNull);
    });
  });

  group('AngleReading', () {
    // Angle abc is 45° at b; def is the same angle moved, so its lines
    // are parallel to abc's and the fact holds.
    late FreePoint a, b, c, d, e, f;
    setUp(() {
      a = p('a', 2, 0);
      b = p('b', 0, 0);
      c = p('c', 2, 2);
      d = p('d', 12, 5);
      e = p('e', 10, 5);
      f = p('f', 12, 7);
    });

    test('a spelling that reads equal is kept as given', () {
      final reading = AngleReading.choose([a, b, b, c, d, e, e, f]);
      expect(reading.points, [a, b, b, c, d, e, e, f]);
      expect(reading.relationNow(), AngleRelation.equal);
    });

    test('a point carried across a line turns equal into adding up to '
        '180°, and the names stay', () {
      final reading = AngleReading.choose([a, b, b, c, d, e, e, f]);
      final names = List.of(reading.points);
      // f through e: the line ef is the same line, the angle at e is
      // now the supplement.
      f.chartPosition = Vec2(8, 3);
      expect(reading.relationNow(), AngleRelation.supplementary);
      expect(reading.points, names);
      expect(
        readPredicate(Predicate(PredicateKind.eqangle, reading.points)),
        'angles abc and def add up to 180°',
      );
      f.chartPosition = Vec2(12, 7);
      expect(reading.relationNow(), AngleRelation.equal);
    });

    test('with no equal spelling, a three-point one that adds up to 180° '
        'is chosen', () {
      // Only three points on each side: every three-point spelling
      // names angle abc and angle def or their like, and with f across
      // e they are supplements.
      f.chartPosition = Vec2(8, 3);
      final reading = AngleReading.choose([a, b, b, c, d, e, e, f]);
      expect(reading.isThreePoint, isTrue);
      expect(reading.relationNow(), AngleRelation.supplementary);
    });

    test('a spelling with no vertex on a side is directed', () {
      final g = p('g', 20, 0), h = p('h', 22, 0);
      // ab ∥ gh, bc ∥ ef: no spelling pairs lines that meet at a named
      // point on both sides... except (ab,bc), so only one side can.
      final reading = AngleReading.choose([g, h, b, c, d, e, e, f]);
      expect(reading.relationNow(), isNotNull);
      final none = AngleReading.spelled([g, h, b, c, d, e, e, f]);
      expect(none.isThreePoint, isFalse);
      expect(none.relationNow(), AngleRelation.directed);
    });

    test('without positions the given spelling stands and reads equal', () {
      final points = [
        for (final id in 'abcdef'.split(''))
          FreePoint(id: id, position: Vec2.zero),
      ];
      final [a, b, c, d, e, f] = points;
      final reading = AngleReading.choose([a, b, b, c, d, e, e, f]);
      expect(reading.points, [a, b, b, c, d, e, e, f]);
      expect(reading.relationNow(), isNull);
      expect(
        readFact(Fact(PredicateKind.eqangle, [a, b, b, c, d, e, e, f])),
        'angles abc and def are equal',
      );
    });
  });

  group('on the fixtures', () {
    // The spec's measurement, as a test: of the 69 equal-angles facts
    // the seven fixtures list, 13 read false by size in their canonical
    // spelling. Chosen, 63 read equal and 6 add up to 180°.
    const fixtures = [
      'locus3.json',
      'apatitos-topos.rgl',
      'perp-true-unproved.rgl',
      'provoleas2.json',
      'tangent-chase.rgl',
      'tangent-chord.rgl',
      'tangent-feet.rgl',
    ];

    test('every listed equal-angles fact reads true by size', () {
      final counts = <AngleRelation, int>{};
      var canonicalFalse = 0;
      for (final name in fixtures) {
        final objects = List<GeoObject>.of(
          decodeDocument(
            jsonDecode(File('test/fixtures/$name').readAsStringSync())
                as Map<String, dynamic>,
          ).construction.objects,
        );
        final filter = DiagramFilter.probe(objects);
        final database = FactDatabase();
        seedHypotheses(database, hypotheses(objects), filter);
        Prover(database: database, filter: filter).run(maxApplications: 30000);
        final carriers = CarrierIndex.over(database.facts);
        for (final fact in database.facts) {
          if (fact.kind != PredicateKind.eqangle ||
              database.derivationOf(fact)!.isHypothesis ||
              carriers.isTrivial(fact)) {
            continue;
          }
          final canonical = AngleReading.spelled(fact.points);
          if (canonical.isThreePoint &&
              (angleSize(canonical.first!)! - angleSize(canonical.second!)!)
                      .abs() >
                  1e-6) {
            canonicalFalse++;
          }
          final reading = AngleReading.spelled(spellFact(fact).points);
          final relation = reading.relationNow()!;
          counts.update(relation, (n) => n + 1, ifAbsent: () => 1);
          expect(Fact.of(spellFact(fact)), fact, reason: 'the same fact');
          if (relation == AngleRelation.directed) continue;
          final first = angleSize(reading.first!)!;
          final second = angleSize(reading.second!)!;
          final sentence = readFact(fact);
          if (relation == AngleRelation.equal) {
            expect(first, closeTo(second, 1e-6), reason: '$name: $sentence');
            expect(sentence, endsWith(' are equal'));
          } else {
            expect(
              first + second,
              closeTo(math.pi, 1e-6),
              reason: '$name: $sentence',
            );
            expect(sentence, endsWith(' add up to 180°'));
          }
        }
      }
      expect(canonicalFalse, 13);
      expect(counts, {AngleRelation.equal: 63, AngleRelation.supplementary: 6});
    });
  });
}
