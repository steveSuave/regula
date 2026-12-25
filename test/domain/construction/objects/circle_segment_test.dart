import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/incidence.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/circle_segment.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/style_traits.dart';
import 'package:regula/domain/math/vec2.dart';

void main() {
  final east = FreePoint(id: 'e', position: const Vec2(2, 0));
  final north = FreePoint(id: 'n', position: const Vec2(0, 2));
  final near = FreePoint(id: 'v', position: const Vec2(math.sqrt2, math.sqrt2));
  final far = FreePoint(id: 'w', position: const Vec2(-2, 0));

  test('via picks the smaller piece or the larger', () {
    final small = CircleSegment(id: 's', start: east, via: near, end: north);
    final large = CircleSegment(id: 'l', start: east, via: far, end: north);
    expect(small.parents, [east, near, north]);
    expect(small.sweep, closeTo(math.pi / 2, 1e-9));
    expect(large.sweep, closeTo(-3 * math.pi / 2, 1e-9));
    expect(large.circle!.radius, closeTo(2, 1e-9));
  });

  test('area is the region, and the two pieces make the disc', () {
    final small = CircleSegment(id: 's', start: east, via: near, end: north);
    final large = CircleSegment(id: 'l', start: east, via: far, end: north);
    final a = AreaMeasurement(id: 'a', subject: small).value!;
    final b = AreaMeasurement(id: 'b', subject: large).value!;
    expect(a, closeTo(math.pi - 2, 1e-9)); // quarter disc less the triangle
    expect(a + b, closeTo(4 * math.pi, 1e-9));
  });

  test('length is the arc and the chord, on either side', () {
    final small = CircleSegment(id: 's', start: east, via: near, end: north);
    final large = CircleSegment(id: 'l', start: east, via: far, end: north);
    final chord = 2 * math.sqrt2;
    expect(
      LengthMeasurement(id: 'a', subject: small).value,
      closeTo(math.pi + chord, 1e-9),
    );
    expect(
      LengthMeasurement(id: 'b', subject: large).value,
      closeTo(3 * math.pi + chord, 1e-9),
    );
  });

  test('collinear points give no segment, and it comes back', () {
    final construction = Construction();
    final a = FreePoint(id: 'a', position: Vec2.zero);
    final b = FreePoint(id: 'b', position: const Vec2(1, 0));
    final c = FreePoint(id: 'c', position: const Vec2(3, 0));
    final segment = CircleSegment(id: 's', start: a, via: b, end: c);
    construction
      ..add(a)
      ..add(b)
      ..add(c)
      ..add(segment);
    expect(segment.isDefined, isFalse);
    construction.moveFreePoint('b', const Vec2(1, 1));
    expect(segment.isDefined, isTrue);
  });

  test('its three points are on it; it fills and an arc does not', () {
    final segment = CircleSegment(id: 's', start: east, via: near, end: north);
    for (final point in [east, near, north]) {
      expect(structurallyIncident(segment, point), isTrue);
    }
    expect(hasFill(segment), isTrue);
    expect(hasFill(Arc(id: 'a', start: east, via: near, end: north)), isFalse);
  });

  test('saves as its own kind, at version 1, with its fill', () {
    final construction = Construction()
      ..add(east)
      ..add(near)
      ..add(north)
      ..add(
        CircleSegment(
          id: 's',
          start: east,
          via: near,
          end: north,
          attributes: const ObjectAttributes(fillAlpha: 0.25),
        ),
      );
    final json = encodeDocument(construction, viewport: const ViewportState());
    expect(json['version'], 1);
    final back = decodeDocument(json).construction.byId('s')! as CircleSegment;
    expect(back.sweep, closeTo(math.pi / 2, 1e-9));
    expect(back.attributes.fillAlpha, 0.25);
  });
}
