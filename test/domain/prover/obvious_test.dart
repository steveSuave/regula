import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/prover/carriers.dart';
import 'package:regula/domain/prover/derived_listing.dart';
import 'package:regula/domain/prover/fact.dart';
import 'package:regula/domain/prover/fact_database.dart';
import 'package:regula/domain/prover/obvious.dart';
import 'package:regula/domain/prover/predicate.dart';

/// Intent 014, requirement 6, on databases built by hand: what a fact
/// says decides, and which points share a line is read from the givens.
/// The figures of one tool each, and the fixtures, are in
/// `derived_listing_test.dart`.
void main() {
  FreePoint free(String id) => FreePoint(id: id, position: Vec2.zero);

  final a = free('a');
  final b = free('b');
  final c = free('c');
  final d = free('d');
  final e = free('e');
  final points = <GeoObject>[a, b, c, d, e];

  final collinear = Fact(PredicateKind.coll, [a, b, c]);
  final given = Fact(PredicateKind.perp, [a, b, d, e]);
  final renamed = Fact(PredicateKind.perp, [a, c, d, e]);

  DerivedListing listingOver(FactDatabase database) {
    final carriers = CarrierIndex.over(database.facts);
    return DerivedListing(
      database: database,
      carriers: carriers,
      obvious: ObviousIndex.of(
        objects: points,
        database: database,
        carriers: carriers,
      ),
    );
  }

  test('a given perpendicular named by another point of a given line is '
      'obvious', () {
    final database = FactDatabase()
      ..addHypothesis(collinear)
      ..addHypothesis(given)
      ..add(renamed, Derivation('rule', [collinear, given]));
    final listing = listingOver(database);
    expect(listing.isObvious(renamed), isTrue);
    final view = listing.view();
    expect(view.listedCount, 0);
    expect(view.obviousAndRepeated, [renamed]);
  });

  test('a collinearity that took a theorem is listed, and does not hide '
      'what follows from it', () {
    final database = FactDatabase()
      ..addHypothesis(given)
      ..add(collinear, Derivation('rule', [given]))
      ..add(renamed, Derivation('rule', [collinear, given]));
    final listing = listingOver(database);
    // The run's own closure does put a, b, c on one line…
    expect(listing.carriers.sameLine(a, b, a, c), isTrue);
    // …and neither fact is folded for it.
    expect(listing.isObvious(collinear), isFalse);
    expect(listing.isObvious(renamed), isFalse);
    final view = listing.view();
    expect(view.obviousAndRepeated, isEmpty);
    expect(view.byKind[PredicateKind.coll], [collinear]);
    expect(view.byKind[PredicateKind.perp], [renamed]);
  });

  test('a line related to itself is obvious however the line was found', () {
    final self = Fact(PredicateKind.para, [a, b, b, c]);
    final database = FactDatabase()
      ..addHypothesis(given)
      ..add(collinear, Derivation('rule', [given]))
      ..add(self, Derivation('rule', [collinear]));
    expect(listingOver(database).isObvious(self), isTrue);
  });

  test('two derived spellings of one relation: one row, the shorter '
      'proof, the other folded', () {
    final f = free('f');
    final other = Fact(PredicateKind.para, [d, e, a, f]);
    final long = Fact(PredicateKind.para, [d, e, a, b]);
    final short = Fact(PredicateKind.para, [d, e, a, c]);
    final seed = Fact(PredicateKind.cong, [a, b, d, e]);
    final database = FactDatabase()
      ..addHypothesis(collinear)
      ..addHypothesis(seed)
      ..add(other, Derivation('rule', [seed]))
      // Arrives first, and took two steps.
      ..add(long, Derivation('rule', [other]))
      ..add(short, Derivation('rule', [seed]));
    final listing = listingOver(database);
    expect(listing.lengthOf(long), 2);
    expect(listing.lengthOf(short), 1);
    expect(
      listing.carriers.sameLinesKey(long),
      listing.carriers.sameLinesKey(short),
    );
    final view = listing.view();
    expect(view.byKind[PredicateKind.para], [other, short]);
    expect(view.obviousAndRepeated, [long]);
    // Selecting b leaves one spelling, which is then no repeat.
    final narrowed = listing.view(selectedIds: {'b'});
    expect(narrowed.byKind[PredicateKind.para], [long]);
    expect(narrowed.obviousAndRepeated, isEmpty);
  });

  test('sameLinesKey names lines, not points, and only for the kinds '
      'that relate lines', () {
    final carriers = CarrierIndex.over([collinear]);
    String? key(PredicateKind kind, List<GeoPoint> p) =>
        carriers.sameLinesKey(Fact(kind, p));
    expect(key(PredicateKind.coll, [a, b, c]), isNull);
    expect(key(PredicateKind.cong, [a, b, d, e]), isNull);
    expect(
      key(PredicateKind.perp, [a, b, d, e]),
      key(PredicateKind.perp, [d, e, c, b]),
    );
    expect(
      key(PredicateKind.perp, [a, b, d, e]),
      isNot(key(PredicateKind.perp, [a, d, d, e])),
    );
    expect(
      key(PredicateKind.perp, [a, b, d, e]),
      isNot(key(PredicateKind.para, [a, b, d, e])),
    );
    // An equal-angle fact is one relation in each of its arrangements.
    expect(
      key(PredicateKind.eqangle, [a, b, a, d, d, e, a, e]),
      key(PredicateKind.eqangle, [d, e, a, e, a, c, a, d]),
    );
    expect(
      key(PredicateKind.eqangle, [a, b, a, d, d, e, a, e]),
      isNot(key(PredicateKind.eqangle, [a, b, a, e, d, e, a, d])),
    );
  });
}
