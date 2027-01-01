// Intent 030: a point glued to the side of a cone or a cylinder, its
// stored pair, the command that moves it and the probe that displaces it.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/set_point_on_side_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/mutable_roots.dart';
import 'package:regula/domain/construction/objects/central_reflection_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/plane_reflected_point.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';

void main() {
  late Construction c;
  late FreePoint centre;
  late FreePoint onRim;
  late CircleCenterPoint base;
  late FreePoint far;
  late Cone cone;
  late Cylinder cylinder;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A circle of radius 30 about (10, 20) in the base plane, and over it
  /// a cone to, and a cylinder up to, the point (25, 15, 80): both
  /// oblique.
  setUp(() {
    c = Construction();
    centre = added(FreePoint(id: 'o', position: const Vec2(10, 20)));
    onRim = added(FreePoint(id: 'r', position: const Vec2(40, 20)));
    base = added(CircleCenterPoint(id: 'k', center: centre, onCircle: onRim));
    far = added(FreePoint(id: 't', position: const Vec2(25, 15), height: 80));
    cone = added(Cone(id: 'cone', base: base, apex: far));
    cylinder = added(Cylinder(id: 'cyl', base: base, top: far));
  });

  PointOnSide glued(GeoRoundSolid solid, double angle, double along) => added(
    PointOnSide(
      id: 'p${c.objects.length}',
      solid: solid,
      parameter: SideParameter(angle, along),
    ),
  );

  Vec3 at(GeoPoint point) => point.spacePosition!;

  /// The moves a solid can be put through: its base moved and grown, its
  /// far point moved, raised and lowered.
  void dragTheSolid(void Function() check) {
    check();
    for (final move in <void Function()>[
      () => c.moveFreePoint('o', const Vec2(-300, 45)),
      () => c.moveFreePoint('r', const Vec2(-100, 145)),
      () => c.moveFreePoint('t', const Vec2(500, -20)),
      () => c.setFreePointHeight('t', 3),
      () => c.setFreePointHeight('t', -250),
      () => c.moveFreePoint('t', const Vec2(-300, 45)),
    ]) {
      move();
      check();
    }
  }

  group('PointOnSide', () {
    test('is on the side at its angle and its share of the way up, and '
        'stays there while the solid is moved, grown, leant and turned '
        'over', () {
      final p = glued(cone, 0.7, 0.25);
      final q = glued(cylinder, -2.1, 0.6);
      dragTheSolid(() {
        final k = cone.shape!;
        final y = cylinder.shape!;
        final scale = 1e-12 * (k.radius + k.rise.norm + k.centre.norm);
        expect(at(p).distanceTo(k.sidePoint(0.7, 0.25)), 0);
        expect(at(q).distanceTo(y.sidePoint(-2.1, 0.6)), 0);
        // A quarter of the way from the rim to the apex.
        expect(
          at(p).distanceTo(k.rim(0.7) + (k.apex - k.rim(0.7)) * 0.25),
          lessThan(scale),
        );
        expect(at(q).distanceTo(y.rim(-2.1) + y.rise * 0.6), lessThan(scale));
        expect(p.parameter, SideParameter(0.7, 0.25));
      });
    });

    test('a point glued to the base circle at the same angle is the foot '
        'of its line of the side', () {
      final foot = added(
        PointOnObject(id: 'foot', curve: base, parameter: 0.7),
      );
      final p = glued(cone, 0.7, 0.4);
      final q = glued(cylinder, 0.7, 0.4);
      dragTheSolid(() {
        final k = cone.shape!;
        final scale = 1e-12 * (k.radius + k.rise.norm + k.centre.norm);
        final f = at(foot);
        expect(at(p).distanceTo(f + (k.apex - f) * 0.4), lessThan(scale));
        expect(at(q).distanceTo(f + k.rise * 0.4), lessThan(scale));
      });
    });

    test(
      'at a cone\'s apex every angle is the apex, and the angle is kept',
      () {
        final a = glued(cone, 0.3, 1);
        final b = glued(cone, -2.9, 1);
        expect(at(a), cone.shape!.apex);
        expect(at(b), cone.shape!.apex);
        expect(a.parameter.angle, 0.3);
        expect(b.parameter.angle, -2.9);
      },
    );

    test('a share past an end is the end, and an angle past a turn is the '
        'angle; both are kept as written', () {
      final w = glued(cylinder, 7, 1.5);
      expect(
        at(w).distanceTo(cylinder.shape!.sidePoint(7 - 2 * math.pi, 1)),
        lessThan(1e-12),
      );
      expect(w.parameter, SideParameter(7, 1.5));
      final v = glued(cone, 0.2, -3);
      expect(at(v).distanceTo(cone.shape!.rim(0.2)), lessThan(1e-12));
    });

    test('goes with a solid that stops existing, and comes back where it '
        'was', () {
      final p = glued(cone, 0.7, 0.25);
      final was = at(p);
      c.moveFreePoint('r', const Vec2(10, 20));
      expect(cone.isDefined, isFalse);
      expect(p.spacePosition, isNull);
      expect(p.isDefined, isFalse);
      c.moveFreePoint('r', const Vec2(40, 20));
      expect(at(p), was);
    });

    test('on a flat solid it is still a point', () {
      final p = glued(cone, 0, 0.5);
      c.setFreePointHeight('t', 0);
      expect(cone.shape!.height, 0);
      expect(at(p).z, 0);
      expect(at(p).distanceTo(const Vec3(32.5, 17.5, 0)), lessThan(1e-12));
    });

    test('has no sheet and one parent, and takes a cone or a cylinder '
        'only', () {
      final p = glued(cone, 0.7, 0.25);
      expect(p.sheet, Sheet.none);
      expect(p.position, isNull);
      expect(p.projPoint, isNull);
      expect(p.parents, [cone]);
      final ball = added(Sphere(id: 's', centre: centre, through: far));
      expect(
        () =>
            PointOnSide(id: 'x', solid: ball, parameter: SideParameter(0, 0.5)),
        throwsArgumentError,
      );
    });

    test('what rests on it follows it', () {
      final p = glued(cone, 0.7, 0.25);
      final spoke = added(Segment(id: 'e', point1: far, point2: p));
      c.setPointOnSide(p.id, SideParameter(-1, 0.5));
      expect(at(p), cone.shape!.sidePoint(-1, 0.5));
      final along = spoke.spaceParameterFrame!.direction;
      expect(along.cross(at(p) - at(far)).norm, lessThan(1e-9));
    });

    test('its image under a map of space is the image of where it is', () {
      final p = glued(cylinder, 0.7, 0.25);
      final a = added(FreePoint(id: 'a', position: const Vec2(0, 0)));
      final b = added(
        FreePoint(id: 'b', position: const Vec2(5, 9), height: 4),
      );
      final d = added(
        FreePoint(id: 'd', position: const Vec2(-7, 2), height: 1),
      );
      final moved = added(
        TranslatedPoint(id: 'm', point: p, vectorFrom: a, vectorTo: b),
      );
      final turned = added(
        CentralReflectionPoint(id: 'u', point: p, center: b),
      );
      final mirror = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: d),
      );
      final flipped = added(
        PlaneReflectedPoint(id: 'f', point: p, mirror: mirror),
      );
      for (final to in [SideParameter(0.7, 0.25), SideParameter(-2, 0.9)]) {
        c.setPointOnSide(p.id, to);
        expect(at(moved).distanceTo(at(p) + at(b) - at(a)), lessThan(1e-12));
        expect(at(turned).distanceTo(at(b) * 2 - at(p)), lessThan(1e-12));
        final frame = mirror.frame!;
        expect(
          frame.heightOf(at(flipped)),
          closeTo(-frame.heightOf(at(p)), 1e-12),
        );
        expect(
          frame.pull(at(flipped)).distanceTo(frame.pull(at(p))),
          lessThan(1e-12),
        );
      }
    });
  });

  group('SideParameter', () {
    test('is any finite pair, and is the same as another to the bit', () {
      expect(() => SideParameter(double.nan, 0), throwsArgumentError);
      expect(() => SideParameter(0, double.infinity), throwsArgumentError);
      expect(SideParameter(1, 0.5), SideParameter(1, 0.5));
      expect(SideParameter(0.0, 0.5), isNot(SideParameter(-0.0, 0.5)));
      expect(SideParameter(1, 0.5), isNot(SideParameter(1, 0.5000000001)));
    });

    test('a gesture writes the angle within a turn and the share between '
        'the ends', () {
      final wide = SideParameter.normalized(7, 1.5);
      expect(wide.angle, closeTo(7 - 2 * math.pi, 1e-15));
      expect(wide.along, 1);
      expect(SideParameter.normalized(-math.pi, -0.1).angle, math.pi);
      expect(SideParameter.normalized(-math.pi, -0.1).along, 0);
      expect(SideParameter.normalized(0.3, 0.4), SideParameter(0.3, 0.4));
    });
  });

  group('SetPointOnSideCommand', () {
    test('applied, undone and redone, to the bit', () {
      final p = glued(cone, 0.7, 0.25);
      final from = p.parameter;
      final was = at(p);
      final to = SideParameter(-1.2345678901234567, 0.987654321);
      final command = SetPointOnSideCommand(pointId: p.id, from: from, to: to);
      command.apply(c);
      expect(identical(p.parameter, to), isTrue);
      final reached = at(p);
      command.undo(c);
      expect(identical(p.parameter, from), isTrue);
      expect(at(p), was);
      command.apply(c);
      expect(at(p), reached);
    });

    test('setPointOnSide on another kind throws', () {
      expect(
        () => c.setPointOnSide('o', SideParameter(0, 0)),
        throwsArgumentError,
      );
      expect(
        () => c.setPointOnSide('nobody', SideParameter(0, 0)),
        throwsArgumentError,
      );
    });
  });

  group('MutableRoots', () {
    test('a point of a side is a root, and so is what its solid rests on', () {
      final p = glued(cone, 0.7, 0.25);
      final roots = MutableRoots.reachedFrom([p]);
      expect(roots.sidePoints, {p});
      expect(roots.freePoints, {centre, onRim, far});
    });

    test('a probe moves it round and along its side, from where it was '
        'each time, keeps it between the ends, and puts it back to the '
        'bit', () {
      for (final along in [0.0, 0.25, 1.0]) {
        final p = glued(cylinder, 0.7, along);
        final stored = p.parameter;
        final was = at(p);
        final roots = MutableRoots.reachedFrom([p]);
        final random = math.Random(7);
        for (var i = 0; i < 200; i++) {
          roots.perturb(random);
          recomputeCarriers(c.objects, c.kernel.absolute);
          final now = p.parameter;
          expect(now.along, inInclusiveRange(0, 1));
          expect(
            (now.along - along).abs(),
            inInclusiveRange(0.5 * probeScale * 0.99, probeScale),
          );
          expect(
            (now.angle - 0.7).abs(),
            inInclusiveRange(0.5 * probeScale * 0.99, probeScale),
          );
          final shape = cylinder.shape! as DiscSolidShape;
          expect(at(p), shape.sidePoint(now.angle, now.along));
        }
        roots.restore();
        recomputeCarriers(c.objects, c.kernel.absolute);
        expect(identical(p.parameter, stored), isTrue);
        expect(at(p), was);
      }
    });
  });
}
