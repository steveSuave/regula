// Intent 021, stage B: the image of a part under a transform of space
// is the part of the image, on the matching side.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/macro_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_image.dart';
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
    tip = FreePoint(id: 'tip', position: const Vec2(200, 10), height: 90);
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

  /// Every vertex of [source], carried by the map [image] was made by,
  /// is a vertex of [image], and [image] has no vertex anywhere else:
  /// the image of the part and not the other part of the image.
  ///
  /// Places and not counts. The fixtures' planes pass through corners
  /// of the cube, where rounding decides which side a corner is classed
  /// on, and it decides again in the image: a corner kept comes with
  /// cut points of its edges that are the same place to rounding.
  void expectImageOf(PolyhedronPart image, PolyhedronPart source) {
    final map = (image.plane as ImagePlane).transform.spaceTransform!;
    final from = [for (final v in source.spaceVertices!) map.apply(v)];
    final to = image.spaceVertices!;
    const reach = 1e-6;
    for (final at in from) {
      expect(
        to.any((w) => w.distanceTo(at) < reach),
        isTrue,
        reason: 'no vertex at $at, the image of one',
      );
    }
    for (final w in to) {
      expect(
        from.any((at) => at.distanceTo(w) < reach),
        isTrue,
        reason: 'a vertex at $w that is the image of none',
      );
    }
    expect(
      image.volume,
      closeTo(source.volume! * math.pow(map.scale.abs(), 3), 1e-3),
    );
    expect(
      image.surfaceArea,
      closeTo(source.surfaceArea! * math.pow(map.scale, 2), 1e-4),
    );
  }

  for (final name in maps.keys) {
    group(name, () {
      setUp(() {
        c = buildCubeCornerCut();
        addParams();
      });

      test('a part: the part of the image of its solid, on the side that '
          'is the image of its side; what the cut hid is hidden', () {
        for (final id in const ['corner', 'rest']) {
          final source = c.byId(id)! as PolyhedronPart;
          final result = maps[name]!().build([source]);
          result.added.forEach(c.add);
          final image = result.images.single as PolyhedronPart;
          expect(result.added.last, same(image));
          expect(image.attributes.visible, isTrue);
          expect(image.isDefined, isTrue);
          expectImageOf(image, source);
          final solid = image.solid;
          expect(solid, isA<Prism>());
          expect(solid.attributes.visible, isFalse);
          expect(image.plane.attributes.visible, isFalse);
          expect((image.plane as ImagePlane).source, same(source.plane));
          if (id == 'corner') {
            // The cube's image, its twelve edges and both planes, once.
            expect(result.added.whereType<Prism>(), hasLength(1));
            expect(result.added.whereType<Segment>(), hasLength(12));
            expect(
              result.added.whereType<Segment>().every(
                (s) => !s.attributes.visible,
              ),
              isTrue,
            );
            expect(result.added.whereType<GeoPoint>(), hasLength(8));
          } else {
            // The other part of the same image: nothing but itself.
            expect(result.added, [image]);
          }
        }
        // The two images fill the image of the cube.
        final images = c.objects.whereType<PolyhedronPart>().where(
          (p) => p.plane is ImagePlane,
        );
        expect(images, hasLength(2));
        expect(
          images.fold<double>(0, (sum, p) => sum + p.volume!),
          closeTo(images.first.solid.volume!, 1e-3),
        );
      });

      test('follows the cube, the plane and the map', () {
        final source = c.byId('corner')! as PolyhedronPart;
        final result = maps[name]!().build([source]);
        result.added.forEach(c.add);
        final image = result.images.single as PolyhedronPart;
        final free = c.objects.whereType<FreePoint>().toList();
        c
          ..moveFreePoint(free[1].id, free[1].position! + const Vec2(25, 10))
          ..moveFreePoint('o', const Vec2(170, -60))
          ..setFreePointHeight('o', -20)
          ..moveFreePoint('m1', const Vec2(150, 120));
        expect(image.isDefined, isTrue);
        expectImageOf(image, source);
      });

      test('with its plane in the figure, the plane\'s image is the one '
          'it is cut by, and is seen', () {
        final source = c.byId('rest')! as PolyhedronPart;
        final result = maps[name]!().build([source, source.plane]);
        result.added.forEach(c.add);
        final image = result.images.whereType<PolyhedronPart>().single;
        final plane = result.images.whereType<ImagePlane>().single;
        expect(image.plane, same(plane));
        expect(plane.attributes.visible, isTrue);
        expect(
          result.added.whereType<ImagePlane>().where(
            (p) => identical(p.source, source.plane),
          ),
          hasLength(1),
        );
        expectImageOf(image, source);
      });
    });
  }

  test('a part of a part: each solid on the way down is imaged, hidden, '
      'and the image is the part of the image', () {
    c = buildCubeCutTwice();
    addParams();
    for (final name in maps.keys) {
      final before = c.objects.length;
      final source = c.byId('far')! as PolyhedronPart;
      final result = maps[name]!().build([source]);
      final command = MacroCommand([
        for (final added in result.added) AddObjectCommand(added),
      ])..apply(c);
      final image = result.images.single as PolyhedronPart;
      expectImageOf(image, source);
      final slab = image.solid as PolyhedronPart;
      expect(slab.attributes.visible, isFalse);
      expect(slab.solid, isA<Prism>());
      expect(slab.solid.attributes.visible, isFalse);
      expectImageOf(slab, source.solid as PolyhedronPart);
      command.undo(c);
      expect(c.objects.length, before, reason: name);
    }
  });

  test('a part has no image under a transform of one plane, and has one '
      'under each transform of space', () {
    c = buildCubeCornerCut();
    final part = c.byId('corner')! as PolyhedronPart;
    for (final transform in ObjectTransform.values) {
      expect(
        TransformImages.hasImage(transform, part),
        transform.inSpace,
        reason: '$transform',
      );
    }
  });

  test('a signature says whether its map turns a right hand into a left '
      'one, as the map itself does', () {
    c = buildCubeCornerCut();
    addParams();
    final signatures = {
      const TransformSignature(SpaceTransformKind.translation, []): false,
      TransformSignature(SpaceTransformKind.translation, [centre, tip]): false,
      TransformSignature(SpaceTransformKind.pointReflection, [centre]): true,
      TransformSignature(SpaceTransformKind.homothety, [centre], 3): false,
      TransformSignature(SpaceTransformKind.homothety, [centre], -3): true,
      TransformSignature(SpaceTransformKind.planeReflection, [mirror]): true,
      TransformSignature(SpaceTransformKind.axisRotation, [axis], 2): false,
    };
    for (final MapEntry(key: signature, value: reverses)
        in signatures.entries) {
      expect(signature.reversesOrientation, reverses, reason: '$signature');
      final map = signature.spaceTransform;
      if (map != null) {
        expect(map.reversesOrientation, reverses);
        // The image frame's normal is the source's carried and, under
        // such a map, turned over.
        final frame = mirror.frame!;
        final carried = map.applyVector(frame.normal);
        final image = map.applyFrame(frame)!;
        expect(image.normal.dot(carried) < 0, reverses);
      }
    }
  });
}
