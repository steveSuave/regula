import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/prover/fact.dart';
import 'package:regula/domain/prover/predicate.dart';
import 'package:regula/domain/prover/proof_reading.dart';

/// Intent 014: what the proof panel tells the canvas.
void main() {
  FreePoint p(String id, double x, double y, {bool visible = true}) =>
      FreePoint(
        id: id,
        position: Vec2(x, y),
        attributes: ObjectAttributes(visible: visible),
      );

  test('a reading of a fact is in the spelling the fact is read in', () {
    // Angle abc is 45° at b; e-d-f spelled canonically reads the
    // supplement, and the reading picks the spelling that reads equal.
    final a = p('a', 2, 0), b = p('b', 0, 0), c = p('c', 2, 2);
    final d = p('d', 12, 5), e = p('e', 10, 5), f = p('f', 12, 7);
    final fact = Fact(PredicateKind.eqangle, [a, b, b, c, d, e, e, f]);
    final reading = ProofReading.ofFact(fact);
    expect(Fact.of(reading.statement), fact);
    expect(reading.statementPointIds, {'a', 'b', 'c', 'd', 'e', 'f'});
  });

  test('points are each listed once, the statement\'s first', () {
    final a = p('a', 0, 0), b = p('b', 1, 0), c = p('c', 2, 0);
    final d = p('d', 3, 1);
    final reading = ProofReading(
      statement: Predicate(PredicateKind.coll, [a, b, c]),
      cited: [
        Predicate(PredicateKind.cong, [a, b, c, d]),
      ],
    );
    expect(reading.points, [a, b, c, d]);
    expect(reading.statementPointIds, {'a', 'b', 'c'});
  });

  test('ghosts are the points the figure does not show: hidden, and in '
      'no construction', () {
    final a = p('a', 0, 0), b = p('b', 2, 0);
    final hidden = p('h', 1, 1, visible: false);
    final construction = Construction()
      ..add(a)
      ..add(b)
      ..add(hidden);
    final invented = Midpoint(id: 'm', point1: a, point2: b);
    bool inFigure(GeoObject o) => identical(construction.byId(o.id), o);
    final reading = ProofReading(
      statement: Predicate(PredicateKind.cong, [hidden, a, hidden, b]),
      cited: [
        Predicate(PredicateKind.midp, [invented, a, b]),
      ],
    );
    expect(reading.ghosts(inFigure), [hidden, invented]);

    // The invented point follows its parents only through the reading,
    // and the reading writes to nothing the construction holds.
    b.chartPosition = const Vec2(4, 2);
    reading.refreshDetached(inFigure);
    expect(invented.position, const Vec2(2, 1));
    expect(hidden.position, const Vec2(1, 1));
    expect(construction.byId('m'), isNull);
  });
}
