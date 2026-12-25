// Intent 015, stage B: the two points where a line meets a cone or a
// cylinder.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_solid_intersection_point.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';

import '../../../kitchen_sink.dart';

void main() {
  late Construction c;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  FreePoint point(String id, double x, double y, [double height = 0]) =>
      added(FreePoint(id: id, position: Vec2(x, y), height: height));

  /// Radius 30 about the origin, 60 high.
  CircleCenterPoint base() => added(
    CircleCenterPoint(
      id: 'k',
      center: point('o', 0, 0),
      onCircle: point('r', 30, 0),
    ),
  );
  Cone cone() => added(Cone(id: 's', base: base(), apex: point('t', 0, 0, 60)));
  Cylinder cylinder() =>
      added(Cylinder(id: 's', base: base(), top: point('t', 0, 0, 60)));

  /// Along x at height [h] and depth [y].
  LineThroughTwoPoints across(double h, [double y = 0]) => added(
    LineThroughTwoPoints(
      id: 'l',
      point1: point('a', -100, y, h),
      point2: point('b', 100, y, h),
    ),
  );

  List<LineSolidIntersectionPoint> meets(GeoLine line, GeoRoundSolid solid) => [
    for (final branch in [0, 1])
      added(
        LineSolidIntersectionPoint(
          id: 'm$branch',
          line: line,
          solid: solid,
          branch: branch,
        ),
      ),
  ];

  void expectAt(GeoPoint point, Vec3 at, {String? reason}) {
    expect(point.spacePosition, isNotNull, reason: reason);
    expect(point.spacePosition!.distanceTo(at), lessThan(1e-9), reason: reason);
  }

  void slide(double y, double h) {
    for (final (id, x) in [('a', -100.0), ('b', 100.0)]) {
      c
        ..moveFreePoint(id, Vec2(x, y))
        ..setFreePointHeight(id, h);
    }
  }

  setUp(() => c = Construction());

  test('the two meets, first and second along the line, with no sheet', () {
    final [first, second] = meets(across(20), cone());
    expectAt(first, const Vec3(-20, 0, 20));
    expectAt(second, const Vec3(20, 0, 20));
    expect(first.position, isNull);
    expect(first.projPoint, isNull);
    expect(first.sheet, Sheet.none);
    expect(first.parents, [c.byId('l'), c.byId('s')]);
  });

  test('a segment is met along its carrier', () {
    final solid = cylinder();
    final segment = added(
      Segment(
        id: 'l',
        point1: point('a', 50, 0, 20),
        point2: point('b', 90, 0, 20),
      ),
    );
    final [first, second] = meets(segment, solid);
    expect(
      {first.spacePosition!.x.round(), second.spacePosition!.x.round()},
      {-30, 30},
    );
  });

  test('each keeps its name while the line is dragged across the solid, '
      'out, and back in', () {
    final [first, second] = meets(across(20), cylinder());
    for (var y = 0.0; y < 30; y += 1.5) {
      slide(y, 20);
      final half = math.sqrt(900 - y * y);
      expectAt(first, Vec3(-half, y, 20), reason: 'y = $y');
      expectAt(second, Vec3(half, y, 20), reason: 'y = $y');
    }
    // Touching the side, and past it: no meet.
    for (final y in [30.0, 30.001, 80.0]) {
      slide(y, 20);
      expect(first.isDefined, isFalse, reason: 'y = $y');
      expect(second.isDefined, isFalse, reason: 'y = $y');
    }
    slide(18, 20);
    expectAt(first, const Vec3(-24, 18, 20));
    expectAt(second, const Vec3(24, 18, 20));
  });

  test('raised out through an end: there in the end\'s own plane, gone '
      'above it, and back', () {
    final [first, second] = meets(across(20), cylinder());
    slide(0, 60);
    expectAt(first, const Vec3(-30, 0, 60));
    expectAt(second, const Vec3(30, 0, 60));
    slide(0, 60.001);
    expect(first.isDefined, isFalse);
    slide(0, 0);
    expectAt(first, const Vec3(-30, 0, 0));
    slide(0, -0.001);
    expect(second.isDefined, isFalse);
    slide(0, 40);
    expectAt(second, const Vec3(30, 0, 40));
  });

  test('a meet passes from the side to an end without a jump', () {
    final [_, second] = meets(across(20), cylinder());
    // The far end of the line raised: it leaves through the side, then
    // through the top.
    Vec3? before;
    // At 20 + 40 / 0.35 the line comes over the near rim, at x = -30.
    for (var h = 20.0; h < 134; h += 0.5) {
      c.setFreePointHeight('b', h);
      final now = second.spacePosition!;
      final onSide = (now.x - 30).abs() < 1e-9;
      final onTop = (now.z - 60).abs() < 1e-9;
      expect(onSide || onTop, isTrue, reason: 'h = $h');
      if (before != null) {
        // Fastest just over the rim, at 8000 / 61.5² for each unit of h.
        expect(now.distanceTo(before), lessThan(1.07), reason: 'h = $h');
      }
      before = now;
    }
    expect(before!.x, inInclusiveRange(-30, -29));
    c.setFreePointHeight('b', 134.5);
    expect(second.isDefined, isFalse, reason: 'over the top');
  });

  test('from the apex to the rim: the ends of the stretch in the side, '
      'while the solid is dragged about', () {
    final solid = cone();
    final line = added(
      LineThroughTwoPoints(
        id: 'l',
        point1: c.byId('t')! as GeoPoint,
        point2: c.byId('r')! as GeoPoint,
      ),
    );
    final both = meets(line, solid);
    final random = math.Random(3);
    for (var i = 0; i < 300; i++) {
      final apex = Vec3(
        random.nextDouble() * 200 - 100,
        random.nextDouble() * 200 - 100,
        5 + random.nextDouble() * 200,
      );
      final rim = Vec2(random.nextDouble() * 90 + 5, random.nextDouble() * 90);
      c
        ..moveFreePoint('t', Vec2(apex.x, apex.y))
        ..setFreePointHeight('t', apex.z)
        ..moveFreePoint('r', rim);
      final ends = [for (final m in both) m.spacePosition];
      expect(ends, everyElement(isNotNull), reason: '$i');
      if (ends[0]!.distanceTo(apex) > 1e-6) {
        ends.insert(0, ends.removeLast());
      }
      expect(ends[0]!.distanceTo(apex), lessThan(1e-9), reason: '$i');
      expect(
        ends[1]!.distanceTo(Vec3(rim.x, rim.y, 0)),
        lessThan(1e-9),
        reason: '$i',
      );
    }
  });

  test('gone with the solid, and back with it', () {
    final [first, _] = meets(across(20), cone());
    c.setFreePointHeight('t', 0);
    expect(first.isDefined, isFalse, reason: 'a flat cone');
    c.moveFreePoint('r', Vec2.zero);
    expect(first.isDefined, isFalse, reason: 'no base');
    c
      ..moveFreePoint('r', const Vec2(30, 0))
      ..setFreePointHeight('t', 60);
    expectAt(first, const Vec3(-20, 0, 20));
  });

  test('rejects a branch that is not 0 or 1, and a sphere', () {
    final line = across(20);
    expect(
      () => LineSolidIntersectionPoint(
        id: 'm',
        line: line,
        solid: cone(),
        branch: 2,
      ),
      throwsArgumentError,
    );
    final ball = added(
      Sphere(
        id: 'ball',
        centre: c.byId('o')! as GeoPoint,
        through: c.byId('r')! as GeoPoint,
      ),
    );
    expect(
      () => LineSolidIntersectionPoint(
        id: 'm',
        line: line,
        solid: ball,
        branch: 0,
      ),
      throwsArgumentError,
    );
  });

  test('lies in every plane its line lies in, by construction', () {
    final solid = cone();
    final line = across(20);
    final a = c.byId('a')! as GeoPoint;
    final holds = added(
      ThreePointPlane(
        id: 'p',
        point1: a,
        point2: c.byId('b')! as GeoPoint,
        point3: point('d', 0, 100, 90),
      ),
    );
    final other = added(
      ThreePointPlane(
        id: 'q',
        point1: a,
        point2: point('e', 0, -100, 10),
        point3: point('f', 0, 100, 10),
      ),
    );
    final [first, _] = meets(line, solid);
    expect(liesIn(first, holds), isTrue);
    expect(liesIn(first, other), isFalse);
  });

  test('the shared sample: every meet is there', () {
    final sample = buildSolidMeets();
    final points = sample.objects.whereType<LineSolidIntersectionPoint>();
    expect(points, hasLength(6));
    for (final p in points) {
      expect(p.isDefined, isTrue, reason: p.id);
    }
  });
}
