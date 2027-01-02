// Intent 031: an arc of a great circle in a file, and what a gesture that
// held it leaves in the document.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/tools/sphere_slide_session.dart';

import '../../kitchen_sink.dart';

String bytesOf(Construction c) =>
    jsonEncode(encodeDocument(c, viewport: const ViewportState()));

Map<String, dynamic> entry(Map<String, dynamic> json, String id) =>
    (json['objects'] as List).cast<Map<String, dynamic>>().singleWhere(
      (object) => object['id'] == id,
    );

void main() {
  test('round trips to the same bytes, as a version 4 document', () {
    final json = encodeDocument(
      buildGreatCircleArc(),
      viewport: const ViewportState(),
    );
    expect(json['version'], 4);
    final again = encodeDocument(
      decodeDocument(json).construction,
      viewport: const ViewportState(),
    );
    expect(jsonEncode(again), jsonEncode(json));
  });

  test('the plane holds the sphere, the two ends and the way; the arc '
      'holds the plane', () {
    final json = encodeDocument(
      buildGreatCircleArc(),
      viewport: const ViewportState(),
    );
    final plane = entry(json, 'bcp');
    expect(plane['type'], 'GreatCirclePlane');
    expect(plane['parents'], ['ball', 'b', 'c']);
    expect(plane['params'], {'long': true});
    expect(entry(json, 'abp')['params'], {'long': false});
    final arc = entry(json, 'bc');
    expect(arc['type'], 'GreatCircleArc');
    expect(arc['parents'], ['bcp']);
    final decoded = decodeDocument(json).construction;
    expect((decoded.byId('bcp')! as GreatCirclePlane).long, isTrue);
    expect(
      (decoded.byId('bc')! as GreatCircleArc).sweep,
      (buildGreatCircleArc().byId('bc')! as GreatCircleArc).sweep,
    );
  });

  test('a reader that does not know the types refuses the file', () {
    final json = encodeDocument(
      buildGreatCircleArc(),
      viewport: const ViewportState(),
    );
    entry(json, 'abp')['type'] = 'SomethingNewer';
    expect(() => decodeDocument(json), throwsFormatException);
  });

  test('an end that is not a point of the sphere is a format error', () {
    final json = encodeDocument(
      buildGreatCircleArc(),
      viewport: const ViewportState(),
    );
    // `o` is the sphere's centre: a point, and not one of the sphere.
    entry(json, 'abp')['parents'] = ['ball', 'a', 'o'];
    expect(() => decodeDocument(json), throwsFormatException);
  });

  test('a missing way, and a parent that is no sphere, are format errors', () {
    final noWay = encodeDocument(
      buildGreatCircleArc(),
      viewport: const ViewportState(),
    );
    (entry(noWay, 'abp')['params'] as Map).remove('long');
    expect(() => decodeDocument(noWay), throwsFormatException);
    final noSphere = encodeDocument(
      buildGreatCircleArc(),
      viewport: const ViewportState(),
    );
    entry(noSphere, 'abp')['parents'] = ['a', 'a', 'b'];
    expect(() => decodeDocument(noSphere), throwsFormatException);
    final noPlane = encodeDocument(
      buildGreatCircleArc(),
      viewport: const ViewportState(),
    );
    entry(noPlane, 'ab')['parents'] = ['ball'];
    expect(() => decodeDocument(noPlane), throwsFormatException);
  });

  test('a plane whose arc was deleted is left out of the file', () {
    final c = buildGreatCircleArc();
    c.removeWithDependents('bc');
    final json = encodeDocument(c, viewport: const ViewportState());
    final ids = [
      for (final object in json['objects'] as List)
        (object as Map<String, dynamic>)['id'],
    ];
    expect(ids, isNot(contains('bcp')));
    expect(ids, contains('abp'));
  });

  group('a drag that carried an end through the opposite place', () {
    late Construction c;
    late PointOnSphere b;
    late Sphere ball;

    /// `b` carried round the sphere, in the plane of the arc from `a`,
    /// past the place opposite `a`.
    SphereSlideSession carried() {
      final session = SphereSlideSession.start(c, b)!;
      final plane = c.byId('abp')! as GreatCirclePlane;
      final frame = plane.frame!;
      final centre = ball.sphere3!.centre;
      final radius = ball.sphere3!.radius;
      for (var t = 1.3; t < 4.5; t += 0.1) {
        session.update(
          centre + (frame.u * math.cos(t) + frame.v * math.sin(t)) * radius,
        );
      }
      expect(plane.isLongNow, isTrue);
      return session;
    }

    setUp(() {
      c = buildGreatCircleArc();
      b = c.byId('b')! as PointOnSphere;
      ball = c.byId('ball')! as Sphere;
    });

    test('cancelled, leaves the bytes of the document as they were', () {
      final before = bytesOf(c);
      carried().cancel();
      expect(bytesOf(c), before);
    });

    test('ended, is one command whose undo and redo restore the bytes', () {
      final before = bytesOf(c);
      final command = carried().end()!;
      expect(bytesOf(c), before);
      command.apply(c);
      final after = bytesOf(c);
      expect(after, isNot(before));
      // The way is the user's: the drag did not change it.
      expect((c.byId('abp')! as GreatCirclePlane).long, isFalse);
      expect((c.byId('abp')! as GreatCirclePlane).isLongNow, isFalse);
      command.undo(c);
      expect(bytesOf(c), before);
      command.apply(c);
      expect(bytesOf(c), after);
    });
  });
}
