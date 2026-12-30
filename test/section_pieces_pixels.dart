import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';

import 'kitchen_sink.dart';

/// What a section in two pieces paints (intent 020, stage C): both
/// pieces filled and outlined, and nothing between them. Run by the VM
/// suite and by the browser gate, since it rests on the rasterizer's
/// fill of a path with two contours.
void sectionPiecesPixelTests() {
  const width = 400;
  const height = 300;
  const size = Size(400, 300);

  Future<ByteData> paint(Construction c, CanvasViewport viewport) async {
    final recorder = PictureRecorder();
    GeometryPainter(
      construction: c,
      viewport: viewport,
      revision: 0,
      defaultColor: const Color(0xFF1565C0),
      selectionColor: const Color(0xFFB26A00),
    ).paint(Canvas(recorder), size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    final data = (await image.toByteData())!;
    picture.dispose();
    image.dispose();
    return data;
  }

  /// The U prism's section alone, everything else hidden, under a camera
  /// that looks at it from in front and above.
  (Construction, SectionPolygon, CanvasViewport) figure(
    ObjectAttributes style,
  ) {
    final c = buildUPrismSection();
    for (final object in c.objects) {
      object.attributes = object.attributes.copyWith(visible: false);
    }
    final section = c.byId('pieces')! as SectionPolygon..attributes = style;
    final probe = CanvasViewport(
      const ViewportState(tilt: math.pi / 3, rotation: 0.4),
    );
    final viewport = CanvasViewport(
      probe.pannedByScreen(
        size.center(Offset.zero) - probe.spaceToScreen(const Vec3(90, 110, 45)),
      ),
    );
    return (c, section, viewport);
  }

  int alphaAt(ByteData data, Offset p) =>
      data.getUint8((p.dy.round() * width + p.dx.round()) * 4 + 3);

  test('a section in two pieces fills both, and not the gap between '
      'them', () async {
    final (c, section, viewport) = figure(
      const ObjectAttributes(fillAlpha: 0.5),
    );
    final data = await paint(c, viewport);
    final frame = section.sheet.frame!;
    Offset onScreen(Vec2 p) => viewport.spaceToScreen(frame.lift(p));
    final loops = section.polygonLoops;
    expect(loops, hasLength(2));
    final middles = [
      for (final loop in loops)
        loop.reduce((a, b) => a + b) / loop.length.toDouble(),
    ];
    for (final middle in middles) {
      expect(alphaAt(data, onScreen(middle)), greaterThan(60));
    }
    // Halfway between the two pieces is the notch: no ink at all.
    final gap = (middles[0] + middles[1]) / 2;
    for (final step in const [Offset.zero, Offset(4, 0), Offset(0, 4)]) {
      expect(alphaAt(data, onScreen(gap) + step), 0);
    }
    // And each piece is filled all over: a grid of its inside.
    for (final loop in loops) {
      final middle = loop.reduce((a, b) => a + b) / loop.length.toDouble();
      for (final corner in loop) {
        final inside = middle + (corner - middle) * 0.8;
        expect(alphaAt(data, onScreen(inside)), greaterThan(60));
      }
    }
  });

  test('with no fill, each piece is outlined all the way round', () async {
    final (c, section, viewport) = figure(const ObjectAttributes());
    final data = await paint(c, viewport);
    final frame = section.sheet.frame!;
    for (final loop in section.polygonLoops) {
      for (var i = 0; i < loop.length; i++) {
        final on = loop[i].lerp(loop[(i + 1) % loop.length], 0.5);
        expect(
          alphaAt(data, viewport.spaceToScreen(frame.lift(on))),
          greaterThan(100),
          reason: 'side $i',
        );
      }
      final middle = loop.reduce((a, b) => a + b) / loop.length.toDouble();
      expect(alphaAt(data, viewport.spaceToScreen(frame.lift(middle))), 0);
    }
  });
}
