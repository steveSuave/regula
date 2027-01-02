// Intent 031: an arc of a great circle transformed with its sphere is the
// arc between the images of its ends on the image of the sphere.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/transform_images.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'i${ids++}';

  late FreePoint centre;
  late FreePoint tip;
  late ThreePointPlane mirror;
  late Segment axis;
  late Sphere ball;
  late GreatCircleArc short;
  late GreatCircleArc long;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  setUp(() {
    ids = 0;
    c = Construction();
    centre = point('o', 150, -40, 30);
    tip = point('to', 200, 10, 90);
    final m = [
      point('m0', 120, -100),
      point('m1', 140, 100),
      point('m2', 160, -100, 150),
    ];
    mirror = added(
      ThreePointPlane(id: 'mirror', point1: m[0], point2: m[1], point3: m[2]),
    );
    axis = added(Segment(id: 'axis', point1: centre, point2: m[1]));
    ball = added(
      Sphere(
        id: 's',
        centre: point('a', 20, 10, 5),
        through: point('b', 50, 10, 5),
      ),
    );
    PointOnSphere on(String id, Vec3 towards) => added(
      PointOnSphere.near(
        id: id,
        sphere: ball,
        position: ball.spaceCentre! + towards,
      ),
    );
    final p = on('p', const Vec3(3, -4, 12));
    final q = on('q', const Vec3(-5, 2, 3));
    final r = on('r', const Vec3(1, 6, -2));
    final pq = added(
      GreatCirclePlane(id: 'pqp', sphere: ball, start: p, end: q),
    );
    short = added(GreatCircleArc(id: 'pq', plane: pq));
    final qr = added(
      GreatCirclePlane(id: 'qrp', sphere: ball, start: q, end: r, long: true),
    );
    long = added(GreatCircleArc(id: 'qr', plane: qr));
  });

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

  Vec3 at(GreatCircleArc arc, double t) =>
      arc.plane.frame!.lift(arc.circle!.pointAt(arc.sweep! * t));

  for (final MapEntry(key: name, value: map) in maps.entries) {
    test('$name: the image of an arc with its sphere is an arc of the image '
        'sphere between the images of its ends, the same way round', () {
      final figure = <GeoObject>[ball, short, long];
      for (final arc in [short, long]) {
        expect(
          TransformImages.hasImage(
            map().transform,
            arc,
            figure: figure.toSet(),
          ),
          isTrue,
        );
      }
      final result = map().build(figure);
      expect(result.leftInPlane, 0);
      result.added.forEach(c.add);
      final sphere = result.images[0] as GeoSphere;
      final scale = sphere.sphere3!.radius / ball.sphere3!.radius;
      for (final (index, source) in [short, long].indexed) {
        final image = result.images[index + 1] as GreatCircleArc;
        expect(image.isDefined, isTrue);
        expect(image.sphere, same(sphere));
        expect(image.plane.long, source.plane.long);
        expect(image.sweep, closeTo(source.sweep!, 1e-9));
        expect(image.plane.isInternal, isTrue);
        // The middle of the image is the image of the middle: it is at
        // the same distance from the images of the two ends.
        for (final t in [0.0, 0.5, 1.0]) {
          expect(
            at(image, t).distanceTo(image.start.spacePosition!),
            closeTo(
              at(source, t).distanceTo(source.start.spacePosition!) * scale,
              1e-8,
            ),
          );
          expect(
            at(image, t).distanceTo(image.end.spacePosition!),
            closeTo(
              at(source, t).distanceTo(source.end.spacePosition!) * scale,
              1e-8,
            ),
          );
        }
      }
      // What was made is a document that reads back.
      final json = encodeDocument(c, viewport: const ViewportState());
      final again = encodeDocument(
        decodeDocument(json).construction,
        viewport: const ViewportState(),
      );
      expect(jsonEncode(again), jsonEncode(json));
    });

    test('$name: an arc without its sphere has no image', () {
      expect(
        TransformImages.hasImage(map().transform, short, figure: {short}),
        isFalse,
      );
    });
  }

  test('a map of the plane has no image of it either', () {
    expect(
      TransformImages.hasImage(
        ObjectTransform.rotate,
        short,
        figure: {ball, short},
      ),
      isFalse,
    );
  });
}
