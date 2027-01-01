// Intent 022: a point glued to a sphere, its one stored value, the
// command that moves it and the probe that displaces it.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/set_point_on_sphere_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/mutable_roots.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/space/sphere_parameter.dart';

void main() {
  late Construction c;
  late FreePoint centre;
  late FreePoint through;
  late Sphere ball;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A sphere of radius 50 about (0, 0, 40).
  setUp(() {
    c = Construction();
    centre = added(FreePoint(id: 'o', position: Vec2.zero, height: 40));
    through = added(
      FreePoint(id: 'r', position: const Vec2(30, 0), height: 80),
    );
    ball = added(Sphere(id: 's', centre: centre, through: through));
  });

  PointOnSphere glued(Vec3 towards, [String id = 'p']) => added(
    PointOnSphere.near(
      id: id,
      sphere: ball,
      position: const Vec3(0, 0, 40) + towards,
    ),
  );

  group('PointOnSphere', () {
    test('is the centre and the radius along its direction, a point of '
        'space with no sheet', () {
      final p = glued(const Vec3(0, 3, 4));
      expect(
        p.spacePosition!.distanceTo(const Vec3(0, 30, 80)),
        lessThan(1e-12),
      );
      expect(p.position, isNull);
      expect(p.projPoint, isNull);
      expect(p.sheet, Sheet.none);
      expect(p.parents, [ball]);
      expect(p.isDefined, isTrue);
      expect(p.parameter.pole, 1);
    });

    test('near takes the point of the sphere nearest a place off it', () {
      final inside = glued(const Vec3(1, 0, 0), 'in');
      final outside = glued(const Vec3(900, 0, 0), 'out');
      expect(inside.spacePosition, outside.spacePosition);
      expect(
        inside.spacePosition!.distanceTo(const Vec3(50, 0, 40)),
        lessThan(1e-12),
      );
    });

    test('the centre is near no point more than another', () {
      expect(
        () => PointOnSphere.near(
          id: 'p',
          sphere: ball,
          position: const Vec3(0, 0, 40),
        ),
        throwsArgumentError,
      );
      expect(PointOnSphere.parameterNear(ball, const Vec3(0, 0, 40)), isNull);
    });

    test('it follows a sphere that moves, and keeps its direction', () {
      final p = glued(const Vec3(1, 2, -2));
      final direction = p.parameter.direction;
      c.moveFreePoint('o', const Vec2(700, -300));
      c.setFreePointHeight('o', -55);
      final ball3 = ball.sphere3!;
      expect(
        p.spacePosition!.distanceTo(ball3.centre + direction * ball3.radius),
        lessThan(1e-10),
      );
      expect(p.parameter.direction, direction);
    });

    test('it follows a sphere that grows, and keeps its direction', () {
      final p = glued(const Vec3(-3, 1, 0.5));
      final before = (p.spacePosition! - const Vec3(0, 0, 40)) / 50;
      c.moveFreePoint('r', const Vec2(300, 400));
      c.setFreePointHeight('r', 40);
      expect(ball.sphere3!.radius, 500);
      final after = (p.spacePosition! - const Vec3(0, 0, 40)) / 500;
      expect(after.distanceTo(before), lessThan(1e-14));
    });

    test('a sphere that is gone takes the point, and gives it back where '
        'it was', () {
      final p = glued(const Vec3(0, -1, 0));
      final was = p.spacePosition!;
      c.moveFreePoint('r', Vec2.zero);
      c.setFreePointHeight('r', 40);
      expect(ball.isDefined, isFalse);
      expect(p.isDefined, isFalse);
      expect(p.spacePosition, isNull);
      c.moveFreePoint('r', const Vec2(30, 0));
      c.setFreePointHeight('r', 80);
      expect(p.spacePosition, was);
    });

    test('a sphere of a typed radius hosts one too', () {
      final typed = added(
        FixedRadiusSphere(id: 't', centre: centre, radius: 7),
      );
      final p = added(
        PointOnSphere(
          id: 'p',
          sphere: typed,
          parameter: SphereParameter(Complex.zero, 1),
        ),
      );
      expect(p.spacePosition, const Vec3(0, 0, 47));
    });

    test('what is built on it follows it', () {
      final p = glued(const Vec3(1, 0, 0));
      final spoke = added(Segment(id: 'e', point1: centre, point2: p));
      expect(spoke.spaceParameterFrame, isNotNull);
      c.setPointOnSphere('p', SphereParameter(Complex.zero, 0));
      expect(p.spacePosition, const Vec3(0, 0, -10));
      expect(
        spoke.spaceParameterFrame!.direction.normalizedOrNull!.distanceTo(
          const Vec3(0, 0, -1),
        ),
        lessThan(1e-15),
      );
    });
  });

  group('setPointOnSphere and its command', () {
    test('only a point of a sphere has one', () {
      expect(
        () => c.setPointOnSphere('o', SphereParameter(Complex.zero, 0)),
        throwsArgumentError,
      );
      expect(
        () => c.setPointOnSphere('none', SphereParameter(Complex.zero, 0)),
        throwsArgumentError,
      );
    });

    test('applied, undone and redone to the bit', () {
      final p = glued(const Vec3(1, 2, -2));
      final from = p.parameter;
      final was = p.spacePosition;
      final to = SphereParameter(const Complex(0.1, -0.7000000000000001), 1);
      final command = SetPointOnSphereCommand(pointId: 'p', from: from, to: to);
      command.apply(c);
      expect(p.parameter, to);
      final moved = p.spacePosition;
      expect(moved, isNot(was));
      command.undo(c);
      expect(identical(p.parameter, from), isTrue);
      expect(p.spacePosition, was);
      command.apply(c);
      expect(p.parameter, to);
      expect(p.spacePosition, moved);
    });
  });

  group('onSphere', () {
    test('it is on its own sphere by construction, and on no other '
        'through the same place', () {
      final p = glued(const Vec3(0, 0, 1));
      // The same ball under another name.
      final twin = added(
        FixedRadiusSphere(id: 't', centre: centre, radius: 50),
      );
      expect(onSphere(p, ball), isTrue);
      expect(onSphere(p, twin), isFalse);
    });

    test('a tangent plane touches there', () {
      final p = glued(const Vec3(2, -1, 2));
      final plane = added(SphereTangentPlane(id: 'tp', sphere: ball, point: p));
      final frame = plane.frame!;
      expect(frame.heightOf(p.spacePosition!).abs(), lessThan(1e-12));
      expect(frame.heightOf(const Vec3(0, 0, 40)).abs(), closeTo(50, 1e-12));
      c.setPointOnSphere('p', SphereParameter(const Complex(0.3, 0.2), 0));
      expect(plane.frame!.heightOf(p.spacePosition!).abs(), lessThan(1e-12));
      expect(
        plane.frame!.heightOf(const Vec3(0, 0, 40)).abs(),
        closeTo(50, 1e-12),
      );
    });
  });

  group('MutableRoots', () {
    test('a point of a sphere is a root, and so is what its sphere rests '
        'on', () {
      final p = glued(const Vec3(1, 1, 1));
      final spoke = added(Segment(id: 'e', point1: centre, point2: p));
      final roots = MutableRoots.reachedFrom([spoke]);
      expect(roots.spherePoints, {p});
      expect(roots.freePoints, {centre, through});
    });

    test('a probe moves it over its sphere by a few hundredths of the '
        'radius, from where it was each time, and puts it back to the '
        'bit', () {
      final p = glued(const Vec3(1, 1, 1));
      final stored = p.parameter;
      final was = p.spacePosition!;
      final roots = MutableRoots.reachedFrom([p]);
      final random = math.Random(7);
      for (var i = 0; i < 200; i++) {
        roots.perturb(random);
        recomputeCarriers(c.objects, c.kernel.absolute);
        final at = p.spacePosition!;
        final ball3 = ball.sphere3!;
        expect(
          (at.distanceTo(ball3.centre) - ball3.radius).abs(),
          lessThan(1e-10),
        );
        // The free points moved too; what is asked is the direction.
        final turned = p.parameter.direction.distanceTo(stored.direction);
        expect(
          turned,
          inInclusiveRange(0.5 * probeScale * 0.99, 2 * probeScale),
        );
      }
      roots.restore();
      recomputeCarriers(c.objects, c.kernel.absolute);
      expect(identical(p.parameter, stored), isTrue);
      expect(p.spacePosition, was);
    });

    test('at a pole it moves as far as anywhere', () {
      final p = added(
        PointOnSphere(
          id: 'p',
          sphere: ball,
          parameter: SphereParameter(Complex.zero, 1),
        ),
      );
      final roots = MutableRoots.reachedFrom([p]);
      roots.perturb(math.Random(1));
      final turned = p.parameter.direction.distanceTo(const Vec3(0, 0, 1));
      expect(turned, inInclusiveRange(probeScale * 0.99, 2 * probeScale));
      roots.restore();
    });
  });
}
