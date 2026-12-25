import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_segment.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';

/// What a circle segment paints, against the definition of one: the points
/// of the disc on `via`'s side of the chord. Run by the VM suite and by
/// the browser gate, closing an arc's path being the renderer's own work.
void circleSegmentPixelTests() {
  const size = Size(400, 300);
  const middle = Offset(200, 150);

  // Radii on both sides of `largeRadiusThreshold`, each cut by a chord
  // through the view: the smaller piece, the larger, one with the rim out
  // of sight, and one a pixel thin.
  final cases = <String, (Vec2, double, double, double, double)>{
    // name: (centre, radius, start angle, via angle, end angle)
    'small radius, smaller piece': (Vec2.zero, 100, 0.2, 1, 1.9),
    'small radius, larger piece': (Vec2.zero, 100, 0.2, 4, 1.9),
    'clockwise': (Vec2.zero, 100, 1.9, 1, 0.2),
    'large radius, smaller piece': (
      const Vec2(0, -5000),
      5000,
      math.pi / 2 - 0.25,
      math.pi / 2,
      math.pi / 2 + 0.2,
    ),
    'large radius, larger piece': (
      const Vec2(0, -5000),
      5000,
      math.pi / 2 - 0.02,
      -math.pi / 2,
      math.pi / 2 + 0.01,
    ),
    'the view deep in the disc, cut by the chord': (
      Vec2.zero,
      5000,
      0.1,
      1,
      math.pi + 0.1,
    ),
    'the arc under a pixel over its chord': (
      const Vec2(0, -40000),
      40000,
      math.pi / 2 - 0.003,
      math.pi / 2,
      math.pi / 2 + 0.003,
    ),
  };

  for (final MapEntry(key: name, value: (centre, radius, s, v, e))
      in cases.entries) {
    for (final turn in [0.0, 0.7]) {
      test('$name, view turned $turn', () async {
        Vec2 at(double t) => centre + Vec2(math.cos(t), math.sin(t)) * radius;
        const hidden = ObjectAttributes(visible: false);
        final start = FreePoint(id: 's', position: at(s), attributes: hidden);
        final via = FreePoint(id: 'v', position: at(v), attributes: hidden);
        final end = FreePoint(id: 'e', position: at(e), attributes: hidden);
        final construction = Construction()
          ..add(start)
          ..add(via)
          ..add(end)
          ..add(
            CircleSegment(
              id: 'k',
              start: start,
              via: via,
              end: end,
              attributes: const ObjectAttributes(fillAlpha: 0.5),
            ),
          );
        // World origin in the middle of the canvas.
        final turned = CanvasViewport(ViewportState(rotation: turn));
        final viewport = CanvasViewport(
          ViewportState(rotation: turn, pan: turned.screenToWorld(-middle)),
        );
        expect(
          (viewport.worldToScreen(Vec2.zero) - middle).distance < 1e-6,
          isTrue,
        );

        final recorder = PictureRecorder();
        GeometryPainter(
          construction: construction,
          viewport: viewport,
          revision: 0,
          defaultColor: const Color(0xFF1565C0),
          selectionColor: const Color(0xFFB26A00),
        ).paint(Canvas(recorder), size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(400, 300);
        final data = (await image.toByteData())!;
        picture.dispose();
        image.dispose();

        final a = start.position!;
        final along = end.position! - a;
        double side(Vec2 p) =>
            (along.x * (p.y - a.y) - along.y * (p.x - a.x)) / along.norm;
        final viaSide = side(via.position!).sign;
        var filled = 0;
        var empty = 0;
        for (var y = 5; y < 300; y += 10) {
          for (var x = 5; x < 400; x += 10) {
            final world = viewport.screenToWorld(Offset(x + 0.5, y + 0.5));
            final depth = radius - (world - centre).norm;
            final over = side(world) * viaSide;
            // The outline itself, and its antialiasing, say nothing.
            if (depth.abs() < 4 || over.abs() < 4) continue;
            final inside = depth > 0 && over > 0;
            inside ? filled++ : empty++;
            expect(
              data.getUint8((y * 400 + x) * 4 + 3) > 0,
              inside,
              reason: 'at ($x, $y)',
            );
          }
        }
        expect(empty, greaterThan(0));
        if (!name.contains('under a pixel')) {
          expect(filled, greaterThan(0));
        }
      });
    }
  }
}
