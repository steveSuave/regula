import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';

/// What a section of a cone or a cylinder paints (intent 015), against
/// the solid itself: its fill is the points of the plane that are in the
/// solid, and its far edge is broken into dashes where its near one is
/// whole. Run by the VM suite and by the browser gate.
void roundSectionPixelTests() {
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

  /// A cone or cylinder of radius 80 and height 140, its section by the
  /// plane through (x, 0, z) at [slope], and a camera on it.
  (Construction, RoundSection, CanvasViewport) figure(
    bool cone,
    double x,
    double z,
    double slope, {
    required ObjectAttributes solidStyle,
    required ObjectAttributes style,
  }) {
    const hidden = ObjectAttributes(visible: false);
    FreePoint at(String id, double x, double y, double h) =>
        FreePoint(id: id, position: Vec2(x, y), height: h, attributes: hidden);
    final o = at('o', 0, 0, 0);
    final r = at('r', 80, 0, 0);
    final a = at('a', 0, 0, 140);
    final base = CircleCenterPoint(
      id: 'b',
      center: o,
      onCircle: r,
      attributes: hidden,
    );
    final solid = cone
        ? Cone(id: 'k', base: base, apex: a, attributes: solidStyle)
        : Cylinder(id: 'k', base: base, top: a, attributes: solidStyle);
    final p = [
      at('p0', x, 0, z),
      at('p1', x, 10, z),
      at('p2', x + 100, 0, z + 100 * slope),
    ];
    final plane = ThreePointPlane(
      id: 'pl',
      point1: p[0],
      point2: p[1],
      point3: p[2],
      attributes: hidden,
    );
    final section = RoundSection(
      id: 's',
      solid: solid,
      plane: plane,
      attributes: style,
    );
    final c = Construction();
    for (final object in <GeoObject>[
      o,
      r,
      a,
      base,
      solid,
      ...p,
      plane,
      section,
    ]) {
      c.add(object);
    }
    final probe = CanvasViewport(
      const ViewportState(tilt: math.pi / 3, rotation: -0.6),
    );
    final viewport = CanvasViewport(
      probe.pannedByScreen(
        size.center(Offset.zero) - probe.spaceToScreen(const Vec3(0, 0, 60)),
      ),
    );
    return (c, section, viewport);
  }

  for (final (name, cone, x, z, slope) in const [
    ('an ellipse on a cylinder', false, 0.0, 70.0, 0.4),
    ('a cylinder cut by both its ends', false, 0.0, 70.0, 3.0),
    ('a parabola', true, -20.0, 40.0, 1.75),
    ('a hyperbola', true, 15.0, 0.0, 40.0),
  ]) {
    test('$name: the fill is the part of the plane in the solid', () async {
      final (c, section, viewport) = figure(
        cone,
        x,
        z,
        slope,
        solidStyle: const ObjectAttributes(visible: false),
        style: const ObjectAttributes(fillAlpha: 0.5),
      );
      final data = await paint(c, viewport);
      final frame = section.sheet.frame!;
      final solid = section.solid.shape!;
      final edges = [
        for (final p in section.cut!.outline(0.1))
          viewport.spaceToScreen(frame.lift(p)),
      ];
      double off(Offset p) {
        var best = double.infinity;
        for (var i = 0; i < edges.length; i++) {
          final a = edges[i];
          final ab = edges[(i + 1) % edges.length] - a;
          final t = ab.distanceSquared == 0
              ? 0.0
              : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / ab.distanceSquared)
                    .clamp(0.0, 1.0);
          best = math.min(best, (p - a - ab * t).distance);
        }
        return best;
      }

      var filled = 0;
      var empty = 0;
      for (var y = 3; y < height; y += 6) {
        for (var x = 3; x < width; x += 6) {
          final pixel = Offset(x + 0.5, y + 0.5);
          // The outline itself, and its antialiasing, say nothing.
          if (off(pixel) < 4) continue;
          final on = frame.lift(viewport.pickPlane(pixel, frame)!);
          final inside = solid.contains(on);
          inside ? filled++ : empty++;
          expect(
            data.getUint8((y * width + x) * 4 + 3) > 0,
            inside,
            reason: 'at ($x, $y)',
          );
        }
      }
      expect(empty, greaterThan(0));
      expect(filled, greaterThan(20));
    });
  }

  test('the far edge is dashed behind the solid and the near one is '
      'whole', () async {
    final (c, section, viewport) = figure(
      false,
      0,
      70,
      0.4,
      solidStyle: const ObjectAttributes(fillAlpha: 0),
      style: const ObjectAttributes(strokeWidth: 3),
    );
    final data = await paint(c, viewport);
    final frame = section.sheet.frame!;
    final view = viewport.towardsViewer;
    var nearGaps = 0;
    var near = 0;
    var farGaps = 0;
    var far = 0;
    for (final p in section.cut!.arcs.single.polyline(0.001)) {
      final at = frame.lift(p);
      // An upright cylinder about the z axis: its side faces outward.
      final facing = (at.x * view.x + at.y * view.y) / 80;
      if (facing.abs() < 0.2) continue;
      final s = viewport.spaceToScreen(at);
      final alpha = data.getUint8(
        (s.dy.floor() * width + s.dx.floor()) * 4 + 3,
      );
      if (facing > 0) {
        near++;
        if (alpha < 128) nearGaps++;
      } else {
        far++;
        if (alpha == 0) farGaps++;
      }
    }
    expect(near, greaterThan(50));
    expect(far, greaterThan(50));
    expect(nearGaps, 0);
    expect(farGaps, greaterThan(far ~/ 5));
    expect(farGaps, lessThan(far * 4 ~/ 5));
  });
}
