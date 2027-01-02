import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/angle_bisector_line.dart';
import 'package:regula/domain/construction/objects/central_reflection_point.dart';
import 'package:regula/domain/construction/objects/centroid.dart';
import 'package:regula/domain/construction/objects/circle_center.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circumcenter.dart';
import 'package:regula/domain/construction/objects/compass_circle.dart';
import 'package:regula/domain/construction/objects/diameter_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/harmonic_conjugate_point.dart';
import 'package:regula/domain/construction/objects/homothetic_point.dart';
import 'package:regula/domain/construction/objects/incenter.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/orthocenter.dart';
import 'package:regula/domain/construction/objects/parallel_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_bisector_line.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/projection_point.dart';
import 'package:regula/domain/construction/objects/reflected_point.dart';
import 'package:regula/domain/construction/objects/rotated_point.dart';
import 'package:regula/domain/construction/objects/segment_ratio_point.dart';
import 'package:regula/domain/construction/objects/three_point_circle.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/objects/two_line_bisector_line.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/prover/carriers.dart';
import 'package:regula/domain/prover/derived_listing.dart';
import 'package:regula/domain/prover/diagram_filter.dart';
import 'package:regula/domain/prover/fact_database.dart';
import 'package:regula/domain/prover/folded_proof.dart';
import 'package:regula/domain/prover/hypotheses.dart';
import 'package:regula/domain/prover/obvious.dart';
import 'package:regula/domain/prover/predicate.dart';
import 'package:regula/domain/prover/proof.dart';
import 'package:regula/domain/prover/prover.dart';
import 'package:regula/domain/prover/rule_engine.dart';

DerivedListing listingOf(List<GeoObject> objects) {
  final filter = DiagramFilter.probe(objects);
  final database = FactDatabase();
  seedHypotheses(database, hypotheses(objects), filter);
  Prover(database: database, filter: filter).run(maxApplications: 30000);
  final carriers = CarrierIndex.over(database.facts);
  return DerivedListing(
    database: database,
    carriers: carriers,
    obvious: ObviousIndex.of(
      objects: objects,
      database: database,
      carriers: carriers,
    ),
  );
}

List<GeoObject> fixture(String name) => List.of(
  decodeDocument(
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>,
  ).construction.objects,
);

