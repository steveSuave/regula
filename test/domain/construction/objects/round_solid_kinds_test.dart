// Intent 004, milestone 5, stage C: the cone, the cylinder, and the
// circle of a cylinder's far end.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/arc.dart';
import 'package:regula/domain/construction/objects/bifocal_conic.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/sector.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_content.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';

void main() {
  late Construction c;

  FreePoint point(
    String id,
    double x,
    double y, [
    double height = 0,
    GeoPlane? plane,
  ]) {
    final p = FreePoint(
      id: id,
      position: Vec2(x, y),
      height: height,
      plane: plane,
    );
    c.add(p);
    return p;
  }

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A circle of radius 30 about (10, 20) on the base plane.
  CircleCenterPoint base() => added(
    CircleCenterPoint(
      id: 'base',
      center: point('o', 10, 20),
      onCircle: point('r', 40, 20),
    ),
  );

  setUp(() => c = Construction());

  group('a cone', () {
    test('right: a third of the base times the height', () {
      final cone = added(
        Cone(id: 'cone', base: base(), apex: point('a', 10, 20, 50)),
      );
      expect(cone.isDefined, isTrue);
      expect(cone.volume, closeTo(math.pi * 900 * 50 / 3, 1e-9));
      expect(cone.shape!.apex, const Vec3(10, 20, 50));
      expect(cone.shape!.centre, const Vec3(10, 20, 0));
      expect(cone.shape!.radius, 30);
      expect(cone.spaceCentre, const Vec3(10, 20, 12.5));
      expect(cone.sheet, Sheet.none);
      expect(hasSpaceContent(c.objects), isTrue);
    });

    test('oblique: the same volume on the same base and height, and the '
        'apex may be on either side', () {
      final cone = added(
        Cone(id: 'cone', base: base(), apex: point('a', 200, -70, 50)),
      );
      expect(cone.volume, closeTo(math.pi * 900 * 50 / 3, 1e-9));
      c.setFreePointHeight('a', -50);
      expect(cone.volume, closeTo(math.pi * 900 * 50 / 3, 1e-9));
      expect(cone.shape!.height, -50);
    });

    test('with its apex in the base plane it is flat: volume 0, and '
        'still there', () {
      final cone = added(
        Cone(id: 'cone', base: base(), apex: point('a', 10, 20, 50)),
      );
      c.setFreePointHeight('a', 0);
      expect(cone.isDefined, isTrue);
      expect(cone.volume, 0);
      c.setFreePointHeight('a', 1e-9);
      expect(cone.volume, greaterThan(0));
    });

    test('follows its base and its apex', () {
      final cone = added(
        Cone(id: 'cone', base: base(), apex: point('a', 10, 20, 50)),
      );
      c.moveFreePoint('r', const Vec2(10, 80));
      expect(cone.shape!.radius, 60);
      c.moveFreePoint('o', const Vec2(0, 0));
      expect(cone.shape!.centre, Vec3.zero);
      expect(cone.shape!.rise, const Vec3(10, 20, 50));
    });

    test('is undefined on a base of no radius, and comes back', () {
      final cone = added(
        Cone(id: 'cone', base: base(), apex: point('a', 10, 20, 50)),
      );
      c.moveFreePoint('r', const Vec2(10, 20));
      expect(cone.isDefined, isFalse);
      expect(cone.volume, isNull);
      expect(cone.spaceCentre, isNull);
      expect(cone.faceFrame(0), isNull);
      c.moveFreePoint('r', const Vec2(10, 21));
      expect(cone.isDefined, isTrue);
      expect(cone.shape!.radius, 1);
    });

    test('is undefined on an arc, a sector, and a conic that is no '
        'circle', () {
      final o = point('o', 0, 0);
      final p = point('p', 30, 0);
      final q = point('q', 0, 30);
      final via = point('v', 21, 21);
      final apex = point('a', 0, 0, 40);
      final arc = added(Arc(id: 'arc', start: p, via: via, end: q));
      final sector = added(Sector(id: 'sec', center: o, start: p, end: q));
      final ellipse = added(
        BifocalConic(
          id: 'ell',
          focus1: point('f1', -40, 0),
          focus2: point('f2', 40, 0),
          point: point('on', 0, 30),
          difference: false,
        ),
      );
      for (final curve in <GeoCircle>[arc, sector, ellipse]) {
        expect(baseDiscOf(curve), isNull, reason: curve.id);
        final cone = Cone(id: 'c-${curve.id}', base: curve, apex: apex);
        expect(cone.isDefined, isFalse, reason: curve.id);
        final cylinder = Cylinder(id: 'y-${curve.id}', base: curve, top: apex);
        expect(cylinder.isDefined, isFalse, reason: curve.id);
      }
    });

    test('is undefined while its base has no sheet: a circle about a '
        'lifted centre', () {
      final cone = added(
        Cone(id: 'cone', base: base(), apex: point('a', 10, 20, 50)),
      );
      c.setFreePointHeight('o', 5);
      expect(cone.isDefined, isFalse);
      c.setFreePointHeight('o', 0);
      expect(cone.isDefined, isTrue);
    });

    test('its one face is its base: the circle\'s own sheet', () {
      final cone = added(
        Cone(id: 'cone', base: base(), apex: point('a', 10, 20, 50)),
      );
      expect(cone.faceCount, 1);
      expect(cone.faceSheet(0), Sheet.base);
      expect(cone.faceAnchor(0), const Vec3(10, 20, 0));
      final frame = cone.faceFrame(0)!;
      expect(frame.origin, const Vec3(10, 20, 0));
      expect(frame.normal, Vec3.unitZ);
      expect(cone.faceFrame(1), isNull);
      expect(cone.faceSheet(1), isNull);
    });

    test('on a circle in a tilted plane: the base is that plane\'s', () {
      final plane = added(
        ThreePointPlane(
          id: 'pl',
          point1: point('p1', 0, 0, 10),
          point2: point('p2', 100, 0, 10),
          point3: point('p3', 0, 100, 60),
        ),
      );
      final circle = added(
        CircleCenterPoint(
          id: 'base',
          center: point('o', 20, 20, 0, plane),
          onCircle: point('r', 50, 20, 0, plane),
        ),
      );
      final top = added(
        RaisedPoint(id: 'top', foot: circle.center, height: 40, plane: plane),
      );
      final cone = added(Cone(id: 'cone', base: circle, apex: top));
      expect(cone.isDefined, isTrue);
      expect(cone.faceSheet(0), Sheet.of(plane));
      // Right, over the centre, along the plane's own normal.
      expect(cone.shape!.height, closeTo(40, 1e-9));
      expect(cone.shape!.rise.cross(cone.shape!.normal).norm, lessThan(1e-9));
      expect(cone.volume, closeTo(math.pi * 900 * 40 / 3, 1e-6));
      // And it stays right as the plane tilts.
      c.setFreePointHeight('p3', -30);
      expect(cone.shape!.rise.cross(cone.shape!.normal).norm, lessThan(1e-9));
      expect(cone.volume, closeTo(math.pi * 900 * 40 / 3, 1e-6));
    });
  });

  group('a cylinder', () {
    Cylinder standing({double x = 10, double y = 20, double height = 50}) =>
        added(Cylinder(id: 'cyl', base: base(), top: point('t', x, y, height)));

    test('right and oblique: the base times the height', () {
      final cylinder = standing();
      expect(cylinder.volume, closeTo(math.pi * 900 * 50, 1e-9));
      expect(cylinder.spaceCentre, const Vec3(10, 20, 25));
      c.moveFreePoint('t', const Vec2(-90, 300));
      expect(cylinder.volume, closeTo(math.pi * 900 * 50, 1e-9));
      expect(cylinder.shape!.far, const Vec3(-90, 300, 50));
    });

    test('flat at height 0, with volume 0', () {
      final cylinder = standing(height: 0);
      expect(cylinder.isDefined, isTrue);
      expect(cylinder.volume, 0);
    });

    test('two faces: the base circle\'s sheet, and the far end about '
        'its centre along the same axes', () {
      final cylinder = standing(x: 60, y: 20);
      expect(cylinder.faceCount, 2);
      expect(cylinder.faceSheet(0), Sheet.base);
      expect(cylinder.faceSheet(Cylinder.farEnd), isNull);
      final far = cylinder.faceFrame(Cylinder.farEnd)!;
      expect(far.origin, const Vec3(60, 20, 50));
      expect(far.u, Vec3.unitX);
      expect(far.v, Vec3.unitY);
      expect(cylinder.faceAnchor(Cylinder.farEnd), const Vec3(60, 20, 50));
      expect(cylinder.faceFrame(2), isNull);
    });

    test('the far circle: on the far end\'s sheet, about its origin, of '
        'the base\'s radius', () {
      final cylinder = standing();
      final end = added(
        FacePlane(id: 'end', solid: cylinder, face: Cylinder.farEnd),
      );
      final far = added(SolidEndCircle(id: 'far', plane: end));
      expect(far.sheet, Sheet.of(end));
      expect(far.circle!.center, Vec2.zero);
      expect(far.circle!.radius, 30);
      expect(far.conic, isNotNull);
      expect(far.cylinder, same(cylinder));
      // It follows the base's radius, and the cylinder out of being.
      c.moveFreePoint('r', const Vec2(10, 80));
      expect(far.circle!.radius, 60);
      c.moveFreePoint('r', const Vec2(10, 20));
      expect(far.isDefined, isFalse);
      c.moveFreePoint('r', const Vec2(40, 20));
      expect(far.circle!.radius, 30);
    });

    test('a point glued to the far circle is on the cylinder, over the '
        'point of the base at the same angle', () {
      final cylinder = standing(x: 60, y: 20);
      final end = added(
        FacePlane(id: 'end', solid: cylinder, face: Cylinder.farEnd),
      );
      final far = added(SolidEndCircle(id: 'far', plane: end));
      final glued = added(
        PointOnObject(id: 'g', curve: far, parameter: math.pi / 2),
      );
      final under = added(
        PointOnObject(
          id: 'u',
          curve: c.byId('base')! as GeoCircle,
          parameter: math.pi / 2,
        ),
      );
      final at = glued.spacePosition!;
      expect(at.z, closeTo(50, 1e-9));
      final below = under.spacePosition!;
      expect((at - below - cylinder.shape!.rise).norm, lessThan(1e-9));
      // And it rides the far end as the cylinder leans.
      c.moveFreePoint('t', const Vec2(-40, 90));
      expect(
        (glued.spacePosition! - under.spacePosition! - cylinder.shape!.rise)
            .norm,
        lessThan(1e-9),
      );
    });

    test('the far circle is of a cylinder\'s far end and of nothing '
        'else', () {
      final cylinder = standing();
      final near = FacePlane(id: 'near', solid: cylinder, face: 0);
      expect(() => SolidEndCircle(id: 'x', plane: near), throwsArgumentError);
      final cone = Cone(
        id: 'cone',
        base: c.byId('base')! as GeoCircle,
        apex: point('a', 0, 0, 9),
      );
      expect(
        () => SolidEndCircle(
          id: 'y',
          plane: FacePlane(id: 'cb', solid: cone, face: 0),
        ),
        throwsArgumentError,
      );
    });

    test('its far centre lies in its far end by construction, and no '
        'other point does', () {
      final cylinder = standing();
      final end = added(
        FacePlane(id: 'end', solid: cylinder, face: Cylinder.farEnd),
      );
      expect(liesIn(c.byId('t')! as GeoPoint, end), isTrue);
      expect(liesIn(c.byId('o')! as GeoPoint, end), isFalse);
      // A point that merely happens to be at that height is not in it.
      expect(liesIn(point('same', 0, 0, 50), end), isFalse);
      // Nor is the far centre in the near end's plane.
      final near = added(FacePlane(id: 'near', solid: cylinder, face: 0));
      expect(liesIn(c.byId('t')! as GeoPoint, near), isFalse);
    });
  });
}
