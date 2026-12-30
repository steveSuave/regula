// Intent 017: the new distances as the screen sees them — a point's
// distance to a line in the plan view, and the two distances to a
// plane in space.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/point_line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';
import 'package:regula/presentation/canvas/label_layout.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';

const _size = Size(800, 600);

CanvasViewport _camera({double tilt = 0, double rotation = 0}) =>
    CanvasViewport(
      ViewportState(pan: const Vec2(-400, 300), tilt: tilt, rotation: rotation),
    );

class _LineRecorder implements Canvas {
  final List<({Offset from, Offset to, double width})> lines = [];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) =>
      lines.add((from: p1, to: p2, width: paint.strokeWidth));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

_LineRecorder _paint(Construction c, CanvasViewport viewport) {
  final recorder = _LineRecorder();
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

bool _near(Offset a, Offset b) => (a - b).distance < 1e-6;

void main() {
  late Construction c;

  FreePoint point(String id, double x, double y, [double height = 0]) {
    final p = FreePoint(id: id, position: Vec2(x, y), height: height);
    c.add(p);
    return p;
  }

  setUp(() => c = Construction());

  group('a point\'s distance to a line of its plane', () {
    late PointLineDistanceMeasurement d;

    setUp(() {
      final l = Segment(
        id: 'l',
        point1: point('a', -100, -50),
        point2: point('b', 100, -50),
      );
      d = PointLineDistanceMeasurement(
        id: 'x',
        point: point('p', 20, 70),
        line: l,
      );
      c
        ..add(l)
        ..add(d);
    });

    test('is drawn in its sheet, and reads the length', () {
      expect(drawnInSpace(d), isFalse);
      expect(labelText(d), '120.00');
    });

    for (final (name, viewport) in [
      ('the plan view', _camera()),
      ('a tilted view', _camera(tilt: math.pi / 3, rotation: 0.3)),
    ]) {
      test('in $name the painter draws the perpendicular, thin', () {
        final from = viewport.spaceToScreen(const Vec3(20, 70, 0));
        final to = viewport.spaceToScreen(const Vec3(20, -50, 0));
        final strokes = _paint(
          c,
          viewport,
        ).lines.where((l) => _near(l.from, from) && _near(l.to, to));
        expect(strokes, hasLength(1));
        expect(strokes.single.width, witnessStrokeWidth);
        expect(d.attributes.strokeWidth, greaterThan(witnessStrokeWidth));
      });
    }

    test('lifted, the same perpendicular is ink of space', () {
      c.setFreePointHeight('p', 30);
      expect(drawnInSpace(d), isTrue);
      final viewport = _camera(tilt: math.pi / 3, rotation: 0.3);
      final ink = screenInkOf(c.objects, viewport, _size, d);
      expect(ink.segments, [
        (
          viewport.spaceToScreen(const Vec3(20, 70, 30)),
          viewport.spaceToScreen(const Vec3(20, -50, 0)),
        ),
      ]);
      expect(ink.anchor, viewport.spaceToScreen(d.spaceAnchor!));
    });
  });

  group('the distances to a plane', () {
    late ThreePointPlane floor;

    setUp(() {
      floor = ThreePointPlane(
        id: 'f',
        point1: point('f1', -100, -50),
        point2: point('f2', 100, -50),
        point3: point('f3', -100, 80),
      );
      c.add(floor);
    });

    test('parallel planes: one segment of ink, and the text at its '
        'middle; planes that meet: the text alone', () {
      final above = ThreePointPlane(
        id: 'g',
        point1: point('g1', -100, -50, 90),
        point2: point('g2', 100, -50, 90),
        point3: point('g3', -100, 80, 90),
      );
      final d = PlaneDistanceMeasurement(id: 'x', plane1: floor, plane2: above);
      c
        ..add(above)
        ..add(d);
      final viewport = _camera(tilt: math.pi / 3, rotation: 0.3);
      var ink = screenInkOf(c.objects, viewport, _size, d);
      final (from, to) = d.witness!;
      expect(ink.segments, [
        (viewport.spaceToScreen(from), viewport.spaceToScreen(to)),
      ]);
      expect(ink.anchor, viewport.spaceToScreen((from + to) * 0.5));
      expect(labelText(d), '90.00');
      c.setFreePointHeight('g2', 120);
      ink = screenInkOf(c.objects, viewport, _size, d);
      expect(ink.segments, isEmpty);
      expect(ink.anchor, viewport.spaceToScreen(d.spaceAnchor!));
      expect(labelText(d), '0.00');
    });

    test('a line parallel to a plane: one segment of ink from its '
        'middle', () {
      final l = Segment(
        id: 'l',
        point1: point('a', -40, 0, 60),
        point2: point('b', 40, 20, 60),
      );
      final d = LinePlaneDistanceMeasurement(id: 'x', line: l, plane: floor);
      c
        ..add(l)
        ..add(d);
      final viewport = _camera(tilt: math.pi / 3, rotation: 0.3);
      final ink = screenInkOf(c.objects, viewport, _size, d);
      expect(ink.segments, hasLength(1));
      final (from, to) = ink.segments.single;
      expect(
        _near(from, viewport.spaceToScreen(const Vec3(0, 10, 60))),
        isTrue,
      );
      expect(_near(to, viewport.spaceToScreen(const Vec3(0, 10, 0))), isTrue);
      final strokes = _paint(
        c,
        viewport,
      ).lines.where((s) => _near(s.from, from) && _near(s.to, to));
      expect(strokes.single.width, witnessStrokeWidth);
    });
  });
}
