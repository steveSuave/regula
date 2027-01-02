// Intent 031, stage B: the triangle on a sphere, the angle between two
// arcs, and what reads them.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/set_arc_way_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/arc_angle.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/spherical_triangle.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/sphere_slide_session.dart';

import '../../../kitchen_sink.dart';

void main() {
  late Construction c;
  late Sphere ball;

  /// A sphere of radius 5 about (0, 0, 10).
  setUp(() {
    c = Construction();
    final centre = FreePoint(id: 'o', position: Vec2.zero, height: 10);
    final through = FreePoint(id: 'r', position: const Vec2(3, 4), height: 10);
    ball = Sphere(id: 's', centre: centre, through: through);
    c
      ..add(centre)
      ..add(through)
      ..add(ball);
  });

  PointOnSphere on(String id, Vec3 towards) {
    final point = PointOnSphere.near(
      id: id,
      sphere: ball,
      position: const Vec3(0, 0, 10) + towards,
    );
    c.add(point);
    return point;
  }

  GreatCircleArc arc(String id, GeoPoint from, GeoPoint to) {
    final plane = GreatCirclePlane(
      id: '${id}p',
      sphere: ball,
      start: from,
      end: to,
    );
    final arc = GreatCircleArc(id: id, plane: plane);
    c
      ..add(plane)
      ..add(arc);
    return arc;
  }

  /// The octant: corners along the three axes from the centre.
  ({SphericalTriangle t, List<GreatCircleArc> sides, List<PointOnSphere> at})
  octant() {
    final x = on('x', Vec3.unitX);
    final y = on('y', Vec3.unitY);
    final z = on('z', Vec3.unitZ);
    final sides = [arc('xy', x, y), arc('zy', z, y), arc('zx', z, x)];
    final t = SphericalTriangle(id: 't', sides: sides);
    c.add(t);
    return (t: t, sides: sides, at: [x, y, z]);
  }

  test('three arcs that close are a triangle: its corners, whichever way '
      'round each arc was drawn, and its area', () {
    final (:t, :sides, :at) = octant();
    expect(t.isDefined, isTrue);
    expect(t.parents, sides);
    // Corner i is where side i meets the side before it.
    expect(t.corners, at);
    expect(t.sidesAt(0), (sides[2], sides[0]));
    expect(t.sphere, same(ball));
    expect(t.triangle!.excess, closeTo(math.pi / 2, 1e-12));
    expect(t.area, closeTo(4 * math.pi * 25 / 8, 1e-10));
    // It is in no plane: a reader of flat polygons sees nothing.
    expect(t.polygonVertices, isNull);
    expect(t.polygonLoops, isEmpty);
    expect(t.spaceVertices, isNull);
    expect(t.sheet, Sheet.none);
  });

  test('arcs that do not close are refused', () {
    final x = on('x', Vec3.unitX);
    final y = on('y', Vec3.unitY);
    final z = on('z', Vec3.unitZ);
    final w = on('w', const Vec3(1, 1, 1));
    final xy = arc('xy', x, y);
    final yz = arc('yz', y, z);
    final zx = arc('zx', z, x);
    final zw = arc('zw', z, w);
    final yx = arc('yx', y, x);
    expect(SphericalTriangle.cornersOf([xy, yz, zx]), [x, y, z]);
    for (final sides in [
      [xy, yz],
      [xy, yz, zw],
      [xy, yz, xy],
      [xy, yx, yz],
      [xy, yz, zx, zw],
    ]) {
      expect(SphericalTriangle.cornersOf(sides), isNull, reason: '$sides');
      expect(
        () => SphericalTriangle(id: 'bad', sides: sides),
        throwsArgumentError,
      );
    }
    // Arcs of two spheres through the same points do not close either.
    final other = Sphere(
      id: 's2',
      centre: c.byId('o')! as FreePoint,
      through: c.byId('r')! as FreePoint,
    );
    c.add(other);
    final p = GreatCirclePlane(id: 'op', sphere: other, start: z, end: x);
    final onOther = GreatCircleArc(id: 'oa', plane: p);
    expect(SphericalTriangle.cornersOf([xy, yz, onOther]), isNull);
  });

  test('a side asked the longer way leaves no inside, and gives it back; '
      'the arcs and the angle stay', () {
    final (:t, :sides, :at) = octant();
    final angle = ArcAngle.at(
      id: 'ang',
      arc1: sides[2],
      arc2: sides[0],
      vertex: at[0],
    )!;
    final area = AreaMeasurement(id: 'ar', subject: t);
    c
      ..add(angle)
      ..add(area);
    expect(area.value, closeTo(t.area!, 1e-12));
    final command = SetArcWayCommand(arcId: 'xy', from: false, to: true);
    command.apply(c);
    expect(t.isDefined, isFalse);
    expect(t.triangle, isNull);
    expect(t.area, isNull);
    expect(area.value, isNull);
    expect(sides.every((side) => side.isDefined), isTrue);
    expect(angle.isDefined, isTrue);
    // The arc now leaves x the other way: the angle is the one that
    // completes the right angle to a half turn.
    expect(angle.measure, closeTo(math.pi / 2, 1e-12));
    command.undo(c);
    expect(t.isDefined, isTrue);
    expect(area.value, closeTo(4 * math.pi * 25 / 8, 1e-10));
  });

  test('a side held the longer way under a finger leaves no inside, and '
      'the triangle is back when the finger is lifted', () {
    final (:t, :sides, :at) = octant();
    final y = at[1];
    final session = SphereSlideSession.start(c, y)!;
    // Round the equator from y, through the place opposite x and on:
    // the side xy is carried past half the circle.
    for (final degrees in [120, 150, 175, 185, 200, 230]) {
      final angle = degrees * math.pi / 180;
      session.update(
        const Vec3(0, 0, 10) + Vec3(math.cos(angle), math.sin(angle), 0) * 5,
      );
      expect(sides[0].isDefined, isTrue);
      if (degrees > 180) {
        expect(sides[0].plane.isLongNow, isTrue, reason: '$degrees');
        expect(t.isDefined, isFalse, reason: '$degrees');
      } else {
        expect(t.isDefined, isTrue, reason: '$degrees');
      }
    }
    session.end()!.apply(c);
    expect(c.holdsArcs, isFalse);
    expect(sides[0].plane.isLongNow, isFalse);
    expect(t.isDefined, isTrue);
    // x at 0°, y at 230°, z at the pole: a lune of 130°.
    expect(t.triangle!.excess, closeTo(130 * math.pi / 180, 1e-9));
  });

  test('the triangle follows its sphere: moved and resized, the excess '
      'stays and the area goes as the square of the radius', () {
    final (:t, sides: _, at: _) = octant();
    final through = c.byId('r')! as FreePoint;
    final session = DragSession.start(c, through, through.chartPosition)!;
    session.update(const Vec2(6, 8));
    session.end()!.apply(c);
    expect(ball.sphere3!.radius, closeTo(10, 1e-12));
    expect(t.triangle!.excess, closeTo(math.pi / 2, 1e-12));
    expect(t.area, closeTo(4 * math.pi * 100 / 8, 1e-9));
  });

  test('the angle between two arcs at each corner is the kernel\'s, and is '
      'drawn at the corner between the two tangents', () {
    final a = on('a', const Vec3(1, 0.2, 0.3));
    final b = on('b', const Vec3(-0.3, 1, 0.4));
    final d = on('d', const Vec3(0.1, -0.2, 1));
    final sides = [arc('ab', a, b), arc('bd', b, d), arc('da', d, a)];
    final t = SphericalTriangle(id: 't', sides: sides);
    c.add(t);
    var sum = 0.0;
    for (var i = 0; i < 3; i++) {
      final (before, after) = t.sidesAt(i);
      final angle = ArcAngle.at(
        id: 'ang$i',
        arc1: before,
        arc2: after,
        vertex: t.corners[i],
      )!;
      c.add(angle);
      expect(angle.vertex, same(t.corners[i]));
      expect(angle.angle, isNull);
      expect(angle.sheet, Sheet.none);
      expect(angle.measure, closeTo(t.triangle!.angleAt(i), 1e-12));
      final space = angle.spaceAngle!;
      final at = t.corners[i].spacePosition!;
      expect(space.vertex, at);
      // Both arms touch the sphere at the corner.
      final out = at - ball.sphere3!.centre;
      expect(space.arm1.dot(out), closeTo(0, 1e-12));
      expect(space.arm2.dot(out), closeTo(0, 1e-12));
      // In the other order it is the same angle.
      final other = ArcAngle.at(
        id: 'o$i',
        arc1: after,
        arc2: before,
        vertex: t.corners[i],
      )!;
      expect(other.measure, closeTo(angle.measure!, 1e-12));
      sum += angle.measure!;
    }
    expect(sum - math.pi, closeTo(t.triangle!.excess, 1e-12));
  });

  test('an angle needs two arcs and an end of both', () {
    final x = on('x', Vec3.unitX);
    final y = on('y', Vec3.unitY);
    final z = on('z', Vec3.unitZ);
    final xy = arc('xy', x, y);
    final yz = arc('yz', y, z);
    expect(ArcAngle.at(id: 'a', arc1: xy, arc2: yz, vertex: x), isNull);
    expect(ArcAngle.at(id: 'a', arc1: xy, arc2: xy, vertex: x), isNull);
    expect(ArcAngle.at(id: 'a', arc1: xy, arc2: yz, vertex: z), isNull);
    final angle = ArcAngle.at(id: 'a', arc1: xy, arc2: yz, vertex: y)!;
    expect(angle.atEnd, isTrue);
    expect(angle.measure, closeTo(math.pi / 2, 1e-12));
    expect(
      () => ArcAngle(id: 'b', arc1: xy, arc2: yz, atEnd: false),
      throwsArgumentError,
    );
    // Two arcs that share both ends: the shorter and the longer way
    // between the same points meet at a half turn, at either end.
    final round = GreatCirclePlane(
      id: 'rp',
      sphere: ball,
      start: y,
      end: x,
      long: true,
    );
    final longer = GreatCircleArc(id: 'long', plane: round);
    for (final vertex in [x, y]) {
      final straight = ArcAngle.at(
        id: 'st',
        arc1: xy,
        arc2: longer,
        vertex: vertex,
      )!;
      expect(straight.vertex, same(vertex));
      expect(straight.measure, closeTo(math.pi, 1e-9));
    }
  });

  test('the figure: its area, its angle and its text, and the file it '
      'makes', () {
    final figure = buildSphericalTriangle();
    final t = figure.byId('t')! as SphericalTriangle;
    final kernel = t.triangle!;
    expect(kernel.radius, closeTo(100, 1e-9));
    expect(
      (figure.byId('ar')! as AreaMeasurement).value,
      closeTo(kernel.excess * 1e4, 1e-6),
    );
    expect(
      (figure.byId('ar')! as AreaMeasurement).spaceAnchor!.distanceTo(
        kernel.centre,
      ),
      closeTo(100, 1e-9),
    );
    expect(
      (figure.byId('ang')! as ArcAngle).measure,
      closeTo(kernel.angleAt(0), 1e-12),
    );
    final degrees = kernel.excess * 180 / math.pi;
    expect(
      (figure.byId('tx')! as ExpressionText).renderedText,
      'area ${kernel.area.toStringAsFixed(2)}, '
      'excess ${degrees.toStringAsFixed(2)}',
    );

    final json = encodeDocument(figure, viewport: const ViewportState());
    expect(json['version'], 4);
    Map<String, dynamic> entry(String id) => (json['objects'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((o) => o['id'] == id);
    expect(entry('t')['type'], 'SphericalTriangle');
    expect(entry('t')['parents'], ['ab', 'bc', 'ca']);
    expect(entry('t')['params'], isEmpty);
    expect(entry('ang')['type'], 'ArcAngle');
    expect(entry('ang')['parents'], ['ca', 'ab']);
    expect(entry('ang')['params'], {'atEnd': true});
    final again = encodeDocument(
      decodeDocument(json).construction,
      viewport: const ViewportState(),
    );
    expect(jsonEncode(again), jsonEncode(json));
  });

  test('a file whose triangle does not close, or whose angle is at no '
      'shared end, is a format error', () {
    Map<String, dynamic> document() => jsonDecode(
      jsonEncode(
        encodeDocument(
          buildSphericalTriangle(),
          viewport: const ViewportState(),
        ),
      ),
    ) as Map<String, dynamic>;
    Map<String, dynamic> entry(Map<String, dynamic> json, String id) =>
        (json['objects'] as List).cast<Map<String, dynamic>>().firstWhere(
          (o) => o['id'] == id,
        );
    for (final change in <void Function(Map<String, dynamic>)>[
      (json) => entry(json, 't')['parents'] = ['ab', 'bc'],
      (json) => entry(json, 't')['parents'] = ['ab', 'bc', 'bc'],
      (json) => entry(json, 't')['parents'] = ['ab', 'bc', 'ball'],
      (json) => entry(json, 't')['parents'] = ['ab', 'bc', 'ca', 'ab'],
      (json) => entry(json, 'ang')['parents'] = ['ca', 'bc'],
      (json) => entry(json, 'ang')['parents'] = ['ca', 'ca'],
      (json) => entry(json, 'ang')['parents'] = ['ca'],
      (json) => (entry(json, 'ang')['params'] as Map).remove('atEnd'),
      (json) => (entry(json, 'ang')['params'] as Map)['atEnd'] = false,
      (json) => (entry(json, 'ang')['params'] as Map)['atEnd'] = 'yes',
    ]) {
      final json = document();
      change(json);
      expect(() => decodeDocument(json), throwsFormatException);
    }
  });
}
