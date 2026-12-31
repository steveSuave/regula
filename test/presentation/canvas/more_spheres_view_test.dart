// Intent 019, stage A: a very large sphere on the canvas, and the plane
// two spheres share while it is the active one.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/four_point_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/style_traits.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hidden_line.dart';
import 'package:regula/presentation/canvas/hiders.dart';
import 'package:regula/presentation/canvas/large_radius_arc.dart';
import 'package:regula/presentation/canvas/round_outline.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';

import '../../kitchen_sink.dart';

const _size = Size(800, 600);
const _selection = Color(0xFFB26A00);

/// Counts what is stroked in the selection colour, and what is filled.
class _Recorder implements Canvas {
  int selectionStrokes = 0;
  int lines = 0;
  final List<double> fillAlphas = [];

  @override
  void drawPath(Path path, Paint paint) {
    if (paint.style == PaintingStyle.fill) {
      fillAlphas.add(paint.color.a);
    } else if (paint.color.toARGB32() == _selection.toARGB32()) {
      selectionStrokes++;
    }
  }

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => lines++;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late Construction c;

  FreePoint point(String id, double x, double y, [double height = 0]) {
    final p = FreePoint(id: id, position: Vec2(x, y), height: height);
    c.add(p);
    return p;
  }

  /// A unit cube at the origin, by the tool.
  Prism cube() {
    var ids = 0;
    final tool = CubeTool(newId: () => 'k${ids++}')
      ..onInput(ToolInput(Vec2.zero, objects: c.objects));
    (tool.onInput(
      ToolInput(const Vec2(1, 0), objects: c.objects),
    ) as ToolCommitted).command.apply(c);
    return c.objects.whereType<Prism>().single;
  }

  /// Four points of a figure 1 across, the fourth [height] off the plane
  /// of the others.
  FourPointSphere nearlyFlat(double height) {
    final s = FourPointSphere(
      id: 's',
      point1: point('a', 0, 0),
      point2: point('b', 1, 0),
      point3: point('c', 0, 1),
      point4: point('d', 0.7, 0.8, height),
    );
    c.add(s);
    return s;
  }

  setUp(() => c = Construction());

  group('Fit and the point the camera turns about', () {
    ViewportState fit() =>
        fittedViewport(c.objects, _size, rotation: -0.5, tilt: math.pi / 3)!;

    test('leave out a sphere more than ten times as wide as the rest', () {
      final s = nearlyFlat(1e-6);
      expect(s.sphere3!.radius, greaterThan(1e4));
      final view = fit();
      final centre = figureCentre(c.objects)!;
      c.removeWithDependents('s');
      expect(view, fit());
      expect(centre, figureCentre(c.objects));
      expect(centre.norm, lessThan(2));
    });

    test('take one that is ten times or less, and one with only its centre '
        'to be compared with', () {
      final o = point('o', 0, 0);
      c.add(FixedRadiusSphere(id: 's', centre: o, radius: 1e5));
      expect(framedBalls(c.objects), hasLength(1));
      point('p', 1, 0);
      expect(framedBalls(c.objects), isEmpty);
      point('q', 25000, 0);
      expect(framedBalls(c.objects), hasLength(1));
      expect(visibleBalls(c.objects), hasLength(1));
    });

    test('compare each sphere with the smaller ones', () {
      final o = point('o', 0, 0);
      for (final (i, radius) in [900.0, 1.0, 1e6, 9.0, 80.0].indexed) {
        c.add(FixedRadiusSphere(id: 's$i', centre: o, radius: radius));
      }
      expect(
        [for (final ball in framedBalls(c.objects)) ball.radius],
        [1, 9, 80, 900],
      );
    });
  });

