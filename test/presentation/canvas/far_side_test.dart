// Intent 022: which points are painted faint, as seen through their
// sphere.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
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
      isOnFarSideOfItsSphere(at(sphere, const Vec3(0, 0, 1)), Vec3.unitZ),
      isFalse,
    );
    expect(
      isOnFarSideOfItsSphere(at(sphere, const Vec3(0, 0, -1)), Vec3.unitZ),
      isTrue,
    );
    expect(
      isOnFarSideOfItsSphere(at(sphere, const Vec3(3, 0, -0.001)), Vec3.unitZ),
      isTrue,
    );
    // The same point, seen from the other side.
    expect(
      isOnFarSideOfItsSphere(at(sphere, const Vec3(0, 0, -1)), -Vec3.unitZ),
      isFalse,
    );
  });

  test('on the outline it is not: the near side has the edge', () {
    expect(
      isOnFarSideOfItsSphere(at(ball(), const Vec3(1, 0, 0)), Vec3.unitZ),
      isFalse,
    );
  });

  test('a sphere that is not shown has no front to be behind', () {
    expect(
      isOnFarSideOfItsSphere(
        at(ball(visible: false), const Vec3(0, 0, -1)),
        Vec3.unitZ,
      ),
      isFalse,
    );
  });

  test('no other point is asked, and a point with no place is not', () {
    expect(isOnFarSideOfItsSphere(centre, Vec3.unitZ), isFalse);
    final nowhere = Sphere(id: 'n', centre: centre, through: centre);
    final lost = PointOnSphere.near(
      id: 'p',
      sphere: ball(),
      position: const Vec3(0, 0, -1),
    );
    expect(nowhere.isDefined, isFalse);
    expect(isOnFarSideOfItsSphere(lost, Vec3.unitZ), isTrue);
  });
}
