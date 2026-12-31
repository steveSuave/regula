// Intent 021, stage C: the image of a part of a round solid under a
// transform of space is the part of the image, on the matching side.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/transform_images.dart';

import '../../kitchen_sink.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'i${ids++}';

  late FreePoint centre;
  late FreePoint tip;
  late ThreePointPlane mirror;
  late Segment axis;

  /// A centre and a vector off every plane, a mirror that leans, and an
  /// axis askew.
  void addParams() {
    centre = FreePoint(id: 'o', position: const Vec2(150, -40), height: 30);
    tip = FreePoint(id: 'to', position: const Vec2(200, 10), height: 90);
    final m = [
      FreePoint(id: 'm0', position: const Vec2(120, -100)),
      FreePoint(id: 'm1', position: const Vec2(140, 100)),
      FreePoint(id: 'm2', position: const Vec2(160, -100), height: 150),
    ];
    mirror = ThreePointPlane(
      id: 'mirror',
      point1: m[0],
      point2: m[1],
      point3: m[2],
    );
    axis = Segment(id: 'axis', point1: centre, point2: m[1]);
    for (final object in <GeoObject>[centre, tip, ...m, mirror, axis]) {
      c.add(object);
    }
  }

  final maps = <String, TransformImages Function()>{
    'translate': () => TransformImages(
      transform: ObjectTransform.translate,
      newId: newId,
      objects: c.objects,
      params: [centre, tip],
    ),
    'reflect in a point': () => TransformImages(
      transform: ObjectTransform.reflectAboutPoint,
      newId: newId,
      objects: c.objects,
      params: [centre],
    ),
    'dilate by 2': () => TransformImages(
      transform: ObjectTransform.dilate,
      newId: newId,
      objects: c.objects,
      params: [centre],
      ratio: 2,
    ),
    'dilate by -1/2': () => TransformImages(
      transform: ObjectTransform.dilate,
      newId: newId,
      objects: c.objects,
      params: [centre],
      ratio: -0.5,
    ),
    'reflect in a plane': () => TransformImages(
      transform: ObjectTransform.reflectInPlane,
      newId: newId,
      objects: c.objects,
      mirrorPlane: mirror,
    ),
    'rotate about a line': () => TransformImages(
      transform: ObjectTransform.rotateAboutLine,
      newId: newId,
      objects: c.objects,
      axis: axis,
      angle: 1.1,
    ),
  };

  /// [image] is [source] carried by the map it was made by: where its
  /// middle is, which is on the source's side of the cut, and what it
  /// measures.
  void expectImageOf(RoundPart image, RoundPart source) {
    final map = (image.plane! as ImagePlane).transform.spaceTransform!;
    final scale = map.scale.abs();
    expect(
      image.spaceCentre!.distanceTo(map.apply(source.spaceCentre!)),
      lessThan(1e-6),
    );
    expect(
      image.volume,
      closeTo(source.volume! * math.pow(scale, 3), 1e-9 * image.volume!),
    );
    expect(
      image.surfaceArea,
      closeTo(
        source.surfaceArea! * math.pow(scale, 2),
        1e-9 * image.surfaceArea!,
      ),
    );
    expect(
      image.lateralArea,
      closeTo(
        source.lateralArea! * math.pow(scale, 2),
        1e-9 * image.lateralArea!,
      ),
    );
    // And the cut itself is carried.
    expect(
      image
          .faceAnchor(image.cutFace)!
          .distanceTo(map.apply(source.faceAnchor(source.cutFace)!)),
      lessThan(1e-6),
    );
  }

  for (final name in maps.keys) {
    group(name, () {
      setUp(() {
        c = buildRoundParts();
        addParams();
      });

      test('each part: the part of the image of its solid, on the side '
          'that is the image of its side; what the cut hid is hidden', () {
        for (final (first, second) in const [
          ('frustum', 'tip'),
          ('cap', 'rest'),
          ('wedge', 'stump'),
        ]) {
          final images = <RoundPart>[];
          for (final id in [first, second]) {
            final source = c.byId(id)! as RoundPart;
            final result = maps[name]!().build([source]);
            result.added.forEach(c.add);
            final image = result.images.single as RoundPart;
            images.add(image);
            expect(result.added.last, same(image));
            expect(image.isDefined, isTrue, reason: id);
            expect(image.attributes.visible, isTrue);
            expectImageOf(image, source);
            expect(image.solid.runtimeType, source.solid.runtimeType);
            expect(image.solid.attributes.visible, isFalse);
            expect(image.plane!.attributes.visible, isFalse);
            expect((image.plane! as ImagePlane).source, same(source.plane));
            if (id == first) {
              // The solid's image comes with it, once, and the circles
              // the cut hid are hidden in the image too.
              expect(result.added.whereType<GeoRoundSolid>(), hasLength(2));
              expect(
                result.added.whereType<GeoCircle>().every(
                  (circle) => !circle.attributes.visible,
                ),
                isTrue,
                reason: id,
              );
              expect(
                result.added.whereType<SolidEndCircle>(),
                hasLength(id == 'wedge' ? 1 : 0),
              );
            } else {
              // The other part of the same image: nothing but itself.
              expect(result.added, [image]);
            }
          }
          expect(images[1].solid, same(images[0].solid));
          expect(images[1].plane, same(images[0].plane));
          expect(images[1].side, -images[0].side);
          expect(
            images[0].volume! + images[1].volume!,
            closeTo(images[0].solid.volume!, 1e-9 * images[0].solid.volume!),
          );
        }
      });

      test('follows the solid, the plane and the map', () {
        final sources = [
          for (final id in const ['tip', 'cap', 'wedge'])
            c.byId(id)! as RoundPart,
        ];
        final result = maps[name]!().build(sources);
        result.added.forEach(c.add);
        final images = result.images.cast<RoundPart>();
        c
          ..moveFreePoint('kr', const Vec2(-190, 20))
          ..moveFreePoint('sr', const Vec2(70, 10))
          ..moveFreePoint('yt', const Vec2(270, -10))
          ..setFreePointHeight('level1', 100)
          ..setFreePointHeight('over0', 110)
          ..setFreePointHeight('s2', 150)
          ..moveFreePoint('o', const Vec2(170, -60))
          ..setFreePointHeight('o', -20)
          ..moveFreePoint('m1', const Vec2(150, 120));
        for (final (i, image) in images.indexed) {
          expect(image.isDefined, isTrue);
          expectImageOf(image, sources[i]);
        }
      });
    });
  }

  test('a part cut by the base plane: the image is cut by the image of '
      'the base plane, made hidden', () {
    c = buildSphereCap();
    addParams();
    final sphere = c.byId('sphere')! as Sphere;
    final half = RoundPart(id: 'half', solid: sphere, plane: null, side: -1);
    c.add(half);
    for (final name in maps.keys) {
      final result = maps[name]!().build([half]);
      final before = c.objects.length;
      result.added.forEach(c.add);
      final image = result.images.single as RoundPart;
      final plane = image.plane! as ImagePlane;
      expect(plane.source, isNull);
      expect(plane.attributes.visible, isFalse);
      expectImageOf(image, half);
      for (final object in result.added.reversed) {
        c.removeWithDependents(object.id);
      }
      expect(c.objects.length, before);
    }
  });

  test('a round part has no image under a transform of one plane, and '
      'has one under each transform of space', () {
    c = buildRoundParts();
    for (final id in const ['tip', 'cap', 'wedge']) {
      final part = c.byId(id)! as RoundPart;
      for (final transform in ObjectTransform.values) {
        expect(
          TransformImages.hasImage(transform, part),
          transform.inSpace,
          reason: '$id under $transform',
        );
      }
    }
  });
}
