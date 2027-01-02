import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';

/// What a sphere paints on both sides of `largeRadiusThreshold`, against
/// the disc it is seen as (intent 019). Run by the VM suite and by the
/// browser gate: a very large oval is what a renderer drops in silence.
void largeSpherePixelTests() {
  const size = Size(400, 300);

  // name: (radius in pixels, where the centre is on the canvas)
  final cases = <String, (double, Offset)>{
    'an oval': (100, const Offset(200, 150)),
    'just past the threshold': (2100, const Offset(200, 150 + 2100)),
    'large, the rim upright': (5000, const Offset(200 - 5000, 150)),
    'a million, the rim aslant': (
      1e6,
      Offset(200 + 1e6 * math.cos(0.7), 150 + 1e6 * math.sin(0.7)),
    ),
    'the canvas deep in the disc': (5000, const Offset(300, 100)),
    'out of sight': (5000, const Offset(200, 6000)),
  };

  for (final MapEntry(key: name, value: (radius, centre)) in cases.entries) {
    for (final selected in [false, true]) {
      test('$name${selected ? ', selected' : ''}', () async {
        const scale = 2.0;
        final o = FreePoint(
          id: 'o',
          position: const Vec2(3, 4),
          height: 5,
          attributes: const ObjectAttributes(visible: false),
        );
        final construction = Construction()
          ..add(o)
          ..add(
            FixedRadiusSphere(
              id: 's',
              centre: o,
              radius: radius / scale,
              attributes: const ObjectAttributes(fillAlpha: 0.3),
            ),
          );
        final viewport = CanvasViewport(
          CanvasViewport.pinning(
            world: const Vec2(3, 4),
            worldZ: 5,
            focal: centre,
            scale: scale,
            rotation: -0.5,
            tilt: math.pi / 3,
          ),
        );
        expect(
          (viewport.spaceToScreen(o.spacePosition!) - centre).distance,
          lessThan(1e-6),
        );

        final recorder = PictureRecorder();
        GeometryPainter(
          construction: construction,
          viewport: viewport,
          revision: 0,
          defaultColor: const Color(0xFF1565C0),
          selectionColor: const Color(0xFFB26A00),
          selectedIds: {if (selected) 's'},
        ).paint(Canvas(recorder), size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(400, 300);
        final data = (await image.toByteData())!;
        picture.dispose();
        image.dispose();
        int alpha(int x, int y) => data.getUint8((y * 400 + x) * 4 + 3);

        // To the canvas's own edge: a region closed along it must not be
        // stroked there.
        var rim = 0;
        final wrong = <String>[];
        for (var y = 0; y < 300; y += 1) {
          for (var x = 0; x < 400; x += (y % 10 == 0 ? 1 : 57)) {
            final depth = radius - (Offset(x + 0.5, y + 0.5) - centre).distance;
            if (depth.abs() < 0.3) {
              rim++;
              if (alpha(x, y) <= 150) {
                wrong.add('rim ($x, $y) is ${alpha(x, y)}');
              }
            } else if (radius <= 2048 &&
                (Offset(
                              x + 0.5 - centre.dx,
                              (y + 0.5 - centre.dy) / math.cos(math.pi / 3),
                            ).distance -
                            radius)
                        .abs() <
                    6) {
              // The equator a sphere is drawn with (intent 035), when
              // it is small enough to be walked: an ellipse about the
              // centre, flattened by the tilt. Not the tint's.
            } else if (depth.abs() > 12) {
              // The tint is one even one, 0.3 of 255.
              final tint = depth > 0 ? 76 : 0;
              if ((alpha(x, y) - tint).abs() > (depth > 0 ? 3 : 0)) {
                wrong.add(
                  '($x, $y), ${depth.toStringAsFixed(1)} deep, is '
                  '${alpha(x, y)}',
                );
              }
            }
          }
        }
        // How many and where, and not the first one alone: this has failed
        // on a renderer that is only on the build machine.
        expect(
          wrong,
          isEmpty,
          reason:
              '${wrong.length} wrong: ${wrong.take(8).join('; ')} … '
              '${wrong.reversed.take(4).join('; ')}',
        );
        expect(rim > 0, !name.contains('deep') && !name.contains('sight'));
      });
    }
  }
}
