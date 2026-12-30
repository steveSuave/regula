// Intent 025: a figure works the same wherever it is drawn.
//
// Two reported figures, each about 8 units across, are moved to a distance
// from the world origin and dragged there.
//
// The right-angle figure (three circles about O, and an angle α that the
// construction makes right) has C′ taken once round its circle. α keeps its
// square at every position.
//
// The tangency figure (three circles about A, a chord BC of the outer one
// meeting the middle one at D, and E built on D) is moved to a distance from
// the world origin and C is dragged out past the tangency and back, through
// `DragSession` and the command it commits. DECISIONS §"A round trip is
// honest": D and E trade once per trip, at any drag speed.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/drag_session.dart';

/// B's parameter on the outer circle, as the fixture stores it.
const _b = -2.4568529464441644;

/// The fixture stands at (774, −324); the figure is moved along that ray.
const _rayLength = 839.07;

/// The figure of [fixture] with its centre, the one free point, [distance]
/// units from the world origin.
(Construction, Vec2) _figureAt(double distance, String fixture) {
  final json = jsonDecode(
    File('test/fixtures/$fixture').readAsStringSync(),
  ) as Map<String, dynamic>;
  final centre = Vec2(
    distance * 774 / _rayLength,
    -distance * 324 / _rayLength,
  );
  final objects = json['objects'] as List<dynamic>;
  ((objects[0] as Map<String, dynamic>)['params'] as Map<String, dynamic>)
    ..['x'] = centre.x
    ..['y'] = centre.y;
  return (decodeDocument(json).construction, centre);
}

/// The trips of [distance] that do not trade D and E exactly once, each as a
/// line saying which trip it was. Thirty trips: two far ends, five speeds,
/// three phases of the frames against the tangency.
List<String> _tripsThatFail(double distance) {
  final failures = <String>[];
  // The chord BC is tangent to the middle circle when C is `phi` round from
  // B, either way; each far end is 0.35 radians past one of the tangencies.
  final phi = 2 * math.acos(3 / 4);
  for (final far in [_b + phi - 0.35, _b + 2 * math.pi - phi + 0.35]) {
    for (final frames in [6, 13, 20, 33, 60]) {
      for (final phase in [0.0, 0.3, 0.6]) {
        final (c, centre) = _figureAt(distance, 'tangency-trade.rgl');
        GeoPoint named(String name) =>
            c.objects.firstWhere((o) => o.attributes.name == name) as GeoPoint;
        final dragged = named('C');
        final start = (dragged.position! - centre).angle;
        final d0 = named('D').position!;
        final e0 = named('E').position!;
        Vec2 at(double t) => centre + Vec2(math.cos(t), math.sin(t)) * 4;

        for (final out in [true, false]) {
          final session = DragSession.start(c, dragged, dragged.position!)!;
          for (var i = 1; i <= frames; i++) {
            final x = i == frames ? 1.0 : (i - phase) / frames;
            session.update(at(start + (far - start) * (out ? x : 1 - x)));
          }
          session.end()?.apply(c);
        }

        final d1 = named('D').position;
        final e1 = named('E').position;
        final chord = (dragged.position! - named('B').position!).normalized();
        // Traded once: D went to the chord's other meet with the circle, and
        // E kept its side of the chord.
        final traded =
            d1 != null &&
            e1 != null &&
            (d1 - d0).norm > 0.5 &&
            (chord.cross(e1 - d1) > 0) == (chord.cross(e0 - d0) > 0);
        if (!traded) {
          failures.add(
            'far end ${far.toStringAsFixed(2)}, $frames frames a leg, '
            'phase $phase',
          );
        }
      }
    }
  }
  return failures;
}

/// How many of the 1440 positions of C′ round its circle lose α's square,
/// and the furthest α gets from a right angle. The square is drawn within
/// 1e-9 of a right angle.
(int, double) _squaresLost(double distance) {
  final (c, centre) = _figureAt(distance, 'right-angle-flicker.rgl');
  T named<T>(String name) =>
      c.objects.firstWhere((o) => o.attributes.name == name) as T;
  final dragged = named<GeoPoint>("C'");
  final alpha = named<GeoAngle>('α');
  final start = (dragged.position! - centre).angle;
  var lost = 0;
  var worst = 0.0;
  final session = DragSession.start(c, dragged, dragged.position!)!;
  for (var i = 1; i <= 1440; i++) {
    final t = start + 2 * math.pi * i / 1440;
    session.update(centre + Vec2(math.cos(t), math.sin(t)) * 4);
    final off = switch (alpha.angle) {
      null => double.infinity,
      final angle => (angle.sweep - math.pi / 2).abs(),
    };
    if (off > 1e-9) lost++;
    worst = math.max(worst, off);
  }
  session.end()?.apply(c);
  return (lost, worst);
}

/// From here out the figures need the kernel's values written relative to an
/// origin near the figure (intent 025, stage 3). The measure of stage 2 alone
/// carries the tangency figure to 80 units.
String? _waitsForTheOrigin(double distance) =>
    distance > 80 ? 'intent 025, stage 3: the kernel has no origin yet' : null;

void main() {
  group('the tangency figure trades D and E once per trip', () {
    for (final distance in [0.0, 20.0, 80.0, 839.0, 5000.0]) {
      test(
        '${distance.toStringAsFixed(0)} units from the origin',
        () => expect(_tripsThatFail(distance), isEmpty),
        skip: _waitsForTheOrigin(distance),
      );
    }
  });

  group('the right-angle figure keeps its square all the way round', () {
    for (final distance in [0.0, 839.0, 5000.0]) {
      test('${distance.toStringAsFixed(0)} units from the origin', () {
        final (lost, worst) = _squaresLost(distance);
        expect(lost, 0, reason: 'furthest from a right angle: $worst');
      }, skip: _waitsForTheOrigin(distance));
    }
  });
}
