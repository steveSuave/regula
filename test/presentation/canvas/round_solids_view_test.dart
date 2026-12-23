// Intent 004, milestone 5: a round solid as the screen sees it — its
// outline, the region inside it, and what a tap and Fit make of it.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/round_outline.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

const _size = Size(800, 600);

CanvasViewport _camera({
  double tilt = 0,
  double rotation = 0,
  double scale = 1,
}) => CanvasViewport(
  ViewportState(
    pan: const Vec2(-400, 300),
    tilt: tilt,
    rotation: rotation,
    scale: scale,
  ),
);

/// Filled and stroked paths as the painter hands them over.
class _PathRecorder implements Canvas {
  final List<({Rect bounds, double alpha})> fills = [];
  final List<({Rect bounds, double width})> strokes = [];

  @override
  void drawPath(Path path, Paint paint) {
    if (paint.style == PaintingStyle.fill) {
      fills.add((bounds: path.getBounds(), alpha: paint.color.a));
    } else {
      strokes.add((bounds: path.getBounds(), width: paint.strokeWidth));
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  const oblique = math.pi / 3;
  late Construction c;
  late Sphere sphere;

  setUp(() {
    c = Construction();
    // Radius 50 about (100, -80, 40).
    final centre = FreePoint(
      id: 'o',
      position: const Vec2(100, -80),
      height: 40,
    );
    final through = FreePoint(
      id: 'r',
      position: const Vec2(130, -80),
      height: 80,
    );
    c
      ..add(centre)
      ..add(through);
    sphere = Sphere(id: 's', centre: centre, through: through);
    c.add(sphere);
  });

  group('a sphere\'s outline', () {
    test('is a circle about its centre\'s image, of its own radius at the '
        'camera\'s scale, at every tilt and turn', () {
      for (final (tilt, rotation, scale) in [
        (0.0, 0.0, 1.0),
        (oblique, 0.0, 1.0),
        (oblique, -0.6, 2.5),
        (math.pi / 2, 1.1, 0.4),
        (2.2, 0.3, 1.0),
      ]) {
        final camera = _camera(tilt: tilt, rotation: rotation, scale: scale);
        final outline = sphereOutline(camera, sphere.shape! as SphereShape);
        expect(outline.centre, camera.spaceToScreen(const Vec3(100, -80, 40)));
        expect(outline.radius, closeTo(50 * scale, 1e-9));
        expect(outline.depth, camera.depthOf(const Vec3(100, -80, 40)));
        final ink = screenInkOf(c.objects, camera, _size, sphere);
        expect(ink.segments, isNotEmpty);
        for (final (from, to) in ink.segments) {
          expect((from - outline.centre).distance, closeTo(50 * scale, 1e-6));
          expect((to - outline.centre).distance, closeTo(50 * scale, 1e-6));
        }
        // Closed: the last chord ends where the first begins.
        expect(ink.segments.last.$2, ink.segments.first.$1);
        expect(ink.segmentDepths, hasLength(ink.segments.length));
      }
    });

    test('the near surface under a pointer: a radius nearer than the '
        'centre at the middle, level with it at the rim', () {
      final camera = _camera(tilt: oblique, rotation: 0.4);
      final shape = sphere.shape! as SphereShape;
      final outline = sphereOutline(camera, shape);
      expect(
        sphereDepthUnder(camera, shape, outline.centre),
        closeTo(outline.depth + 50, 1e-9),
      );
      expect(
        sphereDepthUnder(camera, shape, outline.centre + const Offset(30, 0)),
        closeTo(outline.depth + 40, 1e-9),
      );
      expect(
        sphereDepthUnder(camera, shape, outline.centre + const Offset(0, 50)),
        closeTo(outline.depth, 1e-6),
      );
      expect(
        sphereDepthUnder(camera, shape, outline.centre + const Offset(90, 0)),
        outline.depth,
      );
    });
  });

  test('a sphere\'s name hangs from its surface, clear of its centre\'s', () {
    final anchor = spaceLabelAnchor(sphere)!;
    expect(anchor.distanceTo(const Vec3(100, -80, 40)), closeTo(50, 1e-9));
    expect(anchor.z, greaterThan(40));
  });

  group('a tap', () {
    final camera = _camera(tilt: oblique);
    late Offset middle;

    setUp(() => middle = camera.spaceToScreen(const Vec3(100, -80, 40)));

    List<String> hitsAt(Offset pointer) => [
      for (final hit in const SpaceHitTester().hitTestAll(
        c.objects,
        camera,
        _size,
        pointer,
        8,
      ))
        hit.id,
    ];

    test('inside the outline and off every stroke takes the sphere', () {
      expect(hitsAt(middle + const Offset(20, 20)), ['s']);
    });

    test('just outside the outline still takes it, by its stroke, and '
        'farther out takes nothing', () {
      expect(hitsAt(middle + const Offset(54, 0)), ['s']);
      expect(hitsAt(middle + const Offset(70, 0)), isEmpty);
    });

    test('on a point seen through it takes the point first', () {
      expect(hitsAt(middle).first, 'o');
      expect(hitsAt(middle), contains('s'));
    });

    test('a hidden sphere is not there to tap', () {
      c.setAttributes('s', sphere.attributes.copyWith(visible: false));
      expect(hitsAt(middle + const Offset(20, 20)), isEmpty);
    });
  });

  group('Fit', () {
    test('frames the whole sphere, not its two points', () {
      for (final (tilt, rotation) in [
        (oblique, 0.0),
        (oblique, -math.pi / 6),
        (math.pi / 2, 0.8),
        (0.0, 0.0),
      ]) {
        final state = fittedViewport(
          c.objects,
          _size,
          rotation: rotation,
          tilt: tilt,
        )!;
        final camera = CanvasViewport(state);
        final outline = sphereOutline(camera, sphere.shape! as SphereShape);
        final disc = Rect.fromCircle(
          center: outline.centre,
          radius: outline.radius,
        );
        final frame = (Offset.zero & _size).deflate(fitMarginPx);
        expect(disc.left, greaterThanOrEqualTo(frame.left - 1e-6));
        expect(disc.right, lessThanOrEqualTo(frame.right + 1e-6));
        expect(disc.top, greaterThanOrEqualTo(frame.top - 1e-6));
        expect(disc.bottom, lessThanOrEqualTo(frame.bottom + 1e-6));
        // A sphere alone fills the shorter side.
        expect(disc.height, closeTo(frame.height, 1e-6));
      }
    });

    test('a hidden sphere frames nothing of its own', () {
      c.setAttributes('s', sphere.attributes.copyWith(visible: false));
      expect(visibleBalls(c.objects), isEmpty);
    });

    test('the orbit turns about a figure that holds the whole sphere', () {
      // The points alone would centre at height 60; the ball runs from
      // −10 to 90.
      expect(figureCentre(c.objects)!.z, closeTo(40, 1e-9));
    });
  });

  group('the painter', () {
    _PathRecorder paint(
      CanvasViewport viewport, {
      Set<String> selected = const {},
    }) {
      final recorder = _PathRecorder();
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

    test('fills the region inside the outline, translucent, and strokes '
        'the outline once', () {
      final camera = _camera(tilt: oblique);
      final outline = sphereOutline(camera, sphere.shape! as SphereShape);
      final disc = Rect.fromCircle(
        center: outline.centre,
        radius: outline.radius,
      );
      bool isDisc(Rect bounds) =>
          (bounds.left - disc.left).abs() < 1e-3 &&
          (bounds.top - disc.top).abs() < 1e-3 &&
          (bounds.right - disc.right).abs() < 1e-3 &&
          (bounds.bottom - disc.bottom).abs() < 1e-3;
      final recorder = paint(camera);
      final fills = recorder.fills.where((f) => isDisc(f.bounds)).toList();
      expect(fills, hasLength(1));
      expect(fills.single.alpha, lessThan(0.5));
      expect(fills.single.alpha, greaterThan(0));
      expect(recorder.strokes.where((s) => isDisc(s.bounds)), hasLength(1));
    });

    test('draws it in the plan view too', () {
      final recorder = paint(_camera());
      expect(recorder.fills, isNotEmpty);
      expect(recorder.strokes, isNotEmpty);
    });

    test('an undefined sphere draws nothing', () {
      c.setFreePointHeight('r', 40);
      c.moveFreePoint('r', const Vec2(100, -80));
      expect(sphere.isDefined, isFalse);
      final recorder = paint(_camera(tilt: oblique));
      expect(recorder.fills, isEmpty);
      expect(recorder.strokes, isEmpty);
    });
  });
}