/// Intent 014, stage 2: the list opens on what is worth reading.
void main() {
  group('on the fixtures', () {
    // The spec's acceptance: derived, and left outside the folded group.
    const expected = {
      'locus3.json': (16, 4),
      'apatitos-topos.rgl': (21, 16),
      'perp-true-unproved.rgl': (45, 2),
      'provoleas2.json': (91, 24),
      'tangent-chase.rgl': (40, 40),
      'tangent-chord.rgl': (4, 4),
      'tangent-feet.rgl': (0, 0),
    };

    test('the counts of the spec', () {
      var derived = 0, left = 0, steps = 0, folded = 0;
      for (final MapEntry(key: name, value: (wantDerived, wantLeft))
          in expected.entries) {
        final listing = listingOf(fixture(name));
        final view = listing.view();
        final all = view.listedCount + view.obviousAndRepeated.length;
        expect(all, wantDerived, reason: name);
        expect(view.listedCount, wantLeft, reason: name);
        derived += all;
        left += view.listedCount;
        for (final facts in view.byKind.values) {
          for (final fact in facts) {
            final proof = Proof.of(fact, listing.database);
            final view = FoldedProof.of(proof, listing.isObvious);
            expect(view.length, listing.lengthOf(fact), reason: '$name $fact');
            expect(proof.verify(), isEmpty);
            final before = proof.deductions.length - 1;
            steps += before;
            folded += before - (view.length - 1);
          }
        }
      }
      expect(derived, 217);
      expect(left, 90);
      expect((folded, steps), (48, 83));
    });
  });

  group('figures of one tool each', () {
    GeoPoint p(String n, double x, double y) =>
        FreePoint(id: n, position: Vec2(x, y));
    final figures = <String, List<GeoObject>>{};
    setUpAll(() {
      final a = p('A', 0, 0),
          b = p('B', 4, .3),
          c = p('C', 1.2, 3.1),
          d = p('D', 5.1, 4.2);
      final ab = LineThroughTwoPoints(id: 'ab', point1: a, point2: b);
      final ac = LineThroughTwoPoints(id: 'ac', point1: a, point2: c);
      figures['Midpoint'] = [a, b, Midpoint(id: 'M', point1: a, point2: b)];
      figures['Central reflection'] = [
        a,
        b,
        CentralReflectionPoint(id: 'R', point: a, center: b),
      ];
      figures['Segment ratio 1/2'] = [
        a,
        b,
        SegmentRatioPoint(id: 'R', point1: a, point2: b, ratio: .5),
      ];
      figures['Segment ratio .3'] = [
        a,
        b,
        SegmentRatioPoint(id: 'R', point1: a, point2: b, ratio: .3),
      ];
      figures['Homothety'] = [
        a,
        b,
        HomotheticPoint(id: 'H', point: a, center: b, ratio: 1.7),
      ];
      figures['Harmonic conjugate'] = () {
        final x = PointOnObject.near(
          id: 'X',
          curve: ab,
          position: const Vec2(1, .1),
        );
        return <GeoObject>[
          a,
          b,
          ab,
          x,
          HarmonicConjugatePoint(id: 'H', point1: a, point2: b, point3: x),
        ];
      }();
      figures['Rotation'] = [
        a,
        b,
        RotatedPoint(id: 'R', point: a, center: b, angle: .8),
      ];
      figures['Translation'] = [
        a,
        b,
        c,
        TranslatedPoint(id: 'T', point: c, vectorFrom: a, vectorTo: b),
      ];
      figures['Reflection in a line'] = [
        a,
        b,
        c,
        ab,
        ReflectedPoint(id: 'R', point: c, mirror: ab),
      ];
      figures['Projection'] = [
        a,
        b,
        c,
        ab,
        ProjectionPoint(id: 'F', point: c, line: ab),
      ];
      figures['Circumcenter'] = [
        a,
        b,
        c,
        Circumcenter(id: 'O', vertex1: a, vertex2: b, vertex3: c),
      ];
      figures['Orthocenter'] = [
        a,
        b,
        c,
        Orthocenter(id: 'H', vertex1: a, vertex2: b, vertex3: c),
      ];
      figures['Incenter'] = [
        a,
        b,
        c,
        Incenter(id: 'I', vertex1: a, vertex2: b, vertex3: c),
      ];
      figures['Centroid'] = [
        a,
        b,
        c,
        Centroid(id: 'G', vertex1: a, vertex2: b, vertex3: c),
      ];
      final k = CircleCenterPoint(id: 'k', center: a, onCircle: b);
      final x = PointOnObject.near(
        id: 'X',
        curve: k,
        position: const Vec2(0, 4),
      );
      final y = PointOnObject.near(
        id: 'Y',
        curve: k,
        position: const Vec2(-3, 2),
      );
      figures['Circle by centre, 2 points on it'] = [a, b, k, x];
      figures['Circle by centre, 3 points on it'] = [a, b, k, x, y];
      final t = ThreePointCircle(id: 't', point1: a, point2: b, point3: c);
      figures['Centre of a 3-point circle'] = [
        a,
        b,
        c,
        t,
        CircleCenter(id: 'O', circle: t),
      ];
      final m = CompassCircle(
        id: 'm',
        radiusPoint1: a,
        radiusPoint2: b,
        center: d,
      );
      figures['Compass, 2 points on it'] = [
        a,
        b,
        d,
        m,
        PointOnObject.near(id: 'X', curve: m, position: const Vec2(9, 5)),
        PointOnObject.near(id: 'Y', curve: m, position: const Vec2(5, 9)),
      ];
      final h = DiameterCircle(id: 'h', point1: a, point2: b);
      figures['Diameter circle, 1 point on it'] = [
        a,
        b,
        h,
        PointOnObject.near(id: 'X', curve: h, position: const Vec2(2, 3)),
      ];
      figures['Diameter circle, its centre'] = [
        a,
        b,
        h,
        CircleCenter(id: 'O', circle: h),
      ];
      GeoObject on(String n, GeoObject l, double q, double r) =>
          PointOnObject.near(id: n, curve: l, position: Vec2(q, r));
      final par = ParallelLine(id: 'par', through: c, reference: ab);
      figures['Parallel, 2 points on it'] = [
        a,
        b,
        c,
        ab,
        par,
        on('X', par, 4, 3),
      ];
      figures['Parallel, 3 points on it'] = [
        a,
        b,
        c,
        ab,
        par,
        on('X', par, 4, 3),
        on('Y', par, 7, 3),
      ];
      final per = PerpendicularLine(id: 'per', through: c, reference: ab);
      figures['Perpendicular, 2 points on it'] = [
        a,
        b,
        c,
        ab,
        per,
        on('X', per, 1, 6),
      ];
      final pb = PerpendicularBisectorLine(id: 'pb', point1: a, point2: b);
      figures['Perp. bisector, 2 points on it'] = [
        a,
        b,
        pb,
        on('X', pb, 2, 3),
        on('Y', pb, 2, -4),
      ];
      final bi = AngleBisectorLine(id: 'bi', arm1: b, vertex: a, arm2: c);
      figures['Angle bisector, 2 points on it'] = [
        a,
        b,
        c,
        bi,
        on('X', bi, 2, 2),
        on('Y', bi, 4, 4),
      ];
      final b2 = TwoLineBisectorLine(id: 'b2', line1: ab, line2: ac, branch: 0);
      figures['Two-line bisector, 2 points on it'] = [
        a,
        b,
        c,
        ab,
        ac,
        b2,
        on('X', b2, 2, 2),
        on('Y', b2, 4, 4),
      ];
      figures['Line, 4 points on it'] = [
        a,
        b,
        ab,
        on('X', ab, 2, 0),
        on('Y', ab, 7, 0),
      ];
    });

    test('what each lists', () {
      final listed = {
        for (final MapEntry(key: name, value: objects) in figures.entries)
          name: [
            for (final facts in listingOf(objects).view().byKind.values)
              ...facts.map(readFact),
          ],
      };
      // Base angles of an isosceles triangle are a theorem and stay; the
      // equal halves, the collinearities and the equal radii that made
      // them are what the tool was told, and are folded.
      const nothing = <String>[];
      expect(listed, {
        'Midpoint': nothing,
        'Central reflection': nothing,
        'Segment ratio 1/2': nothing,
        'Segment ratio .3': nothing,
        'Homothety': nothing,
        'Harmonic conjugate': nothing,
        'Rotation': ['angles BAR and ARB are equal'],
        'Translation': nothing,
        'Reflection in a line': [
          'angles ACR and CRA are equal',
          'angles BCR and CRB are equal',
        ],
        'Projection': nothing,
        'Circumcenter': [
          'angles BAO and OBA are equal',
          'angles CAO and OCA are equal',
          'angles CBO and OCB are equal',
        ],
        'Orthocenter': nothing,
        'Incenter': nothing,
        'Centroid': nothing,
        'Circle by centre, 2 points on it': ['angles ABX and BXA are equal'],
        'Circle by centre, 3 points on it': [
          'angles ABX and BXA are equal',
          'angles ABY and BYA are equal',
          'angles AXY and XYA are equal',
        ],
        'Centre of a 3-point circle': [
          'angles BAO and OBA are equal',
          'angles CAO and OCA are equal',
          'angles CBO and OCB are equal',
        ],
        'Compass, 2 points on it': ['angles DXY and XYD are equal'],
        'Diameter circle, 1 point on it': nothing,
        // Two angles of zero: the centre is on the diameter, and the
        // hypotheses do not say so, so nothing can call this trivial.
        // A gap in what is read off the tool, outside this intent.
        'Diameter circle, its centre': ['angles BAO and OBA are equal'],
        'Parallel, 2 points on it': nothing,
        'Parallel, 3 points on it': nothing,
        'Perpendicular, 2 points on it': nothing,
        'Perp. bisector, 2 points on it': [
          'angles BAX and XBA are equal',
          'angles BAY and YBA are equal',
        ],
        'Angle bisector, 2 points on it': nothing,
        'Two-line bisector, 2 points on it': nothing,
        'Line, 4 points on it': nothing,
      });
    });
  });

  group('the rules of the list', () {
    late DerivedListing listing;
    late ListedGoals view;
    // The fixtures hold two repeats between them; the first document
    // that has one is the rig for the two tests about repeats.
    late DerivedListing withRepeat;
    setUpAll(() {
      listing = listingOf(fixture('provoleas2.json'));
      view = listing.view();
      withRepeat =
          [
            for (final name in ['locus3.json', 'apatitos-topos.rgl'])
              listingOf(fixture(name)),
          ].firstWhere(
            (listing) => listing.view().obviousAndRepeated.any(
              (fact) => !listing.isObvious(fact),
            ),
          );
    });

    test('the top section is up to five results of two steps or more, '
        'most steps first, and the kinds hold them too', () {
      expect(view.mostSteps, hasLength(5));
      final lengths = view.mostSteps.map(listing.lengthOf).toList();
      expect(lengths.every((length) => length >= 2), isTrue);
      expect(lengths, [...lengths]..sort((a, b) => b.compareTo(a)));
      final inKinds = view.byKind.values.expand((facts) => facts).toSet();
      expect(inKinds.containsAll(view.mostSteps), isTrue);
      final longest = inKinds
          .map(listing.lengthOf)
          .reduce((a, b) => a > b ? a : b);
      expect(lengths.first, longest);
    });

    test('inside a kind, most steps first', () {
      for (final facts in view.byKind.values) {
        final lengths = facts.map(listing.lengthOf).toList();
        expect(lengths, [...lengths]..sort((a, b) => b.compareTo(a)));
      }
    });

    test('a relation between the same lines is listed once, by its '
        'shortest proof', () {
      final listing = withRepeat;
      final view = listing.view();
      final keys = <String>{};
      for (final fact in view.byKind.values.expand((facts) => facts)) {
        final key = listing.carriers.sameLinesKey(fact);
        if (key != null) {
          expect(keys.add(key), isTrue, reason: readFact(fact));
        }
      }
      var repeats = 0;
      for (final fact in view.obviousAndRepeated) {
        if (listing.isObvious(fact)) continue;
        repeats++;
        final key = listing.carriers.sameLinesKey(fact)!;
        final shown = view.byKind[fact.kind]!.singleWhere(
          (other) => listing.carriers.sameLinesKey(other) == key,
        );
        expect(
          listing.lengthOf(shown),
          lessThanOrEqualTo(listing.lengthOf(fact)),
        );
      }
      expect(repeats, greaterThan(0), reason: 'the rig must have a repeat');
    });

    test('the selection filters first, repeats are found second: '
        'selecting the points of a hidden spelling shows it', () {
      final listing = withRepeat;
      final view = listing.view();
      var checked = 0;
      for (final hidden in view.obviousAndRepeated) {
        if (listing.isObvious(hidden)) continue;
        final key = listing.carriers.sameLinesKey(hidden)!;
        final shown = view.byKind[hidden.kind]!.singleWhere(
          (other) => listing.carriers.sameLinesKey(other) == key,
        );
        final own = {
          for (final point in hidden.points)
            if (!shown.points.contains(point)) point.id,
        };
        if (own.isEmpty) continue;
        checked++;
        final narrowed = listing.view(selectedIds: own);
        final listed = narrowed.byKind[hidden.kind]!;
        expect(
          listed.where((fact) => listing.carriers.sameLinesKey(fact) == key),
          hasLength(1),
        );
        expect(listed, isNot(contains(shown)));
      }
      expect(checked, greaterThan(0), reason: 'the rig must have one');
    });

    test('nothing is lost: every derived fact is in the list or in the '
        'folded group, once', () {
      final derived = [
        for (final fact in listing.database.facts)
          if (!listing.database.derivationOf(fact)!.isHypothesis) fact,
      ];
      final all = [
        ...view.byKind.values.expand((facts) => facts),
        ...view.obviousAndRepeated,
      ];
      expect(all, hasLength(derived.length));
      expect(all.toSet(), derived.toSet());
    });
  });

  group('obvious is what one tool states, not what two prove', () {
    GeoPoint p(String n, double x, double y) =>
        FreePoint(id: n, position: Vec2(x, y));

    test('two circles through each other\'s centres make an equilateral '
        'triangle, and its third side stays listed', () {
      final a = p('A', 0, 0), b = p('B', 2, 0);
      final k1 = CircleCenterPoint(id: 'k1', center: a, onCircle: b);
      final k2 = CircleCenterPoint(id: 'k2', center: b, onCircle: a);
      final c = IntersectionPoint(
        id: 'C',
        curve1: k1,
        curve2: k2,
        branchIndex: 0,
      );
      final view = listingOf([a, b, k1, k2, c]).view();
      final lengths = [...?view.byKind[PredicateKind.cong]?.map(readFact)];
      // |AC| = |AB| is one circle's, |BC| = |BA| the other's; |AC| =
      // |BC| needs both.
      expect(lengths, hasLength(1));
      expect(lengths.single, contains('C'));
    });

    test('a folded proof keeps the certificate\'s numbers, cites through '
        'what it folds, and never folds a given or the goal', () {
      final listing = listingOf(fixture('provoleas2.json'));
      var foldedSomewhere = false;
      for (final fact in listing.view().mostSteps) {
        final proof = Proof.of(fact, listing.database);
        final view = FoldedProof.of(proof, listing.isObvious);
        final visible = {for (final step in view.steps) step.step.number};
        expect(view.steps.last.step.fact, proof.goal);
        expect(
          visible.containsAll(proof.givens.map((step) => step.number)),
          isTrue,
        );
        for (final step in view.steps) {
          expect(visible.containsAll(step.cites), isTrue);
          expect(step.cites.every((n) => n < step.step.number), isTrue);
          for (final small in step.small) {
            foldedSomewhere = true;
            expect(visible.contains(small.number), isFalse);
            expect(listing.isObvious(small.fact), isTrue);
          }
        }
        // Every step of the certificate the goal rests on through a
        // visible step is visible or under one.
        final under = {
          for (final step in view.steps)
            for (final small in step.small) small.number,
        };
        expect(
          {...visible, ...under},
          {for (final step in proof.steps) step.number},
        );
      }
      expect(foldedSomewhere, isTrue);
    });
  });
}
