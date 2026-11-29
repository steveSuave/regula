// Intent 004, milestone 4, stage A: an angle of space as the screen
// sees it.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_hit_tester.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/label_layout.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

import '../../kitchen_sink.dart';

const _size = Size(800, 600);

CanvasViewport _camera({double tilt = 0, double rotation = 0}) =>
    CanvasViewport(
      ViewportState(pan: const Vec2(-400, 300), tilt: tilt, rotation: rotation),
    );

void _paint(Construction c, CanvasViewport viewport, {Set<String>? selected}) {
  final recorder = PictureRecorder();
  GeometryPainter(
    construction: c,
    viewport: viewport,
    revision: 0,
    defaultColor: const Color(0xFF000000),
    selectionColor: const Color(0xFF0000FF),
    selectedIds: selected ?? const {},
    highlightedIds: selected ?? const {},
  ).paint(Canvas(recorder), _size);
  recorder.endRecording();
}

void main() {
  const oblique = math.pi / 3;
  late Construction c;
  late VertexAngle angle;

  // An angle of 60° at the origin between a ray along x and a ray that
  // rises out of the base plane.
  setUp(() {
    c = Construction();
    final a = FreePoint(id: 'a', position: const Vec2(100, 0));
    final v = FreePoint(id: 'v', position: Vec2.zero);
    final b = FreePoint(
      id: 'b',
      position: const Vec2(50, 0),
      height: 50 * math.sqrt(3),
    );
    angle = VertexAngle(
      id: 'x',
      arm1: a,
      vertex: v,
      arm2: b,
      attributes: const ObjectAttributes(showValue: true, fillAlpha: 0.2),
    );
    c
      ..add(a)
      ..add(v)
      ..add(b)
      ..add(angle);
  });

  test('is drawn from space, and a planar angle is not', () {
    expect(drawnInSpace(angle), isTrue);
    c.setFreePointHeight('b', 0);
    expect(drawnInSpace(angle), isFalse);
  });

  test('its marker is an arc in the plane of its arms, at the marker radius '
      'in world units, from the first arm to the second', () {
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final marker = spaceAngleMarker(viewport, angle)!;
    final radius = viewport.screenToWorldLength(
      angle.attributes.angleMarkerRadius,
    );
    expect(marker.first, Vec3.zero);
    expect(marker[1].distanceTo(Vec3(radius, 0, 0)), lessThan(1e-9));
    expect(
      marker.last.distanceTo(Vec3(radius / 2, 0, radius * math.sqrt(3) / 2)),
      lessThan(1e-9),
    );
    for (final p in marker.skip(1)) {
      expect(p.norm, closeTo(radius, 1e-9));
      expect(p.y.abs(), lessThan(1e-9), reason: 'in the plane of the arms');
    }
    // Zoomed in, the marker keeps its size on screen.
    final near = CanvasViewport(
      const ViewportState(pan: Vec2(-400, 300), scale: 4, tilt: oblique),
    );
    expect(spaceAngleMarker(near, angle)![1].x, closeTo(radius / 4, 1e-9));
  });

  test('its ink is that marker through the camera: spokes and a rim', () {
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final marker = [
      for (final p in spaceAngleMarker(viewport, angle)!)
        viewport.spaceToScreen(p),
    ];
    final ink = screenInkOf(c.objects, viewport, _size, angle);
    expect(ink.segments.first, (marker[0], marker[1]));
    expect(ink.segments, contains((marker[1], marker[2])));
    expect(ink.segments, contains((marker[0], marker.last)));
    // n rim points give n spokes and n − 1 chords.
    expect(ink.segments, hasLength(2 * (marker.length - 1) - 1));
    expect(ink.segmentDepths, hasLength(ink.segments.length));
  });

  test('a right angle is the square a slant makes a parallelogram of', () {
    c.moveFreePoint('b', Vec2.zero);
    c.setFreePointHeight('b', 80);
    expect(angle.measure, math.pi / 2);
    final viewport = _camera(tilt: oblique);
    final marker = spaceAngleMarker(viewport, angle)!;
    final side = 0.7 * angle.attributes.angleMarkerRadius;
    expect(marker, [
      Vec3.zero,
      Vec3(side, 0, 0),
      Vec3(side, 0, side),
      Vec3(0, 0, side),
    ]);
  });

  test('a tap on the marker hits the angle, and its vertex still wins', () {
    const tester = SpaceHitTester();
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final marker = spaceAngleMarker(viewport, angle)!;
    final inside = viewport.spaceToScreen(
      (marker[0] + marker[marker.length ~/ 2]) * 0.5,
    );
    expect(tester.hitTest(c.objects, viewport, _size, inside, 4), same(angle));
    final atVertex = viewport.spaceToScreen(Vec3.zero);
    expect(
      tester.hitTest(c.objects, viewport, _size, atVertex, 8),
      same(c.byId('v')),
    );
  });

  test('its value reads past the marker, along the bisector as seen', () {
    final viewport = _camera(tilt: oblique);
    expect(labelText(angle), '60.0°');
    final rect = labelScreenRect(angle, viewport)!;
    final vertex = viewport.spaceToScreen(Vec3.zero);
    final tip = viewport.spaceToScreen(
      angle.spaceAngle!.bisector * angle.attributes.angleMarkerRadius,
    );
    // Farther from the vertex than the rim, on the rim's side.
    final towards = tip - vertex;
    final label =
        rect.center -
        Offset(angle.attributes.labelDx, angle.attributes.labelDy) -
        vertex;
    expect(label.distance, greaterThan(towards.distance));
    expect(
      (label.dx * towards.dx + label.dy * towards.dy) /
          (label.distance * towards.distance),
      closeTo(1, 1e-9),
    );
  });

  test('seen edge-on its value still has a place', () {
    // Looking along y, level: the arms' plane is the screen. Looking
    // along x at a marker in the y = 0 plane it would be a line; here
    // the camera is turned a quarter to put it edge-on.
    final viewport = _camera(tilt: math.pi / 2, rotation: math.pi / 2);
    final rect = labelScreenRect(angle, viewport)!;
    expect(rect.center.dx.isFinite && rect.center.dy.isFinite, isTrue);
  });

  test('the planar hit tester, the rubber band and Fit pass over it', () {
    const planar = CanvasHitTester();
    expect(planar.hitTestAll(c.objects, Vec2.zero, 50), isNot(contains(angle)));
    expect(
      planar.objectsContainedIn(c.objects, (_) => true),
      isNot(contains(angle)),
    );
    expect(fittedViewport(c.objects, _size), isNotNull);
  });

  test('the painter draws it at any tilt, the plan view included, '
      'selected or not', () {
    for (final tilt in [0.0, oblique, math.pi / 2, 2.5]) {
      _paint(c, _camera(tilt: tilt));
      _paint(c, _camera(tilt: tilt), selected: {'x'});
    }
  });

  test('every angle of the pyramid fixture paints, hit-tests and labels '
      'in every view', () {
    final pyramid = buildSpaceMeasures();
    const tester = SpaceHitTester();
    for (final tilt in [0.0, oblique, math.pi / 2]) {
      final viewport = _camera(tilt: tilt, rotation: -0.5);
      _paint(pyramid, viewport);
      for (final object in pyramid.objects.whereType<GeoAngle>()) {
        expect(object.isDefined, isTrue, reason: object.id);
        expect(drawnInSpace(object), isTrue, reason: object.id);
        final ink = screenInkOf(pyramid.objects, viewport, _size, object);
        expect(ink.segments, isNotEmpty, reason: object.id);
        labelScreenRect(object, viewport);
      }
      tester.hitTestAll(
        pyramid.objects,
        viewport,
        _size,
        const Offset(400, 300),
        24,
      );
    }
  });
}
