// Intent 033: a tangent plane over an image sphere and an image point is
// saved and read as any tangent plane. A round trip of what the builder
// makes, which DECISIONS asks of every new image.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/transform_images.dart';

void main() {
  for (final transform in [
    ObjectTransform.reflectInPlane,
    ObjectTransform.dilate,
    ObjectTransform.translate,
  ]) {
    test('the image of a tangent plane by $transform comes back touching', () {
      final c = Construction();
      FreePoint point(String id, double x, double y, [double height = 0]) {
        final p = FreePoint(id: id, position: Vec2(x, y), height: height);
        c.add(p);
        return p;
      }

      final centre = point('o', 150, -40, 30);
      final tip = point('to', 200, 10, 90);
      final mirror = ThreePointPlane(
        id: 'mirror',
        point1: point('m0', 120, -100),
        point2: point('m1', 140, 100),
        point3: point('m2', 160, -100, 150),
      );
      final ball = Sphere(
        id: 's',
        centre: point('a', 20, 10, 5),
        through: point('b', 50, 10, 5),
      );
      c
        ..add(mirror)
        ..add(ball);
      final touch = PointOnSphere.near(
        id: 'g',
        sphere: ball,
        position: ball.spaceCentre! + const Vec3(3, -4, 12),
      );
      final tangent = SphereTangentPlane(id: 'tp', sphere: ball, point: touch);
      c
        ..add(touch)
        ..add(tangent);
      var ids = 0;
      final result = TransformImages(
        transform: transform,
        newId: () => 'i${ids++}',
        objects: c.objects,
        mirrorPlane: transform == ObjectTransform.reflectInPlane
            ? mirror
            : null,
        params: switch (transform) {
          ObjectTransform.dilate => [centre],
          ObjectTransform.translate => [centre, tip],
          _ => const [],
        },
        ratio: transform == ObjectTransform.dilate ? -1.5 : null,
      ).build([ball, tangent]);
      result.added.forEach(c.add);
      final made = result.images.last as SphereTangentPlane;

      final json = jsonDecode(
        jsonEncode(encodeDocument(c, viewport: const ViewportState())),
      ) as Map<String, dynamic>;
      final back = decodeDocument(json).construction;
      final plane = back.byId(made.id)! as SphereTangentPlane;
      expect(plane.sphere.id, made.sphere.id);
      expect(plane.point.id, made.point.id);
      expect(onSphere(plane.point, plane.sphere), isTrue);
      expect(plane.isDefined, isTrue);
      expect(
        plane.frame!.origin.distanceTo(made.frame!.origin),
        lessThan(1e-9),
      );
      expect(
        plane.frame!.normal.distanceTo(made.frame!.normal),
        lessThan(1e-9),
      );
    });
  }
}
