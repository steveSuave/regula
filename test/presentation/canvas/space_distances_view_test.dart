// Intent 004, milestone 4, stage B: a distance of space as the screen
// sees it — its text at a point of space, and its witness.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/point_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/presentation/canvas/canvas_hit_tester.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';
import 'package:regula/presentation/canvas/label_layout.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

const _size = Size(800, 600);

CanvasViewport _camera({double tilt = 0, double rotation = 0}) =>
    CanvasViewport(
      ViewportState(pan: const Vec2(-400, 300), tilt: tilt, rotation: rotation),
    );

/// Whole lines and dashed paths as the painter hands them over, with
/// the width and opacity each was drawn at.
class _StrokeRecorder implements Canvas {
  final List<({Offset from, Offset to, double width})> lines = [];
  final List<({Rect bounds, double width, double alpha})> dashed = [];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) =>
      lines.add((from: p1, to: p2, width: paint.strokeWidth));

  @override
  void drawPath(Path path, Paint paint) {
    if (paint.style == PaintingStyle.stroke) {
      dashed.add((
        bounds: path.getBounds(),
        width: paint.strokeWidth,
        alpha: paint.color.a,
      ));
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

_StrokeRecorder _paint(
  Construction c,
  CanvasViewport viewport, {
  Set<String> selected = const {},
}) {
  final recorder = _StrokeRecorder();
  GeometryPainter(
    construction: c,
    viewport: viewport,
    revision: 0,
    defaultColor: const Color(0xFF000000),
    selectionColor: const Color(0xFF0000FF),
    selectedIds: selected,
    highlightedIds: selected,
  ).paint(recorder, _size);
  return recorder;
}

void main() {
  const oblique = math.pi / 3;
  late Construction c;
  late FreePoint a;
  late FreePoint b;
  late FreePoint p;
  late ThreePointPlane floor;
  late DistanceMeasurement lifted;
  late PointPlaneDistanceMeasurement toPlane;

  setUp(() {
    c = Construction();
    a = FreePoint(id: 'a', position: const Vec2(-100, -50));
    b = FreePoint(id: 'b', position: const Vec2(100, -50));
    final d = FreePoint(id: 'd', position: const Vec2(-100, 80));
    p = FreePoint(id: 'p', position: const Vec2(20, 10), height: 120);
    floor = ThreePointPlane(id: 'f', point1: a, point2: b, point3: d);
    lifted = DistanceMeasurement(id: 'ap', point1: a, point2: p);
    toPlane = PointPlaneDistanceMeasurement(id: 'pf', point: p, plane: floor);
    for (final object in [a, b, d, p, floor, lifted, toPlane]) {
      c.add(object);
    }
  });

  test('is drawn from space, and a planar distance is not', () {
    expect(drawnInSpace(lifted), isTrue);
    expect(drawnInSpace(toPlane), isTrue);
    final planar = DistanceMeasurement(id: 'ab', point1: a, point2: b);
    c.add(planar);
    expect(drawnInSpace(planar), isFalse);
    c.setFreePointHeight('p', 0);
    expect(drawnInSpace(lifted), isFalse);
    expect(drawnInSpace(toPlane), isTrue, reason: 'never in a sheet');
  });

  test('its text hangs where its space anchor is seen, and reads the '
      'length', () {
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final ink = screenInkOf(c.objects, viewport, _size, lifted);
    expect(ink.anchor, viewport.spaceToScreen(lifted.spaceAnchor!));
    expect(ink.segments, isEmpty, reason: 'two points say it');
    expect(labelText(toPlane), '120.00');
    final rect = labelScreenRect(toPlane, viewport)!;
    final base = viewport.spaceToScreen(const Vec3(20, 10, 60));
    expect(
      rect.topLeft,
      base + Offset(toPlane.attributes.labelDx, toPlane.attributes.labelDy),
    );
  });

  test('the witness is one segment of ink, from the point to its foot', () {
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final ink = screenInkOf(c.objects, viewport, _size, toPlane);
    expect(ink.segments, [
      (
        viewport.spaceToScreen(const Vec3(20, 10, 120)),
        viewport.spaceToScreen(const Vec3(20, 10, 0)),
      ),
    ]);
    expect(ink.segmentDepths, hasLength(1));
  });

  test('the painter draws the witness thin, and no thicker when the '
      'object\'s stroke is', () {
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final from = viewport.spaceToScreen(const Vec3(20, 10, 120));
    final to = viewport.spaceToScreen(const Vec3(20, 10, 0));
    final strokes = _paint(
      c,
      viewport,
    ).lines.where((l) => l.from == from && l.to == to);
    expect(strokes, hasLength(1));
    expect(strokes.single.width, witnessStrokeWidth);
    expect(toPlane.attributes.strokeWidth, greaterThan(witnessStrokeWidth));
  });

  test('a distance between two points has no witness to draw', () {
    final viewport = _camera(tilt: oblique);
    final from = viewport.spaceToScreen(a.spacePosition!);
    final to = viewport.spaceToScreen(p.spacePosition!);
    expect(
      _paint(c, viewport).lines.where((l) => l.from == from && l.to == to),
      isEmpty,
    );
  });

  test('a tap on the witness or on the anchor hits the measurement', () {
    const tester = SpaceHitTester();
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final onWitness = viewport.spaceToScreen(const Vec3(20, 10, 30));
    expect(
      tester.hitTestAll(c.objects, viewport, _size, onWitness, 6),
      contains(toPlane),
    );
    final atAnchor = viewport.spaceToScreen(lifted.spaceAnchor!);
    expect(
      tester.hitTest(c.objects, viewport, _size, atAnchor, 6),
      same(lifted),
    );
  });

  test('the planar hit tester, the rubber band and Fit pass over it', () {
    const planar = CanvasHitTester();
    expect(
      planar.hitTestAll(c.objects, const Vec2(20, 10), 500),
      isNot(contains(toPlane)),
    );
    expect(
      planar.objectsContainedIn(c.objects, (_) => true),
      allOf(isNot(contains(toPlane)), isNot(contains(lifted))),
    );
    expect(fittedViewport(c.objects, _size), isNotNull);
  });

  test('the painter draws both at any tilt, the plan view included, '
      'selected or not', () {
    for (final tilt in [0.0, oblique, math.pi / 2, 2.5]) {
      _paint(c, _camera(tilt: tilt));
      _paint(c, _camera(tilt: tilt), selected: {'ap', 'pf'});
    }
  });

  test('a witness behind a face of a solid is dashed and dimmed there', () {
    // A cube of side 100, and the distance from its far corner to a
    // face across from it: a witness along a back edge, behind a face.
    final cube = Construction();
    var ids = 0;
    String newId() => 'n${ids++}';
    final tool = CubeTool(newId: newId)
      ..onInput(ToolInput(const Vec2(-50, -50), objects: cube.objects));
    (tool.onInput(
      ToolInput(const Vec2(50, -50), objects: cube.objects),
    ) as ToolCommitted).command.apply(cube);
    final solid = cube.objects.whereType<Prism>().single;
    final viewport = _camera(tilt: oblique, rotation: -0.5);
    final v = solid.spaceVertices!;
    var far = 0;
    for (var i = 1; i < 8; i++) {
      if (viewport.depthOf(v[i]) < viewport.depthOf(v[far])) {
        far = i;
      }
    }
    // A face that does not hold the far corner.
    final opposite = [
      for (var f = 0; f < solid.faces.length; f++)
        if (!solid.faces[f].contains(far)) f,
    ].first;
    final farPoint = FreePoint(
      id: 'far',
      position: Vec2(v[far].x, v[far].y),
      height: v[far].z,
    );
    final plane = FacePlane(id: 'fp', solid: solid, face: opposite);
    final measure = PointPlaneDistanceMeasurement(
      id: 'm',
      point: farPoint,
      plane: plane,
    );
    cube
      ..add(farPoint)
      ..add(plane)
      ..add(measure);
    expect(measure.value, closeTo(100, 1e-9));
    final strokes = _paint(cube, viewport);
    final thinDashed = strokes.dashed.where(
      (d) => d.width == witnessStrokeWidth,
    );
    expect(thinDashed, isNotEmpty);
    for (final dash in thinDashed) {
      expect(dash.alpha, closeTo(hiddenInkAlpha, 1e-6));
    }
  });

  test('the common perpendicular of two skew lines is its witness', () {
    final q = FreePoint(id: 'q', position: const Vec2(20, 90), height: 120);
    final ab = Segment(id: 'sab', point1: a, point2: b);
    final pq = Segment(id: 'spq', point1: p, point2: q);
    final between = LineDistanceMeasurement(id: 'x', line1: ab, line2: pq);
    for (final object in [q, ab, pq, between]) {
      c.add(object);
    }
    final viewport = _camera(tilt: oblique, rotation: 0.3);
    final ink = screenInkOf(c.objects, viewport, _size, between);
    expect(ink.segments, hasLength(1));
    final (from, to) = ink.segments.single;
    expect(
      (from - viewport.spaceToScreen(const Vec3(20, -50, 0))).distance,
      lessThan(1e-9),
    );
    expect(
      (to - viewport.spaceToScreen(const Vec3(20, -50, 120))).distance,
      lessThan(1e-9),
    );
    expect(labelText(between), '120.00');
  });
}
