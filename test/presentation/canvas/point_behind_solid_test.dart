// Intent 034, stage B: a point behind a solid is painted faint, and the
// canvas rings a tapped point by the same answer.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/change_attributes_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hiders.dart';

const _size = Size(800, 600);

CanvasViewport _camera({double tilt = math.pi / 3}) => CanvasViewport(
  ViewportState(pan: const Vec2(-400, 300), tilt: tilt, rotation: -0.5),
);

FreePoint _at(String id, Vec3 p) =>
    FreePoint(id: id, position: Vec2(p.x, p.y), height: p.z);

/// Every filled disc the painter hands over: where, and how opaque.
class _Dots implements Canvas {
  final List<({Offset centre, double alpha})> dots = [];

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    if (paint.style == PaintingStyle.fill) {
      dots.add((centre: c, alpha: paint.color.a));
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

_Dots _paint(Construction c, CanvasViewport viewport) {
  final recorder = _Dots();
  GeometryPainter(
    construction: c,
    viewport: viewport,
    revision: 0,
    defaultColor: const Color(0xFF000000),
    selectionColor: const Color(0xFF0000FF),
    selectedIds: const {},
    highlightedIds: const {},
  ).paint(recorder, _size);
  return recorder;
}

void main() {
  late Construction c;
  late Prism cube;
  late Vec3 middle;

  bool behind(GeoObject object, [CanvasViewport? camera]) {
    final viewport = camera ?? _camera();
    return isPointBehindSolid(
      object,
      hidersOf(c.objects, viewport, _size),
      viewport,
    );
  }

  setUp(() {
    c = Construction();
    var ids = 0;
    final tool = CubeTool(newId: () => 'n${ids++}')
      ..onInput(ToolInput(const Vec2(-50, -50), objects: c.objects));
    (tool.onInput(
      ToolInput(const Vec2(50, -50), objects: c.objects),
    ) as ToolCommitted).command.apply(c);
    cube = c.objects.whereType<Prism>().single;
    final corners = cube.spaceVertices!;
    middle = corners.reduce((a, b) => a + b) * (1 / corners.length);
  });

  group('a cube', () {
    test('a point behind it and a point inside it are behind; one in '
        'front and one beside are not', () {
      final view = _camera().towardsViewer;
      final inside = _at('in', middle);
      final back = _at('back', middle - view * 300);
      final front = _at('front', middle + view * 300);
      final beside = _at('beside', middle + const Vec3(400, 0, 0));
      [inside, back, front, beside].forEach(c.add);
      expect(behind(inside), isTrue);
      expect(behind(back), isTrue);
      expect(behind(front), isFalse);
      expect(behind(beside), isFalse);
    });

    test('of its own corners one is behind it, and no corner is hidden by '
        'a face it lies in', () {
      final corners = [
        for (final object in c.objects)
          if (object is GeoPoint &&
              cube.spaceVertices!.any(
                (v) => v.distanceTo(object.spacePosition!) < 1e-9,
              ))
            object,
      ];
      expect(corners, hasLength(8));
      expect(corners.where(behind), hasLength(1));
    });

    test('a cube that is not shown, and a camera straight down, put '
        'nothing behind', () {
      final inside = _at('in', middle);
      c.add(inside);
      expect(behind(inside, _camera(tilt: 0)), isFalse);
      ChangeAttributesCommand({
        cube.id: cube.attributes.copyWith(visible: false),
      }).apply(c);
      expect(behind(inside), isFalse);
    });

    test('something that is not a point is never behind', () {
      expect(behind(cube), isFalse);
    });

    test('the painter dims exactly the points that are behind', () {
      final view = _camera().towardsViewer;
      [
        _at('in', middle),
        _at('back', middle - view * 300 + const Vec3(20, 0, 0)),
        _at('front', middle + view * 300 + const Vec3(0, 20, 0)),
        _at('beside', middle + const Vec3(400, 0, 0)),
      ].forEach(c.add);
      final camera = _camera();
      final dots = _paint(c, camera).dots;
      var faint = 0;
      var whole = 0;
      for (final point in c.objects.whereType<GeoPoint>()) {
        if (!point.attributes.visible || point.isInternal) {
          continue;
        }
        final at = camera.spaceToScreen(point.spacePosition!);
        final dot = dots.where((d) => (d.centre - at).distance < 1e-6);
        expect(dot, isNotEmpty, reason: point.id);
        final expected = behind(point) ? farSideAlpha : 1.0;
        for (final d in dot) {
          expect(d.alpha, closeTo(expected, 1e-6), reason: point.id);
        }
        behind(point) ? faint++ : whole++;
      }
      expect(faint, greaterThanOrEqualTo(3));
      expect(whole, greaterThanOrEqualTo(9));
    });
  });

  group('a sphere', () {
    late Sphere sphere;
    const o = Vec3(200, 0, 60);
    const r = 50.0;

    setUp(() {
      final centre = _at('o', o);
      final through = _at('r', o + const Vec3(r, 0, 0));
      sphere = Sphere(id: 's', centre: centre, through: through);
      c
        ..add(centre)
        ..add(through)
        ..add(sphere);
    });

    test('its centre and a point inside it are not behind it; a point on '
        'its far side and one behind it are', () {
      final view = _camera().towardsViewer;
      expect(behind(c.byId('o')!), isFalse);
      final inside = _at('in', o - view * (r / 2));
      final farPole = _at('far', o - view * r);
      final nearPole = _at('near', o + view * r);
      final back = _at('back', o - view * (r + 40));
      [inside, farPole, nearPole, back].forEach(c.add);
      expect(behind(inside), isFalse);
      expect(behind(farPole), isTrue);
      expect(behind(nearPole), isFalse);
      expect(behind(back), isTrue);
    });

    test('a point glued to it is asked of its own direction, with no '
        'margin at the outline', () {
      final view = _camera().towardsViewer;
      // A direction square to the view, then a hair each way.
      final sideways = view.cross(const Vec3(0, 0, 1));
      final across = sideways * (1 / sideways.norm);
      for (final lean in [1e-9, 1e-3, 0.5]) {
        final near = PointOnSphere.near(
          id: 'pn',
          sphere: sphere,
          position: o + (across + view * lean) * r,
        );
        final far = PointOnSphere.near(
          id: 'pf',
          sphere: sphere,
          position: o + (across - view * lean) * r,
        );
        expect(behind(near), isFalse, reason: 'near, $lean');
        expect(behind(far), isTrue, reason: 'far, $lean');
      }
    });

    test('a point glued to its near side is behind the cube when the cube '
        'is in front of it', () {
      final view = _camera().towardsViewer;
      final glued = PointOnSphere.near(
        id: 'p',
        sphere: sphere,
        position: o + view * r,
      );
      c.add(glued);
      expect(behind(glued), isFalse);
      // The same place seen with the whole figure turned is another
      // test; here the sphere is moved behind the cube instead.
      final moved = _at('o2', middle - view * 200);
      final rim = _at('r2', middle - view * 200 + const Vec3(r, 0, 0));
      final second = Sphere(id: 's2', centre: moved, through: rim);
      final onSecond = PointOnSphere.near(
        id: 'p2',
        sphere: second,
        position: middle - view * (200 - r),
      );
      [moved, rim, second, onSecond].forEach(c.add);
      expect(isOnFarSideOfItsSurface(onSecond, view), isFalse);
      expect(behind(onSecond), isTrue);
    });
  });
}
