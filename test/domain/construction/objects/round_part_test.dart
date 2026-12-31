// Intent 021, stage C: the part of a sphere, a cone or a cylinder on
// one side of a plane.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/plane_frame.dart';

import '../../../kitchen_sink.dart';

void main() {
  RoundPart part(Construction c, String id) => c.byId(id)! as RoundPart;

  void level(Construction c, String plane, double height) {
    for (var i = 0; i < 3; i++) {
      c.setFreePointHeight('$plane$i', height);
    }
  }

  test('a side is 1 or -1, and a part is not cut again', () {
    final c = buildSphereCap();
    final sphere = c.byId('sphere')! as Sphere;
    final plane = c.byId('level')! as GeoPlane;
    expect(
      () => RoundPart(id: 'x', solid: sphere, plane: plane, side: 0),
      throwsArgumentError,
    );
    expect(
      () => RoundPart(id: 'x', solid: part(c, 'cap'), plane: plane, side: 1),
      throwsArgumentError,
    );
  });

  group('a cone cut level at half its height', () {
    late Construction c;
    late Cone cone;
    late RoundPart frustum;
    late RoundPart tip;

    setUp(() {
      c = buildConeFrustum();
      cone = c.byId('cone')! as Cone;
      frustum = part(c, 'frustum');
      tip = part(c, 'tip');
    });

    test('is a frustum of seven eighths and a tip of one', () {
      const whole = math.pi * 60 * 60 * 160 / 3;
      expect(frustum.volume, closeTo(whole * 7 / 8, 1e-6));
      expect(tip.volume, closeTo(whole / 8, 1e-6));
      expect(frustum.volume! + tip.volume!, closeTo(cone.volume!, 1e-6));
      final side = math.pi * 60 * math.sqrt(60 * 60 + 160 * 160);
      expect(cone.lateralArea, closeTo(side, 1e-6));
      expect(frustum.lateralArea, closeTo(side * 3 / 4, 1e-6));
      expect(tip.lateralArea, closeTo(side / 4, 1e-6));
      // The frustum's surface: its side, its base and the cut.
      expect(
        frustum.surfaceArea,
        closeTo(side * 3 / 4 + math.pi * (3600 + 900), 1e-6),
      );
      expect(tip.surfaceArea, closeTo(side / 4 + math.pi * 900, 1e-6));
      expect(frustum.cutArea, closeTo(math.pi * 900, 1e-6));
      expect(tip.cutArea, closeTo(frustum.cutArea!, 1e-9));
    });

    test('its parents are its plane and its solid; its shape is the '
        'cone\'s, cut', () {
      expect(frustum.parents, [c.byId('level'), cone]);
      expect(frustum.side, -tip.side);
      final shape = frustum.shape!;
      expect(shape.whole, cone.shape);
      expect(shape.normal.norm, closeTo(1, 1e-12));
      expect(shape.heightOf(const Vec3(0, 0, 0)), closeTo(80, 1e-9));
      expect(tip.shape!.heightOf(const Vec3(0, 0, 160)), closeTo(80, 1e-9));
      expect(frustum.isDefined, isTrue);
    });

    test('its faces are the cone\'s base and, after it, the cut in the '
        'plane\'s own sheet', () {
      expect(cone.faceCount, 1);
      expect(frustum.faceCount, 2);
      expect(frustum.cutFace, 1);
      final plane = c.byId('level')! as GeoPlane;
      // The base keeps its number, its frame and its sheet.
      expect(frustum.faceFrame(0), cone.faceFrame(0));
      expect(frustum.faceAnchor(0), cone.faceAnchor(0));
      expect(frustum.faceSheet(0), cone.faceSheet(0));
      expect(frustum.faceSheet(0), Sheet.base);
      // The tip has none of it.
      expect(tip.faceFrame(0), isNull);
      expect(tip.faceAnchor(0), isNull);
      for (final p in [frustum, tip]) {
        expect(p.faceFrame(1), plane.frame);
        expect(p.faceSheet(1), Sheet.of(plane));
        expect(
          p.faceAnchor(1)!.distanceTo(const Vec3(0, 0, 80)),
          lessThan(1e-9),
        );
      }
    });

    test('its centre is inside it', () {
      expect(
        frustum.spaceCentre!.distanceTo(const Vec3(0, 0, 40)),
        lessThan(1e-9),
      );
      expect(
        tip.spaceCentre!.distanceTo(const Vec3(0, 0, 120)),
        lessThan(1e-9),
      );
      expect(frustum.shape!.contains(frustum.spaceCentre!), isTrue);
      expect(tip.shape!.contains(tip.spaceCentre!), isTrue);
    });

    test('with the plane over the apex the frustum is the cone and the tip '
        'is nothing; under the base, the other way round', () {
      level(c, 'level', 200);
      expect(tip.isDefined, isFalse);
      expect(tip.volume, isNull);
      expect(tip.surfaceArea, isNull);
      expect(tip.lateralArea, isNull);
      expect(tip.spaceCentre, isNull);
      expect(tip.faceFrame(1), isNull);
      expect(frustum.volume, closeTo(cone.volume!, 1e-6));
      expect(frustum.surfaceArea, closeTo(cone.surfaceArea!, 1e-6));
      expect(frustum.cutArea, 0);
      expect(frustum.spaceCentre, cone.spaceCentre);
      expect(frustum.faceAnchor(1), isNull);
      expect(frustum.faceFrame(1), isNull);
      level(c, 'level', -10);
      expect(frustum.isDefined, isFalse);
      expect(tip.volume, closeTo(cone.volume!, 1e-6));
      expect(tip.faceFrame(0), cone.faceFrame(0));
      // And back.
      level(c, 'level', 80);
      expect(frustum.volume! / tip.volume!, closeTo(7, 1e-9));
    });

    test('the two fill the cone wherever the plane and the cone go', () {
      final random = math.Random(3);
      for (var k = 0; k < 60; k++) {
        for (var i = 0; i < 3; i++) {
          c.setFreePointHeight('level$i', random.nextDouble() * 220 - 30);
        }
        c.moveFreePoint(
          'kr',
          Vec2(30 + random.nextDouble() * 80, random.nextDouble() * 40),
        );
        final sum = (frustum.volume ?? 0) + (tip.volume ?? 0);
        expect(sum, closeTo(cone.volume!, 1e-6 * cone.volume!), reason: '$k');
        final sides = (frustum.lateralArea ?? 0) + (tip.lateralArea ?? 0);
        expect(
          sides,
          closeTo(cone.lateralArea!, 1e-6 * cone.lateralArea!),
          reason: '$k',
        );
      }
    });
  });

  group('a sphere cut level at 60 over its centre', () {
    late Construction c;
    late Sphere sphere;
    late RoundPart cap;
    late RoundPart rest;

    setUp(() {
      c = buildSphereCap();
      sphere = c.byId('sphere')! as Sphere;
      cap = part(c, 'cap');
      rest = part(c, 'rest');
    });

    test('is a cap 40 high and the rest', () {
      expect(cap.volume, closeTo(math.pi * 1600 * 260 / 3, 1e-6));
      expect(cap.volume! + rest.volume!, closeTo(sphere.volume!, 1e-6));
      expect(cap.lateralArea, closeTo(2 * math.pi * 100 * 40, 1e-6));
      expect(
        cap.lateralArea! + rest.lateralArea!,
        closeTo(sphere.surfaceArea!, 1e-6),
      );
      // The cut is a disc of radius 80.
      expect(cap.cutArea, closeTo(math.pi * 6400, 1e-6));
      expect(cap.surfaceArea, closeTo(math.pi * (8000 + 6400), 1e-6));
    });

    test('its one face is the cut', () {
      expect(sphere.faceCount, 0);
      expect(cap.faceCount, 1);
      expect(cap.cutFace, 0);
      expect(cap.faceSheet(0), Sheet.of(c.byId('level')! as GeoPlane));
      expect(
        cap.faceAnchor(0)!.distanceTo(const Vec3(0, 0, 60)),
        lessThan(1e-9),
      );
      expect(cap.spaceCentre!.distanceTo(const Vec3(0, 0, 80)), lessThan(1e-9));
      expect(
        rest.spaceCentre!.distanceTo(const Vec3(0, 0, -20)),
        lessThan(1e-9),
      );
    });

    test('touching the sphere from outside: whole and nothing', () {
      level(c, 'level', 100);
      expect(cap.isDefined, isFalse);
      expect(rest.volume, closeTo(sphere.volume!, 1e-6));
      level(c, 'level', -100);
      expect(rest.isDefined, isFalse);
      expect(cap.volume, closeTo(sphere.volume!, 1e-6));
    });

    test('by the base plane: a plane that is no object. Half of it', () {
      final half = RoundPart(id: 'half', solid: sphere, plane: null, side: 1);
      c.add(half);
      expect(half.parents, [sphere]);
      expect(half.volume, closeTo(sphere.volume! / 2, 1e-6));
      expect(half.faceSheet(0), Sheet.base);
      expect(half.faceFrame(0), PlaneFrame.base);
      expect(half.shape!.normal, Vec3.unitZ);
      final under = RoundPart(
        id: 'under',
        solid: sphere,
        plane: null,
        side: -1,
      );
      expect(under.shape!.normal, Vec3.unitZ * -1.0);
      // The sphere lifted off the ground: all of it over, none under.
      c.setFreePointHeight('so', 150);
      c.setFreePointHeight('sr', 150);
      under.recompute();
      expect(half.volume, closeTo(sphere.volume!, 1e-6));
      expect(under.isDefined, isFalse);
    });
  });

  group('a leaning cylinder cut aslant through its far end', () {
    late Construction c;
    late Cylinder cylinder;
    late RoundPart wedge;
    late RoundPart stump;

    setUp(() {
      c = buildRoundParts();
      cylinder = c.byId('cyl')! as Cylinder;
      wedge = part(c, 'wedge');
      stump = part(c, 'stump');
    });

    test('is two parts that fill it, and share out its side and its ends', () {
      expect(wedge.volume! + stump.volume!, closeTo(cylinder.volume!, 1e-6));
      expect(
        wedge.lateralArea! + stump.lateralArea!,
        closeTo(cylinder.lateralArea!, 1e-6),
      );
      expect(wedge.cutArea, closeTo(stump.cutArea!, 1e-9));
      expect(
        wedge.surfaceArea! + stump.surfaceArea! - 2 * wedge.cutArea!,
        closeTo(cylinder.surfaceArea!, 1e-6),
      );
    });

    test('its faces: the stump has the base and some of the far end, the '
        'wedge only some of the far end; the cut is the third', () {
      expect(cylinder.faceCount, 2);
      expect(wedge.cutFace, 2);
      expect(stump.faceFrame(0), cylinder.faceFrame(0));
      expect(stump.faceFrame(Cylinder.farEnd), cylinder.faceFrame(1));
      expect(wedge.faceFrame(0), isNull);
      expect(wedge.faceFrame(Cylinder.farEnd), cylinder.faceFrame(1));
      expect(wedge.faceSheet(2), Sheet.of(c.byId('slant')! as GeoPlane));
      expect(wedge.shape!.keptRim(), isNull);
      expect(wedge.shape!.keptRim(far: true)!.sweep, lessThan(2 * math.pi));
      expect(stump.shape!.keptRim()!.sweep, 2 * math.pi);
      for (final p in [wedge, stump]) {
        expect(p.shape!.contains(p.spaceCentre!), isTrue, reason: p.id);
      }
    });

    test('a cylinder gone flat has no parts', () {
      c.setFreePointHeight('yt', 0);
      expect(wedge.isDefined, isFalse);
      expect(stump.isDefined, isFalse);
      c.setFreePointHeight('yt', 150);
      expect(wedge.volume! + stump.volume!, closeTo(cylinder.volume!, 1e-6));
    });

    test('through a drag of the far point and of the plane the two fill '
        'the cylinder', () {
      final random = math.Random(5);
      for (var k = 0; k < 60; k++) {
        c.moveFreePoint(
          'yt',
          Vec2(200 + random.nextDouble() * 120, random.nextDouble() * 80 - 40),
        );
        c.setFreePointHeight('yt', 40 + random.nextDouble() * 200);
        for (final id in const ['s0', 's1', 's2']) {
          c.setFreePointHeight(id, random.nextDouble() * 260 - 30);
        }
        final sum = (wedge.volume ?? 0) + (stump.volume ?? 0);
        expect(
          sum,
          closeTo(cylinder.volume!, 1e-6 * cylinder.volume!),
          reason: '$k',
        );
        final sides = (wedge.lateralArea ?? 0) + (stump.lateralArea ?? 0);
        expect(
          sides,
          closeTo(cylinder.lateralArea!, 1e-6 * cylinder.lateralArea!),
          reason: '$k',
        );
      }
    });
  });

  test('a part is a round solid whose shape is a cut one', () {
    final c = buildRoundParts();
    for (final p in c.objects.whereType<RoundPart>()) {
      expect(p, isA<GeoRoundSolid>());
      expect(p.shape, isA<CutRoundShape>());
      expect(p.sheet, Sheet.none);
    }
    expect(c.objects.whereType<RoundPart>(), hasLength(6));
  });
}
