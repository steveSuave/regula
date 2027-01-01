// Intent 033: a tangent plane transformed with its sphere is the tangent
// plane of the image sphere at the image point.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/image_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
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
  late PointOnSphere touch;
  late SphereTangentPlane tangent;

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
    touch = added(
      PointOnSphere.near(
        id: 'g',
        sphere: ball,
        position: ball.spaceCentre! + const Vec3(3, -4, 12),
      ),
    );
    tangent = added(SphereTangentPlane(id: 'tp', sphere: ball, point: touch));
  });

  TransformImages dilation(double ratio, [GeoPoint? about]) => TransformImages(
    transform: ObjectTransform.dilate,
    newId: newId,
    objects: c.objects,
    params: [about ?? centre],
    ratio: ratio,
  );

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
    'dilate by 2': () => dilation(2),
    'dilate by -1/2': () => dilation(-0.5),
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

  /// Moves the free points named, at random, [check]ing after each.
  void shaken(List<String> ids, void Function() check) {
    final random = math.Random(11);
    for (var i = 0; i < 60; i++) {
      for (final id in ids) {
        final p = c.byId(id)! as FreePoint;
        c.moveFreePoint(
          id,
          p.chartPosition +
              Vec2(random.nextDouble() * 8 - 4, random.nextDouble() * 8 - 4),
        );
        c.setFreePointHeight(id, p.height + random.nextDouble() * 6 - 3);
      }
      check();
    }
  }

  for (final MapEntry(key: name, value: map) in maps.entries) {
    test('$name: with its sphere, the image is the tangent plane of the '
        'image sphere at the image point, and is where the map puts the '
        'source, through a drag', () {
      final result = map().build([ball, tangent]);
      result.added.forEach(c.add);
      final [sphere as GeoSphere, plane as SphereTangentPlane] = result.images;
      expect(plane.sphere, same(sphere));
      expect(plane.point, isNot(same(touch)));
      // The image of the touching point came with it.
      expect(result.added, contains(plane.point));
      expect(onSphere(plane.point, sphere), isTrue);
      expect(liesIn(plane.point, plane), isTrue);
      // What an image of a plane as a plane would have been.
      final asPlane = (map().build([tangent]).images.single as ImagePlane)
        ..recompute();
      void check() {
        asPlane.recompute();
        expect(plane.isDefined, isTrue);
        final r = sphere.sphere3!.radius;
        final frame = plane.frame!;
        expect(
          frame.heightOf(sphere.spaceCentre!),
          closeTo(-r, 1e-9 * (1 + r)),
        );
        expect(frame.origin, plane.point.spacePosition);
        // The same plane as the source's, carried.
        final carried = asPlane.frame!;
        expect(frame.heightOf(carried.origin).abs(), lessThan(1e-7));
        expect(
          frame.normal.normalizedOrNull!
              .cross(carried.normal.normalizedOrNull!)
              .norm,
          lessThan(1e-9),
        );
      }

      check();
      shaken(['a', 'b', 'o', 'to', 'm0', 'm2'], check);
    });
  }

  test('alone it is the image of a plane as before, and no point is made', () {
    final result = maps['reflect in a plane']!().build([tangent]);
    expect(result.images.single, isA<ImagePlane>());
    expect(result.added, [result.images.single]);
  });

  test('with a sphere that is not its own it is the image of a plane, and '
      'no point is made for it', () {
    final other = added(
      Sphere(id: 't', centre: point('ta', -40, 0, 8), through: ball.through),
    );
    final result = maps['translate']!().build([other, tangent]);
    final [_, plane] = result.images;
    expect(plane, isA<ImagePlane>());
    expect(result.added.whereType<GeoPoint>(), hasLength(2));
  });

  test('done again it adds nothing', () {
    final first = maps['rotate about a line']!().build([ball, touch, tangent]);
    first.added.forEach(c.add);
    final again = maps['rotate about a line']!().build([ball, touch, tangent]);
    expect(again.added, isEmpty);
    expect(again.images, first.images);
  });

  test('at a point the map holds in place, the image touches there', () {
    final result = dilation(2, touch).build([ball, tangent]);
    result.added.forEach(c.add);
    final [sphere as GeoSphere, plane as SphereTangentPlane] = result.images;
    expect(plane.point, same(touch));
    expect(plane.sphere, same(sphere));
    expect(plane.isDefined, isTrue);
    // Two spheres that touch at a point share their tangent plane there.
    expect(plane.frame!.origin, tangent.frame!.origin);
    expect(
      plane.frame!.normal.normalizedOrNull!
          .cross(tangent.frame!.normal.normalizedOrNull!)
          .norm,
      lessThan(1e-12),
    );
  });
}
