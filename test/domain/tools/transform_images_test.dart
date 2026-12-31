import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/reflected_point.dart';
import 'package:regula/domain/construction/objects/rotated_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/transform_images.dart';

void main() {
  late int nextId;
  String newId() => 'n${nextId++}';

  setUp(() => nextId = 0);

  group('a point the transform holds in place is its own image', () {
    late FreePoint a;
    late FreePoint b;
    late Segment side;

    setUp(() {
      a = FreePoint(id: 'a', position: const Vec2(1, 1));
      b = FreePoint(id: 'b', position: const Vec2(4, 1));
      side = Segment(id: 'ab', point1: a, point2: b);
    });

    TransformImages about(ObjectTransform transform, GeoPoint center) =>
        TransformImages(
          transform: transform,
          newId: newId,
          objects: [a, b, side],
          params: [center],
          angle: math.pi / 2,
          ratio: -2,
        );

    for (final transform in [
      ObjectTransform.rotate,
      ObjectTransform.reflectAboutPoint,
      ObjectTransform.dilate,
    ]) {
      test('${transform.name}: a side about its own end keeps that end', () {
        final built = about(transform, a).build([side]);

        expect(built.added, hasLength(2));
        final image = built.added.last as Segment;
        expect(built.images.single, same(image));
        expect(image.point1, same(a));
        expect(image.point2, same(built.added.first));
        expect(image.point2.parents.first, same(b));
      });

      test('${transform.name}: the centre itself has nothing to add', () {
        final built = about(transform, a).build([a]);

        expect(built.added, isEmpty);
        expect(built.images.single, same(a));
      });
    }

    test('rotate: the image end is where the rotation puts it', () {
      final built = about(ObjectTransform.rotate, a).build([side]);
      final end = built.added.first as RotatedPoint;
      expect(end.position!.closeTo(const Vec2(1, 4), 1e-12), isTrue);
    });

    test('translate holds nothing: its tail is imaged like any point', () {
      final built = TransformImages(
        transform: ObjectTransform.translate,
        newId: newId,
        objects: [a, b, side],
        params: [a, b],
      ).build([side]);

      // Two image points and the segment.
      expect(built.added, hasLength(3));
    });
  });

  group('reflection in a line', () {
    late FreePoint a;
    late FreePoint b;
    late FreePoint c;
    late LineThroughTwoPoints mirror;

    setUp(() {
      a = FreePoint(id: 'a', position: const Vec2(0, 0));
      b = FreePoint(id: 'b', position: const Vec2(4, 0));
      c = FreePoint(id: 'c', position: const Vec2(1, 3));
      mirror = LineThroughTwoPoints(id: 'ab', point1: a, point2: b);
    });

    TransformImages reflect(List<GeoObject> objects) => TransformImages(
      transform: ObjectTransform.reflectAboutLine,
      newId: newId,
      objects: objects,
      mirror: mirror,
    );

    test('a triangle reflected in its own side: one new corner, two sides', () {
      final ab = Segment(id: 's1', point1: a, point2: b);
      final bc = Segment(id: 's2', point1: b, point2: c);
      final ca = Segment(id: 's3', point1: c, point2: a);
      final objects = [a, b, c, mirror, ab, bc, ca];

      final built = reflect(objects).build([ab, bc, ca]);

      // The image of c, and the two sides that leave the mirror. The side
      // on the mirror is its own image.
      expect(built.added, hasLength(3));
      final image = built.added.first as ReflectedPoint;
      expect(image.position!.closeTo(const Vec2(1, -3), 1e-12), isTrue);
      expect(built.images.first, same(ab));
      final bcImage = built.images[1] as Segment;
      expect(bcImage.point1, same(b));
      expect(bcImage.point2, same(image));
      final caImage = built.images[2] as Segment;
      expect(caImage.point1, same(image));
      expect(caImage.point2, same(a));
    });

    test('a point glued to the mirror is its own image', () {
      final glued = PointOnObject(id: 'g', curve: mirror, parameter: 0.3);

      final built = reflect([a, b, mirror, glued]).build([glued]);

      expect(built.added, isEmpty);
      expect(built.images.single, same(glued));
    });

    test('a point that only happens to lie on the mirror is imaged', () {
      final on = FreePoint(id: 'p', position: const Vec2(2, 0));

      final built = reflect([a, b, mirror, on]).build([on]);

      expect(built.added.single, isA<ReflectedPoint>());
    });
  });
}
