import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/geo_object.dart';

/// `tangent-feet.rgl`: triangle ABC, the tangent to its circumcircle at A,
/// and the feet E and F of B and C on that tangent. The tangent was drawn
/// and the feet were not: it carried an imaginary part of rounding size
/// that a foot's realness test no longer forgave.
void main() {
  final text = File('test/fixtures/tangent-feet.rgl').readAsStringSync();

  void expectFeet(double dx, double dy) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    final first = (json['objects'] as List).first as Map<String, dynamic>;
    final params = first['params'] as Map<String, dynamic>;
    params['x'] = (params['x'] as num) + dx;
    params['y'] = (params['y'] as num) + dy;
    final construction = decodeDocument(json).construction;
    GeoObject named(String name) =>
        construction.objects.firstWhere((o) => o.attributes.name == name);

    final tangent = (named('e') as GeoLine).line!;
    for (final (foot, from) in [('E', 'B'), ('F', 'C')]) {
      final position = (named(foot) as GeoPoint).position;
      expect(position, isNotNull, reason: '$foot with A moved by ($dx, $dy)');
      expect(
        position!.distanceTo(
          tangent.project((named(from) as GeoPoint).position!),
        ),
        lessThan(1e-6),
      );
    }
  }

  test('the feet on the tangent are drawn as the document was saved', () {
    expectFeet(0, 0);
  });

  test('and wherever A is moved to', () {
    final random = math.Random(1);
    for (var i = 0; i < 2000; i++) {
      expectFeet(
        random.nextDouble() * 100 - 50,
        random.nextDouble() * 100 - 50,
      );
    }
  });
}
