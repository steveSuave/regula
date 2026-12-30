// Intent 025: a figure works the same wherever it is drawn.
//
// The kernel's origin is moved under every Euclidean fixture, and the
// figure is compared with itself. Nothing in the world may change: the
// origin is where the kernel measures from, and no position, branch,
// parameter, defined state or saved number depends on it.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/kernel_origin.dart';

import '../../kitchen_sink.dart';
import '../../same_figure.dart';

/// Where the origin is put, from the middle of the figure's free points.
///
/// All three are near the figure. A figure 800 units from the world origin
/// computed from that origin is the defect this intent repairs, and is no
/// reference to compare against: `moved_fixture_test.dart` is where far and
/// near are held against each other.
const _offsets = [Vec2(0, 0), Vec2(3, -2), Vec2(-1.25, 2.5)];

/// The middle of the box round [construction]'s free points, in whole units.
Vec2 _middle(Construction construction) {
  final points = [
    for (final object in construction.objects)
      if (object is FreePoint) object.chartPosition,
  ];
  final xs = [for (final p in points) p.x]..sort();
  final ys = [for (final p in points) p.y]..sort();
  return Vec2(
    ((xs.first + xs.last) / 2).roundToDouble(),
    ((ys.first + ys.last) / 2).roundToDouble(),
  );
}

/// Objects that stand exactly on a degeneracy, where rounding decides
/// whether they exist, by fixture.
const _onAKnifeEdge = {
  // An arc through D, A and their midpoint: three points on one line.
  'locus-miss.json': {'e'},
};

KernelOrigin _originAt(Vec2 at) => KernelOrigin(at.x, at.y);

/// The planar fixtures and the fixtures of space.
List<File> _fixtures() => [
  for (final folder in ['test/fixtures', 'test/space_fixtures'])
    for (final entry in Directory(folder).listSync(recursive: true))
      if (entry is File &&
          (entry.path.endsWith('.rgl') || entry.path.endsWith('.json')))
        entry,
]..sort((a, b) => a.path.compareTo(b.path));

/// Every kind of object there is, between them (`test/kitchen_sink.dart`).
const _everyKind = {
  'the kitchen sink': buildKitchenSink,
  'the kinds after version 1': buildPostV1Kinds,
  'the kinds of space': buildSpaceKinds,
  'the solids': buildSolidKinds,
  'the measures of space': buildSpaceMeasures,
  'the quantities of space': buildSpaceQuantities,
  'the spheres': buildSphereKinds,
  'the round solids': buildRoundSolids,
  'the meets of solids': buildSolidMeets,
  'the round sections': buildRoundSections,
};

void main() {
  group('every kind is the same measured from an origin beside it', () {
    for (final MapEntry(key: name, value: build) in _everyKind.entries) {
      test(name, () {
        final still = build();
        for (final offset in _offsets.skip(1)) {
          final moved = build()..moveKernelOrigin(_originAt(offset));
          expect(
            differencesBetween(still, moved),
            isEmpty,
            reason: 'origin $offset',
          );
        }
      });
    }
  });

  for (final file in _fixtures()) {
    final name = file.path.substring(file.path.indexOf('fixtures/') + 9);
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final middle = _middle(decodeDocument(json).construction);
    group(name, () {
      test('is the same figure measured from three origins near it', () {
        final first = decodeDocument(json).construction
          ..moveKernelOrigin(_originAt(middle + _offsets.first));
        for (final offset in _offsets.skip(1)) {
          final other = decodeDocument(json).construction
            ..moveKernelOrigin(_originAt(middle + offset));
          expect(
            differencesBetween(first, other, except: _onAKnifeEdge[name] ?? {}),
            isEmpty,
            reason: 'origins $middle and ${middle + offset}',
          );
        }
      });

      for (final offset in [..._offsets, const Vec2(774, -324)]) {
        final origin = _originAt(middle + offset);
        test('is saved with the same numbers measured from $origin', () {
          final document = decodeDocument(json);
          final before = jsonEncode(
            encodeDocument(
              document.construction,
              viewport: document.viewport,
            )['objects'],
          );
          document.construction.moveKernelOrigin(origin);
          final after = jsonEncode(
            encodeDocument(
              document.construction,
              viewport: document.viewport,
            )['objects'],
          );
          expect(after, before);
        });
      }
    });
  }
}
