// Intent 026, stage 2: a point reflected in a point, and a point dilated,
// take a value in space when a parent has none in the common sheet, as a
// translated point does.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/central_reflection_point.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/homothetic_point.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/space_image.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';

void main() {
  late Construction c;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double z = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: z));

  void close(Vec3? actual, Vec3 expected) {
    expect(actual, isNotNull);
    expect(actual!.distanceTo(expected), lessThan(1e-12), reason: '$actual');
  }

  setUp(() => c = Construction());

  group('with nothing lifted, the planar value is what it was', () {
    test('a reflection in a point', () {
      final p = point('p', 1, 2);
      final o = point('o', 4, -1);
      final image = added(CentralReflectionPoint(id: 'i', point: p, center: o));
      expect(image.position, const Vec2(7, -4));
      expect(image.projPoint, isNotNull);
      close(image.spacePosition, const Vec3(7, -4, 0));
    });

    test('a dilation', () {
      final p = point('p', 1, 2);
      final o = point('o', 4, -1);
      final image = added(
        HomotheticPoint(id: 'i', point: p, center: o, ratio: -2),
      );
      expect(image.position, const Vec2(10, -7));
      expect(image.projPoint, isNotNull);
    });
  });

  for (final (name, pz, oz) in [
    ('a lifted source', 3.0, 0.0),
    ('a lifted centre', 0.0, 5.0),
    ('both lifted', 3.0, 5.0),
  ]) {
    test('$name: a reflection in a point is taken in space', () {
      final p = point('p', 1, 2, pz);
      final o = point('o', 4, -1, oz);
      final image = added(CentralReflectionPoint(id: 'i', point: p, center: o));
      expect(image.projPoint, isNull);
      expect(image.position, isNull);
      expect(image.isDefined, isTrue);
      close(image.spacePosition, Vec3(7, -4, 2 * oz - pz));
      expect(image.spacePoint, isNotNull);
    });

    test('$name: a dilation is taken in space', () {
      final p = point('p', 1, 2, pz);
      final o = point('o', 4, -1, oz);
      for (final ratio in [2.0, -0.5]) {
        final image = HomotheticPoint(
          id: 'i$ratio',
          point: p,
          center: o,
          ratio: ratio,
        );
        expect(image.projPoint, isNull);
        expect(image.isDefined, isTrue);
        close(
          image.spacePosition,
          Vec3(4 + ratio * -3, -1 + ratio * 3, oz + ratio * (pz - oz)),
        );
      }
    });
  }

  test('the image follows a lift and comes back to the sheet with it', () {
    final p = point('p', 1, 2);
    final o = point('o', 4, -1);
    final image = added(CentralReflectionPoint(id: 'i', point: p, center: o));
    c.setPointHeight('p', 3);
    expect(image.position, isNull);
    close(image.spacePosition, const Vec3(7, -4, -3));
    c.setPointHeight('p', 0);
    expect(image.position, const Vec2(7, -4));
  });

  test('parents on two sheets: no planar value, and a place in space', () {
    final a = point('a', 0, 0);
    final b = point('b', 1, 0);
    final up = point('up', 0, 0, 1);
    final wall = added(
      ThreePointPlane(id: 'wall', point1: a, point2: b, point3: up),
    );
    // (2, 3) in the wall's coordinates is (2, 0, 3) in space.
    final onWall = added(
      FreePoint(id: 'w', position: const Vec2(2, 3), plane: wall),
    );
    final o = point('o', 0, 1);
    final reflected = added(
      CentralReflectionPoint(id: 'r', point: onWall, center: o),
    );
    expect(reflected.sheet, Sheet.none);
    expect(reflected.projPoint, isNull);
    close(reflected.spacePosition, const Vec3(-2, 2, -3));
    final dilated = added(
      HomotheticPoint(id: 'h', point: onWall, center: o, ratio: 3),
    );
    expect(dilated.projPoint, isNull);
    close(dilated.spacePosition, const Vec3(6, -2, 9));
  });

  group('the map each image applies', () {
    test('is the one that takes the source to the image', () {
      final p = point('p', 1, 2, 3);
      final o = point('o', 4, -1, 5);
      final q = point('q', -2, 0, 1);
      final images = <SpaceImage>[
        added(CentralReflectionPoint(id: 'r', point: p, center: o)),
        added(HomotheticPoint(id: 'h', point: p, center: o, ratio: -1.5)),
        added(TranslatedPoint(id: 't', point: p, vectorFrom: o, vectorTo: q)),
      ];
      for (final image in images) {
        expect(image.imageOf, same(p));
        close(
          image.spaceTransform!.apply(p.spacePosition!),
          image.spacePosition!,
        );
      }
    });

    test('has a signature that is equal exactly for the same map', () {
      final p = point('p', 1, 2, 3);
      final p2 = point('p2', 0, 0, 1);
      final o = point('o', 4, -1, 5);
      final o2 = point('o2', 4, -1, 5);
      TransformSignature r(GeoPoint s, GeoPoint centre) =>
          CentralReflectionPoint(
            id: 'x',
            point: s,
            center: centre,
          ).transformSignature;
      TransformSignature h(GeoPoint centre, double ratio) => HomotheticPoint(
        id: 'x',
        point: p,
        center: centre,
        ratio: ratio,
      ).transformSignature;
      TransformSignature t(GeoPoint from, GeoPoint to) => TranslatedPoint(
        id: 'x',
        point: p,
        vectorFrom: from,
        vectorTo: to,
      ).transformSignature;
      expect(r(p, o), r(p2, o), reason: 'the source is not the map');
      expect(r(p, o).hashCode, r(p2, o).hashCode);
      expect(r(p, o), isNot(r(p, o2)), reason: 'a centre in the same place');
      expect(h(o, 2), h(o, 2));
      expect(h(o, 2), isNot(h(o, 2.0000001)));
      expect(h(o, 2), isNot(h(o2, 2)));
      expect(h(o, -1), isNot(r(p, o)), reason: 'another kind');
      expect(t(o, o2), t(o, o2));
      expect(t(o, o2), isNot(t(o2, o)));
    });
  });
}
