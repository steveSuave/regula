// Intent 026, stage 2: the image of a plane, and the theorem it brings:
// the image of a point of a plane is a point of the image of the plane.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/central_reflection_point.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/homothetic_point.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/space_image.dart';
import 'package:regula/domain/construction/space_incidence.dart';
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

  // A tilted plane with a point placed in it, a centre and a vector off
  // it, a mirror plane and an axis.
  late FreePoint a;
  late FreePoint b;
  late FreePoint up;
  late ThreePointPlane wall;
  late FreePoint inWall;
  late FreePoint centre;
  late FreePoint tip;
  late ThreePointPlane mirror;
  late Segment axis;

  setUp(() {
    c = Construction();
    a = point('a', 0, 0);
    b = point('b', 3, 1);
    up = point('up', 1, 2, 4);
    wall = added(ThreePointPlane(id: 'wall', point1: a, point2: b, point3: up));
    inWall = added(
      FreePoint(id: 'w', position: const Vec2(1.5, 0.75), plane: wall),
    );
    centre = point('o', 5, -2, 3);
    tip = point('tip', -1, 4, 6);
    mirror = added(
      ThreePointPlane(
        id: 'mirror',
        point1: centre,
        point2: tip,
        point3: point('m3', 2, 2, -1),
      ),
    );
    axis = added(Segment(id: 'axis', point1: centre, point2: tip));
  });

  Map<String, TransformSignature> maps() => {
    'translation': TransformSignature(SpaceTransformKind.translation, [
      centre,
      tip,
    ]),
    'point reflection': TransformSignature(SpaceTransformKind.pointReflection, [
      centre,
    ]),
    'homothety': TransformSignature(SpaceTransformKind.homothety, [
      centre,
    ], -1.5),
    'plane reflection': TransformSignature(SpaceTransformKind.planeReflection, [
      mirror,
    ]),
    'axis rotation': TransformSignature(SpaceTransformKind.axisRotation, [
      axis,
    ], 0.8),
  };

  for (final name in [
    'translation',
    'point reflection',
    'homothety',
    'plane reflection',
    'axis rotation',
  ]) {
    group(name, () {
      late TransformSignature map;
      setUp(() => map = maps()[name]!);

      test('the frame is the source frame carried by the map, through a '
          'drag', () {
        final image = added(
          ImagePlane(id: 'image', source: wall, transform: map),
        );
        void check() {
          final t = map.spaceTransform!;
          for (final at in [Vec2.zero, const Vec2(2, -1), const Vec2(-3, 5)]) {
            final expected = t.apply(wall.frame!.lift(at));
            expect(
              image.frame!.lift(at * t.scale).distanceTo(expected),
              lessThan(1e-10),
            );
            expect(
              image.spacePlane!.signedDistance(expected),
              closeTo(0, 1e-10),
            );
          }
        }

        check();
        c.moveFreePoint('b', const Vec2(4, -2));
        c.moveFreePoint('o', const Vec2(1, 1));
        c.setPointHeight('tip', 2);
        check();
      });

      test('the image of the base plane', () {
        final image = added(
          ImagePlane(id: 'image', source: null, transform: map),
        );
        final t = map.spaceTransform!;
        expect(
          image.frame!
              .lift(const Vec2(2, 3) * t.scale)
              .distanceTo(t.apply(const Vec3(2, 3, 0))),
          lessThan(1e-10),
        );
        expect(image.parents, map.parents);
      });

      test('undefined while the source or a parent of the map is', () {
        final image = added(
          ImagePlane(id: 'image', source: wall, transform: map),
        );
        expect(image.isDefined, isTrue);
        // The wall's three points in a line: no wall.
        c.setPointHeight('up', 0);
        c.moveFreePoint('up', const Vec2(6, 2));
        expect(wall.isDefined, isFalse);
        expect(image.isDefined, isFalse);
      });

      test('round-trips through the save format', () {
        added(ImagePlane(id: 'image', source: wall, transform: map));
        added(ImagePlane(id: 'ofBase', source: null, transform: map));
        final encoded = jsonEncode(
          encodeDocument(c, viewport: const ViewportState()),
        );
        expect((jsonDecode(encoded) as Map<String, dynamic>)['version'], 4);
        final decoded = decodeDocument(
          jsonDecode(encoded) as Map<String, dynamic>,
        ).construction;
        for (final id in ['image', 'ofBase']) {
          final before = c.byId(id)! as ImagePlane;
          final after = decoded.byId(id)! as ImagePlane;
          expect(after.source?.id, before.source?.id);
          expect(after.transform.kind, before.transform.kind);
          expect(after.transform.number, before.transform.number);
          expect(
            [for (final p in after.transform.parents) p.id],
            [for (final p in before.transform.parents) p.id],
          );
          expect(after.frame, before.frame);
        }
      });
    });
  }

  test('a map with the wrong parents or number is refused', () {
    for (final bad in [
      TransformSignature(SpaceTransformKind.translation, [centre]),
      TransformSignature(SpaceTransformKind.pointReflection, [mirror]),
      TransformSignature(SpaceTransformKind.homothety, [centre]),
      TransformSignature(SpaceTransformKind.homothety, [centre], double.nan),
      TransformSignature(SpaceTransformKind.planeReflection, [axis]),
      TransformSignature(SpaceTransformKind.axisRotation, [axis]),
      TransformSignature(SpaceTransformKind.axisRotation, [centre], 1),
    ]) {
      expect(bad.isWellFormed, isFalse);
      expect(bad.spaceTransform, isNull);
      expect(
        () => ImagePlane(id: 'x', source: wall, transform: bad),
        throwsArgumentError,
      );
    }
  });

  test('a malformed image plane in a file is a format error', () {
    added(
      ImagePlane(id: 'image', source: wall, transform: maps()['homothety']!),
    );
    final document = encodeDocument(c, viewport: const ViewportState());
    Map<String, dynamic> broken(void Function(Map<String, dynamic>) edit) {
      final copy = jsonDecode(jsonEncode(document)) as Map<String, dynamic>;
      edit(
        (copy['objects'] as List).cast<Map<String, dynamic>>().firstWhere(
          (o) => o['id'] == 'image',
        ),
      );
      return copy;
    }

    for (final bad in [
      broken((o) => (o['params'] as Map)['transform'] = 'shear'),
      broken((o) => (o['params'] as Map).remove('number')),
      broken((o) => o['parents'] = ['wall']),
      broken((o) => o['parents'] = ['wall', 'o', 'tip', 'a']),
      broken((o) => o['parents'] = ['o', 'wall']),
    ]) {
      expect(() => decodeDocument(bad), throwsFormatException);
    }
  });

  group('what lies in an image plane', () {
    late ImagePlane image;
    late TransformSignature reflect;

    setUp(() {
      reflect = maps()['point reflection']!;
      image = added(ImagePlane(id: 'image', source: wall, transform: reflect));
    });

    CentralReflectionPoint reflected(String id, GeoPoint p, [GeoPoint? o]) =>
        added(CentralReflectionPoint(id: id, point: p, center: o ?? centre));

    test('the image, under the same map, of a point of the source', () {
      for (final source in [a, b, up, inWall]) {
        final at = reflected('r${source.id}', source);
        expect(liesIn(at, image), isTrue, reason: source.id);
        expect(
          image.spacePlane!.signedDistance(at.spacePosition!),
          closeTo(0, 1e-10),
        );
      }
      // And what the old rules make of those: a midpoint, a segment.
      final ra = c.byId('ra')! as GeoPoint;
      final rb = c.byId('rb')! as GeoPoint;
      expect(
        liesIn(added(Midpoint(id: 'mid', point1: ra, point2: rb)), image),
        isTrue,
      );
      expect(
        liesIn(added(Segment(id: 'side', point1: ra, point2: rb)), image),
        isTrue,
      );
    });

    test('not the image of a point that is not in the source', () {
      final off = point('off', 7, 7, 7);
      expect(liesIn(reflected('r', off), image), isFalse);
    });

    test('not a source point itself, nor a point that only happens to be '
        'there', () {
      expect(liesIn(a, image), isFalse);
      final at = image.frame!.lift(const Vec2(1, 1));
      final there = point('there', at.x, at.y, at.z);
      expect(
        image.spacePlane!.signedDistance(there.spacePosition!),
        closeTo(0, 1e-10),
      );
      expect(liesIn(there, image), isFalse);
    });

    test('not an image under a map that differs in one thing', () {
      // Another centre in the very same place.
      final twin = point('twin', 5, -2, 3);
      expect(liesIn(reflected('r1', a, twin), image), isFalse);
      // Another kind about the same centre, to the same place.
      expect(
        liesIn(
          added(HomotheticPoint(id: 'h', point: a, center: centre, ratio: -1)),
          image,
        ),
        isFalse,
      );
      // The same kind with another number.
      final dilated = added(
        ImagePlane(
          id: 'dilated',
          source: wall,
          transform: TransformSignature(SpaceTransformKind.homothety, [
            centre,
          ], 2),
        ),
      );
      HomotheticPoint h(String id, double ratio) => added(
        HomotheticPoint(id: id, point: a, center: centre, ratio: ratio),
      );
      expect(liesIn(h('h2', 2), dilated), isTrue);
      expect(liesIn(h('h3', 2.0000001), dilated), isFalse);
      // A translation by the same vector between other points.
      final moved = added(
        ImagePlane(
          id: 'moved',
          source: wall,
          transform: maps()['translation']!,
        ),
      );
      TranslatedPoint t(String id, GeoPoint from, GeoPoint to) => added(
        TranslatedPoint(id: id, point: a, vectorFrom: from, vectorTo: to),
      );
      expect(liesIn(t('t1', centre, tip), moved), isTrue);
      expect(liesIn(t('t2', tip, centre), moved), isFalse);
      expect(liesIn(t('t3', twin, tip), moved), isFalse);
    });

    test('a point of the source that the map holds in place', () {
      // The centre is not in the wall, so nothing is held here.
      expect(liesIn(centre, image), isFalse);
      // About a point of the wall, that point is in the image too.
      final about = added(
        ImagePlane(
          id: 'about',
          source: wall,
          transform: TransformSignature(SpaceTransformKind.pointReflection, [
            inWall,
          ]),
        ),
      );
      expect(liesIn(inWall, about), isTrue);
      expect(liesIn(a, about), isFalse);
      // Mirrored in a plane through two of its points: those two stay.
      final hinge = added(
        ThreePointPlane(id: 'hinge', point1: a, point2: b, point3: centre),
      );
      final folded = added(
        ImagePlane(
          id: 'folded',
          source: wall,
          transform: TransformSignature(SpaceTransformKind.planeReflection, [
            hinge,
          ]),
        ),
      );
      expect(liesIn(a, folded), isTrue);
      expect(liesIn(b, folded), isTrue);
      expect(liesIn(up, folded), isFalse);
      // Turned about a line through two of its points: likewise.
      final spine = added(Segment(id: 'spine', point1: a, point2: up));
      final turned = added(
        ImagePlane(
          id: 'turned',
          source: wall,
          transform: TransformSignature(SpaceTransformKind.axisRotation, [
            spine,
          ], 1),
        ),
      );
      expect(liesIn(a, turned), isTrue);
      expect(liesIn(up, turned), isTrue);
      expect(liesIn(b, turned), isFalse);
    });

    test('the image of the base plane holds the images of base points '
        'while they are in it', () {
      final ofBase = added(
        ImagePlane(id: 'ofBase', source: null, transform: reflect),
      );
      final at = reflected('r', a);
      expect(liesIn(at, ofBase), isTrue);
      c.setPointHeight('a', 2);
      expect(liesIn(at, ofBase), isFalse, reason: 'a has left the base plane');
      c.setPointHeight('a', 0);
      expect(liesIn(at, ofBase), isTrue);
    });

    test('a base of four, reflected, is a base: the pyramid on it is '
        'defined, and follows a drag', () {
      final p = [
        point('p0', 0, 0),
        point('p1', 2, 0),
        point('p2', 2, 2),
        point('p3', 0, 2),
      ];
      final apex = point('apex', 1, 1, 3);
      final source = added(Pyramid(id: 'py', base: p, apex: apex));
      final ofBase = added(
        ImagePlane(id: 'ofBase', source: null, transform: reflect),
      );
      final images = [for (final q in p) reflected('i${q.id}', q)];
      final solid = added(
        Pyramid(
          id: 'image-py',
          base: images,
          apex: reflected('iapex', apex),
          plane: ofBase,
        ),
      );
      expect(solid.isDefined, isTrue);
      expect(solid.volume, closeTo(source.volume!, 1e-10));
      final random = math.Random(8);
      for (var i = 0; i < 20; i++) {
        c.moveFreePoint(
          'p${random.nextInt(4)}',
          Vec2(random.nextDouble() * 4 - 1, random.nextDouble() * 4 - 1),
        );
        c.moveFreePoint(
          'o',
          Vec2(random.nextDouble() * 8, random.nextDouble() * 8),
        );
        c.setPointHeight('o', random.nextDouble() * 6 - 3);
        expect(solid.isDefined, isTrue);
        expect(solid.volume, closeTo(source.volume!, 1e-9));
        for (final corner in images) {
          expect(
            ofBase.spacePlane!.signedDistance(corner.spacePosition!),
            closeTo(0, 1e-9),
          );
        }
      }
      // Lift a source corner: the source has no base, and nor has the
      // image.
      c.setPointHeight('p2', 1);
      expect(source.isDefined, isFalse);
      expect(solid.isDefined, isFalse);
    });
  });

  group('an image that did not leave its plane', () {
    test('a point of a plane reflected in, or dilated from, a point of '
        'it', () {
      final other = added(
        FreePoint(id: 'w2', position: const Vec2(-2, 3), plane: wall),
      );
      expect(
        liesIn(
          added(CentralReflectionPoint(id: 'r', point: a, center: other)),
          wall,
        ),
        isTrue,
      );
      expect(
        liesIn(
          added(HomotheticPoint(id: 'h', point: up, center: b, ratio: 3)),
          wall,
        ),
        isTrue,
      );
      expect(
        liesIn(
          added(CentralReflectionPoint(id: 'r2', point: a, center: centre)),
          wall,
        ),
        isFalse,
        reason: 'the centre is off the plane',
      );
    });
  });
}
