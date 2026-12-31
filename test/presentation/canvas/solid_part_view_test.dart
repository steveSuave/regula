// Intent 021: a part of a solid is drawn as a solid, strokes its own
// edges, and is picked by its faces.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/change_attributes_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';
import 'package:regula/presentation/canvas/hiders.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';

const _size = Size(800, 600);

/// Strokes and fills as the painter hands them over.
class _Recorder implements Canvas {
  final List<(Offset, Offset)> lines = [];
  final List<({Rect bounds, double alpha})> dashed = [];
  final List<Rect> fills = [];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => lines.add((p1, p2));

  @override
  void drawPath(Path path, Paint paint) {
    if (paint.style == PaintingStyle.stroke) {
      dashed.add((bounds: path.getBounds(), alpha: paint.color.a));
    } else {
      fills.add(path.getBounds());
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late Construction c;
  late Prism cube;
  late PolyhedronPart lower;
  var ids = 0;
  String newId() => 'n${ids++}';

  CanvasViewport camera({double tilt = math.pi / 3, double rotation = -0.5}) =>
      CanvasViewport(
        ViewportState(
          pan: const Vec2(-400, 300),
          tilt: tilt,
          rotation: rotation,
        ),
      );

  _Recorder paint(CanvasViewport viewport) {
    final recorder = _Recorder();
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

  void hide(Iterable<String> ids) {
    ChangeAttributesCommand({
      for (final id in ids) id: c.byId(id)!.attributes.copyWith(visible: false),
    }).apply(c);
  }

  void level(double height) {
    for (final id in const ['w0', 'w1', 'w2']) {
      c.setFreePointHeight(id, height);
    }
  }

  /// A cube of side 100 near the middle of the canvas, hidden with its
  /// edges as a cut hides it, and its lower half as a part. The plane is
  /// hidden too, so that every stroke counted is the part's.
  setUp(() {
    ids = 0;
    c = Construction();
    final tool = CubeTool(newId: newId)
      ..onInput(ToolInput(const Vec2(-50, -50), objects: c.objects));
    (tool.onInput(
      ToolInput(const Vec2(50, -50), objects: c.objects),
    ) as ToolCommitted).command.apply(c);
    cube = c.objects.whereType<Prism>().single;
    final on = [
      for (final (i, (x, y)) in const [
        (-200.0, -200.0),
        (200.0, -200.0),
        (-200.0, 200.0),
      ].indexed)
        FreePoint(id: 'w$i', position: Vec2(x, y)),
    ];
    on.forEach(c.add);
    level(50);
    final plane = ThreePointPlane(
      id: 'plane',
      point1: on[0],
      point2: on[1],
      point3: on[2],
    );
    c.add(plane);
    lower = PolyhedronPart(id: 'lower', solid: cube, plane: plane, side: -1);
    c.add(lower);
    hide([
      cube.id,
      plane.id,
      for (final segment in c.objects.whereType<Segment>()) segment.id,
    ]);
  });

  test('a part seen obliquely strokes its twelve edges, the three behind '
      'it dashed and dimmed, and tints its six faces', () {
    for (final rotation in [-0.5, 0.4, 2.0, -2.6]) {
      final strokes = paint(camera(rotation: rotation));
      expect(strokes.lines, hasLength(9), reason: 'rotation $rotation');
      expect(strokes.dashed, hasLength(3), reason: 'rotation $rotation');
      for (final stroke in strokes.dashed) {
        expect(stroke.alpha, closeTo(hiddenInkAlpha, 1e-6));
      }
      expect(strokes.fills, hasLength(6));
    }
  });

  test('its edges end at the cut: nothing is stroked above the plane', () {
    final viewport = camera();
    final strokes = paint(viewport);
    // The cube's top face, on screen: no stroke reaches it.
    final top = [
      for (final v in cube.spaceVertices!.sublist(4)) viewport.spaceToScreen(v),
    ];
    final highest = top.map((p) => p.dy).reduce(math.min);
    final cut = [
      for (final v in lower.spaceVertices!)
        if (v.z > 49) viewport.spaceToScreen(v),
    ];
    expect(cut, hasLength(4));
    final cutHighest = cut.map((p) => p.dy).reduce(math.min);
    expect(cutHighest, greaterThan(highest + 10));
    for (final (a, b) in strokes.lines) {
      expect(math.min(a.dy, b.dy), greaterThan(cutHighest - 1e-6));
    }
  });

  test('looking straight down nothing is dashed', () {
    final strokes = paint(camera(tilt: 0, rotation: 0));
    expect(strokes.dashed, isEmpty);
    expect(strokes.lines, hasLength(12));
  });

  test('hidden, it strokes nothing, tints nothing and hides nothing', () {
    hide([lower.id]);
    final viewport = camera();
    final strokes = paint(viewport);
    expect(strokes.lines, isEmpty);
    expect(strokes.dashed, isEmpty);
    expect(strokes.fills, isEmpty);
    expect(hidersOf(c.objects, viewport, _size).all, isEmpty);
  });

  test('it hides as a solid does: a face for each loop', () {
    expect(hidersOf(c.objects, camera(), _size).all, hasLength(6));
  });

  test('the face under a tap is the solid\'s own number for it, and the '
      'cut face has the number after them', () {
    final viewport = camera();
    final ink = screenInkOf(c.objects, viewport, _size, lower);
    expect(ink.faces, hasLength(6));
    expect(ink.segments, hasLength(12));
    // The middle of the cut, seen from above: the cut face.
    expect(
      ink.faceAt(viewport.spaceToScreen(lower.faceAnchor(6)!)),
      lower.cutFace,
    );
    expect(lower.cutFace, 6);
    // Each face it names is one the part has there.
    final seen = <int>{};
    final all = [for (final face in ink.faces) ...face.loop];
    final left = all.map((p) => p.dx).reduce(math.min);
    final right = all.map((p) => p.dx).reduce(math.max);
    final high = all.map((p) => p.dy).reduce(math.min);
    final low = all.map((p) => p.dy).reduce(math.max);
    for (var x = left; x < right; x += 3) {
      for (var y = high; y < low; y += 3) {
        final face = ink.faceAt(Offset(x, y));
        if (face != null) {
          seen.add(face);
          expect(lower.faceLoops(face), isNotEmpty);
        }
      }
    }
    // From above and one side: the cut and two of the cube's sides.
    expect(seen, hasLength(3));
    expect(seen, contains(6));
    expect(seen.contains(1), isFalse);
    // A point inside it is on its ink; one far off is not.
    expect(ink.distanceTo(viewport.spaceToScreen(lower.faceAnchor(6)!)), 0);
    expect(ink.distanceTo(const Offset(5, 5)), greaterThan(100));
  });

  test('with the plane dragged off the solid the part on that side is '
      'gone, and the other is the whole cube', () {
    level(150);
    final viewport = camera();
    final strokes = paint(viewport);
    expect(strokes.lines.length + strokes.dashed.length, 12);
    expect(lower.volume, closeTo(1e6, 1e-6));
    level(-20);
    final none = paint(viewport);
    expect(none.lines, isEmpty);
    expect(none.fills, isEmpty);
  });
}