  test('a cube keeps its hidden edges beside a sphere of radius 1e6', () {
    final solid = cube();
    final view = CanvasViewport(
      fittedViewport(c.objects, _size, rotation: -0.5, tilt: math.pi / 3)!,
    );
    List<bool> hidden(Hiders hiders) => [
      for (final (i, j) in solid.edges)
        () {
          final a = solid.spaceVertices![i];
          final b = solid.spaceVertices![j];
          final middle = (a + b) / 2;
          return hiders.all.any(
            (h) => h.hides(
              view.spaceToScreen(middle),
              view.depthOf(middle),
              hiders.margin,
            ),
          );
        }(),
    ];

    final alone = hidersOf(c.objects, view, _size);
    expect(hidden(alone).where((h) => h), hasLength(3));
    // Under the cube, and behind all of it.
    c.add(
      FixedRadiusSphere(
        id: 's',
        centre: point('o', 0, 0, -1e6 - 1),
        radius: 1e6,
      ),
    );
    final beside = hidersOf(c.objects, view, _size);
    expect(beside.all, hasLength(alone.all.length + 1));
    expect(hidden(beside), hidden(alone));
    // At the scale of what is looked at, and not of the sphere.
    expect(beside.margin, lessThan(1e-4));
    expect(beside.margin, greaterThanOrEqualTo(alone.margin));
    expect(beside.margin, greaterThan(hiddenDepthFloor));
  });

  test('the ink of a large sphere is on its rim, and its region has the '
      'depth of its surface', () {
    final s = FixedRadiusSphere(
      id: 's',
      centre: point('o', 0, 0, -1e6),
      radius: 1e6,
    );
    c.add(s);
    // The top of the sphere in the middle of the canvas, seen from the
    // side: the rim runs across.
    final view = CanvasViewport(
      CanvasViewport.pinning(
        world: Vec2.zero,
        focal: _size.center(Offset.zero),
        scale: 1,
        rotation: 0,
        tilt: math.pi / 2,
      ),
    );
    final outline = sphereOutline(view, s.shape! as SphereShape);
    expect(outline.radius, greaterThan(largeRadiusThreshold));
    final ink = screenInkOf(c.objects, view, _size, s);
    expect(ink.segments.length, inInclusiveRange(2, 200));
    for (final (from, to) in ink.segments) {
      final middle = (from + to) / 2;
      expect(
        (middle - outline.centre).distance,
        closeTo(outline.radius, 2 * maxSagitta),
      );
    }
    final xs = [
      for (final (from, to) in ink.segments) ...[from.dx, to.dx],
    ];
    expect(xs.reduce(math.min), lessThan(0));
    expect(xs.reduce(math.max), greaterThan(_size.width));
    expect(ink.fill, isNotNull);
    final under = _size.center(const Offset(0, 100));
    expect(
      ink.fillDepth!(under),
      closeTo(sphereDepthUnder(view, s.shape! as SphereShape, under), 1e-9),
    );
  });

  group('the hidden plane of two spheres', () {
    _Recorder paint({String? active, bool grid = false}) {
      final construction = buildMoreSpheres();
      final recorder = _Recorder();
      GeometryPainter(
        construction: construction,
        viewport: CanvasViewport(
          fittedViewport(
            construction.objects,
            _size,
            rotation: -0.5,
            tilt: math.pi / 3,
          )!,
        ),
        revision: 0,
        defaultColor: const Color(0xFF1565C0),
        selectionColor: _selection,
        activePlaneId: active,
        showGrid: grid,
      ).paint(recorder, _size);
      return recorder;
    }

    test('is drawn with its outline, its tint and its grid while it is the '
        'active one, and not otherwise', () {
      final without = paint();
      final active = paint(active: 'shared');
      expect(without.selectionStrokes, 0);
      expect(active.selectionStrokes, 1);
      expect(active.fillAlphas.length, without.fillAlphas.length + 1);
      expect(
        paint(active: 'shared', grid: true).lines,
        greaterThan(paint(grid: true).lines),
      );
    });

    test('is as clear as a plane that is not hidden', () {
      final hidden = paint(active: 'shared').fillAlphas;
      final construction = buildMoreSpheres();
      final plane = construction.byId('shared')! as GeoPlane;
      expect(plane.attributes, const ObjectAttributes(visible: false));
      expect(hidden, contains(closeTo(patchFillAlpha, 1e-3)));
    });
  });

  test('a very flat figure still paints', () {
    nearlyFlat(1e-9);
    final view = CanvasViewport(
      fittedViewport(c.objects, _size, rotation: -0.5, tilt: math.pi / 3)!,
    );
    final recorder = PictureRecorder();
    GeometryPainter(
      construction: c,
      viewport: view,
      revision: 0,
      defaultColor: const Color(0xFF1565C0),
      selectionColor: _selection,
    ).paint(Canvas(recorder), _size);
    recorder.endRecording().dispose();
    expect(view.spaceToScreen(const Vec3(0.5, 0.5, 0)).isFinite, isTrue);
  });
}
