// Intent 022: which points are painted faint, as seen through their
// sphere.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';
import 'package:regula/presentation/canvas/hiders.dart';

void main() {
  final centre = FreePoint(id: 'o', position: Vec2.zero, height: 10);
  final through = FreePoint(id: 'r', position: const Vec2(5, 0), height: 10);
  Sphere ball({bool visible = true}) => Sphere(
    id: 's',
    centre: centre,
    through: through,
    attributes: ObjectAttributes(visible: visible),
  );
  PointOnSphere at(Sphere sphere, Vec3 towards) => PointOnSphere.near(
    id: 'p',
    sphere: sphere,
    position: const Vec3(0, 0, 10) + towards,
  );

  test('a point is on the far side when its direction from the centre '
      'points away from the viewer', () {
    final sphere = ball();
    expect(
      isOnFarSideOfItsSurface(at(sphere, const Vec3(0, 0, 1)), Vec3.unitZ),
      isFalse,
    );
    expect(
      isOnFarSideOfItsSurface(at(sphere, const Vec3(0, 0, -1)), Vec3.unitZ),
      isTrue,
    );
    expect(
      isOnFarSideOfItsSurface(at(sphere, const Vec3(3, 0, -0.001)), Vec3.unitZ),
      isTrue,
    );
    // The same point, seen from the other side.
    expect(
      isOnFarSideOfItsSurface(at(sphere, const Vec3(0, 0, -1)), -Vec3.unitZ),
      isFalse,
    );
  });

  test('on the outline it is not: the near side has the edge', () {
    expect(
      isOnFarSideOfItsSurface(at(ball(), const Vec3(1, 0, 0)), Vec3.unitZ),
      isFalse,
    );
  });

  test('a sphere that is not shown has no front to be behind', () {
    expect(
      isOnFarSideOfItsSurface(
        at(ball(visible: false), const Vec3(0, 0, -1)),
        Vec3.unitZ,
      ),
      isFalse,
    );
  });

  test('no other point is asked, and a point with no place is not', () {
    expect(isOnFarSideOfItsSurface(centre, Vec3.unitZ), isFalse);
    final nowhere = Sphere(id: 'n', centre: centre, through: centre);
    final lost = PointOnSphere.near(
      id: 'p',
      sphere: ball(),
      position: const Vec3(0, 0, -1),
    );
    expect(nowhere.isDefined, isFalse);
    expect(isOnFarSideOfItsSurface(lost, Vec3.unitZ), isTrue);
  });

  group('on the side of a cone or a cylinder (intent 030)', () {
    final o = FreePoint(id: 'ko', position: Vec2.zero);
    final r = FreePoint(id: 'kr', position: const Vec2(30, 0));
    final base = CircleCenterPoint(id: 'kc', center: o, onCircle: r);
    final top = FreePoint(id: 'ka', position: Vec2.zero, height: 80);
    Cone cone({bool visible = true}) => Cone(
      id: 'cone',
      base: base,
      apex: top,
      attributes: ObjectAttributes(visible: visible),
    );
    final cylinder = Cylinder(id: 'cyl', base: base, top: top);
    PointOnSide on(GeoRoundSolid solid, double angle, double along) =>
        PointOnSide(
          id: 'p',
          solid: solid,
          parameter: SideParameter(angle, along),
        );
    const fromTheRight = Vec3(1, 0, 0);

    test('a point is on the far part when the side there faces away', () {
      for (final solid in [cone(), cylinder]) {
        expect(
          isOnFarSideOfItsSurface(on(solid, 0.3, 0.5), fromTheRight),
          isFalse,
        );
        expect(
          isOnFarSideOfItsSurface(on(solid, 2.8, 0.5), fromTheRight),
          isTrue,
        );
        expect(
          isOnFarSideOfItsSurface(on(solid, 2.8, 0.5), -fromTheRight),
          isFalse,
        );
      }
    });

    test('a cone seen from above shows all its side, and from below none', () {
      for (final angle in [0.3, 2.8, -1.5]) {
        expect(
          isOnFarSideOfItsSurface(on(cone(), angle, 0.5), Vec3.unitZ),
          isFalse,
        );
        expect(
          isOnFarSideOfItsSurface(on(cone(), angle, 0.5), -Vec3.unitZ),
          isTrue,
        );
      }
    });

    test('at the apex it is asked of the line the point is on', () {
      expect(
        isOnFarSideOfItsSurface(on(cone(), 0.3, 1), fromTheRight),
        isFalse,
      );
      expect(isOnFarSideOfItsSurface(on(cone(), 2.8, 1), fromTheRight), isTrue);
    });

    test('a solid that is not shown has no front to be behind', () {
      expect(
        isOnFarSideOfItsSurface(
          on(cone(visible: false), 2.8, 0.5),
          fromTheRight,
        ),
        isFalse,
      );
    });
  });
}
