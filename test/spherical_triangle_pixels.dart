import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/great_circle_plane.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/spherical_triangle.dart';
import 'package:regula/domain/construction/style_traits.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/hiders.dart';

/// What a triangle on a sphere paints, against the region it is (intent
/// 031): the part that faces the viewer at its fill, the part round the
/// back fainter, both over the sphere's own tint, and nothing outside
/// the triangle, right up to the sphere's outline. Run by the VM suite
/// and by the browser gate: a fill is the rasterizer's.
void sphericalTrianglePixelTests() {
  const size = Size(400, 300);
  const centre = Offset(200, 150);
  const scale = 1.2;
  const radius = 100.0;
  const fill = 0.25;
  const hidden = ObjectAttributes(visible: false);

  // name: the three corners, as directions from the centre.
  final cases = <String, List<Vec3>>{
    'wholly in front': [
      const Vec3(0.3, -0.9, 0.5),
      const Vec3(0.8, -0.5, 0.2),
      const Vec3(0.5, -0.6, 0.9),
    ],
    'wholly round the back': [
      const Vec3(-0.3, 0.9, -0.5),
      const Vec3(-0.8, 0.5, -0.2),
      const Vec3(-0.5, 0.6, -0.9),
    ],
    'reaching round the outline': [
      const Vec3(-0.14, -0.96, 0.67),
      const Vec3(0.74, -0.28, 0.93),
      const Vec3(-0.9, 0.5, 0.6),
    ],
    'mostly round the back': [
      const Vec3(0.14, 0.96, -0.67),
      const Vec3(-0.74, 0.28, -0.93),
      const Vec3(0.9, -0.5, -0.6),
    ],
    'nearly half the sphere': [
      const Vec3(1, 0, 0.12),
      const Vec3(-0.5, 0.87, 0.12),
      const Vec3(-0.5, -0.87, 0.12),
    ],
  };

  for (final MapEntry(key: name, value: corners) in cases.entries) {
    for (final rotation in [-math.pi / 6, 2.0]) {
      test('$name, turned ${rotation.toStringAsFixed(2)}', () async {
        final o = FreePoint(
          id: 'o',
          position: const Vec2(3, 4),
          height: 5,
          attributes: hidden,
        );
        final r = FreePoint(
          id: 'r',
          position: const Vec2(3 + radius, 4),
          height: 5,
          attributes: hidden,
        );
        final ball = Sphere(id: 's', centre: o, through: r);
        final construction = Construction()
          ..add(o)
          ..add(r)
          ..add(ball);
        final points = [
          for (final (i, towards) in corners.indexed)
            PointOnSphere.near(
              id: 'p$i',
              sphere: ball,
              position: const Vec3(3, 4, 5) + towards,
            )..attributes = hidden,
        ];
        points.forEach(construction.add);
        final sides = <GreatCircleArc>[];
        for (var i = 0; i < 3; i++) {
          final plane = GreatCirclePlane(
            id: 'pl$i',
            sphere: ball,
            start: points[i],
            end: points[(i + 1) % 3],
          );
          final arc = GreatCircleArc(
            id: 'a$i',
            plane: plane,
            attributes: hidden,
          );
          construction
            ..add(plane)
            ..add(arc);
          sides.add(arc);
        }
        final triangle = SphericalTriangle(
          id: 't',
          sides: sides,
          attributes: const ObjectAttributes(
            fillAlpha: fill,
            labelVisible: false,
          ),
        );
        construction.add(triangle);
        final kernel = triangle.triangle!;

        final viewport = CanvasViewport(
          CanvasViewport.pinning(
            world: const Vec2(3, 4),
            worldZ: 5,
            focal: centre,
            scale: scale,
            rotation: rotation,
            tilt: math.pi / 3,
          ),
        );
        final middle = const Vec3(3, 4, 5);
        expect(
          (viewport.spaceToScreen(middle) - centre).distance,
          lessThan(1e-6),
        );

        // The screen as two directions of space square to the view.
        final view = viewport.towardsViewer;
        final e1 = view.cross(Vec3.unitZ).normalizedOrNull!;
        final e2 = view.cross(e1);
        final s1 = viewport.spaceToScreen(middle + e1) - centre;
        final s2 = viewport.spaceToScreen(middle + e2) - centre;
        final det = s1.dx * s2.dy - s1.dy * s2.dx;

        /// 0 outside the triangle, 1 in its near part, 2 in its far
        /// part, 3 in both, at a place of the canvas inside the disc.
        int regionAt(Offset p) {
          final d = p - centre;
          final u = (d.dx * s2.dy - d.dy * s2.dx) / det;
          final v = (s1.dx * d.dy - s1.dy * d.dx) / det;
          final across = e1 * u + e2 * v;
          final rise = math.sqrt(
            math.max(0, radius * radius - across.normSquared),
          );
          return (kernel.contains(across + view * rise) ? 1 : 0) +
              (kernel.contains(across - view * rise) ? 2 : 0);
        }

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
        int alpha(int x, int y) => data.getUint8((y * 400 + x) * 4 + 3);

        // A corner is a tip finer than a pixel: the pixels round it are
        // partly covered from every side.
        final tips = [
          for (final point in points)
            viewport.spaceToScreen(point.spacePosition!),
        ];
        final seen = [0, 0, 0, 0];
        var byTheOutline = 0;
        final wrong = <String>[];
        for (var y = 0; y < 300; y++) {
          for (var x = 0; x < 400; x++) {
            final p = Offset(x + 0.5, y + 0.5);
            final depth = radius * scale - (p - centre).distance;
            // Off the outline's own stroke.
            if (depth.abs() < 3) {
              continue;
            }
            if (depth < 0) {
              if (alpha(x, y) != 0) {
                wrong.add('($x, $y) outside the sphere is ${alpha(x, y)}');
              }
              continue;
            }
            // Off the equator the sphere is drawn with (intent 035): an
            // ellipse about the centre, flattened by the tilt.
            final level = Offset(
              p.dx - centre.dx,
              (p.dy - centre.dy) / math.cos(math.pi / 3),
            );
            if ((level.distance - radius * scale).abs() < 6) {
              continue;
            }
            // Off the edges of the region: the same answer all round.
            final region = regionAt(p);
            if (tips.any((tip) => (tip - p).distance < 5) ||
                [
                  const Offset(2, 0),
                  const Offset(-2, 0),
                  const Offset(0, 2),
                  const Offset(0, -2),
                ].any((step) => regionAt(p + step) != region)) {
              continue;
            }
            seen[region]++;
            if (depth < 7 && region != 0) {
              byTheOutline++;
            }
            final clear =
                (1 - roundSolidAlpha) *
                (region & 2 != 0 ? 1 - fill * farSideAlpha : 1) *
                (region & 1 != 0 ? 1 - fill : 1);
            final expected = (255 * (1 - clear)).round();
            if ((alpha(x, y) - expected).abs() > 3) {
              wrong.add(
                '($x, $y), region $region, ${depth.toStringAsFixed(1)} '
                'in, is ${alpha(x, y)} for $expected',
              );
            }
          }
        }
        expect(
          wrong,
          isEmpty,
          reason:
              '${wrong.length} wrong: ${wrong.take(8).join('; ')} … '
              '${wrong.reversed.take(4).join('; ')}',
        );
        expect(seen[0], greaterThan(500));
        // What this view sees of it: all three corners in front, all
        // three round the back, or the outline between them.
        final facing = [
          for (final corner in kernel.corners)
            if (corner.dot(view) > 0) corner,
        ].length;
        if (rotation < 0) {
          expect(
            facing,
            name.contains('front')
                ? 3
                : name.contains('wholly round')
                ? 0
                : inInclusiveRange(1, 2),
          );
        }
        if (facing == 3) {
          expect(seen[1], greaterThan(300), reason: '$seen');
          expect(seen[2] + seen[3], 0);
        } else if (facing == 0) {
          expect(seen[2], greaterThan(300), reason: '$seen');
          expect(seen[1] + seen[3], 0);
        } else {
          // Where the region goes round the outline the two parts are
          // over each other on the screen, and the tint is both; that
          // may be a band too thin to be counted here.
          expect(
            seen[1] + seen[2] + seen[3],
            greaterThan(300),
            reason: '$seen',
          );
        }
        // The tint reaches the outline.
        if (name.contains('half')) {
          expect(byTheOutline, greaterThan(100), reason: '$seen');
          expect(seen[3], greaterThan(300), reason: '$seen');
        }
      });
    }
  }
}
