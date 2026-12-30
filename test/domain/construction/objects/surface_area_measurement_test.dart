// Intent 017, stage B: the surface area of a solid, whole and lateral.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/set_surface_part_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/surface_area_measurement.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/absolute.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  var ids = 0;

  FreePoint point(String id, double x, double y, [double height = 0]) {
    final p = FreePoint(id: id, position: Vec2(x, y), height: height);
    c.add(p);
    return p;
  }

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  T built<T extends GeoSolid>(Tool tool, Vec2 from, Vec2 to) {
    tool.onInput(ToolInput(from, objects: c.objects));
    (tool.onInput(ToolInput(to, objects: c.objects)) as ToolCommitted).command
        .apply(c);
    return c.objects.whereType<T>().last;
  }

  /// The intent's pyramid: a square base of side 2, equilateral faces.
  Pyramid fixturePyramid() => added(
    Pyramid(
      id: 'py',
      base: [
        point('a', 0, 0),
        point('b', 2, 0),
        point('c', 2, 2),
        point('d', 0, 2),
      ],
      apex: point('o', 1, 1, math.sqrt2),
    ),
  );

  Cone cone(double r, double x, double y, double h) => added(
    Cone(
      id: 'cone',
      base: added(
        CircleCenterPoint(
          id: 'kc',
          center: point('ko', 0, 0),
          onCircle: point('kr', r, 0),
        ),
      ),
      apex: point('ka', x, y, h),
    ),
  );

  Cylinder cylinder(double r, double x, double y, double h) => added(
    Cylinder(
      id: 'cyl',
      base: added(
        CircleCenterPoint(
          id: 'yc',
          center: point('yo', 0, 0),
          onCircle: point('yr', r, 0),
        ),
      ),
      top: point('yt', x, y, h),
    ),
  );

  setUp(() {
    ids = 0;
    c = Construction();
  });

  group('GeoSolid.surfaceArea and lateralArea', () {
    test('the intent\'s pyramid: lateral 4√3, total 4 + 4√3', () {
      final pyramid = fixturePyramid();
      expect(pyramid.lateralArea, closeTo(4 * math.sqrt(3), 1e-12));
      expect(pyramid.surfaceArea, closeTo(4 + 4 * math.sqrt(3), 1e-12));
    });

    test('a cube of side a: 6a², and 4a² without its two ends', () {
      final cube = built<Prism>(
        CubeTool(newId: () => 'n${ids++}'),
        const Vec2(0.1, 0.2),
        const Vec2(2.37, 0.91),
      );
      final a = const Vec2(0.1, 0.2).distanceTo(const Vec2(2.37, 0.91));
      final a2 = a * a;
      expect(cube.surfaceArea, closeTo(6 * a2, 1e-11));
      expect(cube.lateralArea, closeTo(4 * a2, 1e-11));
    });

    test('a regular tetrahedron of edge a: √3a², and three faces of it', () {
      final solid = built<Pyramid>(
        RegularTetrahedronTool(newId: () => 'n${ids++}'),
        Vec2.zero,
        const Vec2(3, 0),
      );
      expect(solid.surfaceArea, closeTo(math.sqrt(3) * 9, 1e-11));
      expect(solid.lateralArea, closeTo(3 * math.sqrt(3) / 4 * 9, 1e-11));
    });

    test('a right cone of radius 3 and height 4: lateral 15π, total '
        '24π', () {
      final solid = cone(3, 0, 0, 4);
      expect(solid.lateralArea, closeTo(15 * math.pi, 1e-11));
      expect(solid.surfaceArea, closeTo(24 * math.pi, 1e-11));
    });

    test('a sphere of radius r: 4πr², all of it side', () {
      final solid = added(
        Sphere(id: 's', centre: point('o', 1, 2), through: point('r', 4, 6)),
      );
      expect(solid.surfaceArea, closeTo(100 * math.pi, 1e-11));
      expect(solid.lateralArea, solid.surfaceArea);
    });

    test('a right cylinder: lateral 2πrh, total 2πr(r + h)', () {
      final solid = cylinder(2, 0, 0, 5);
      expect(solid.lateralArea, closeTo(20 * math.pi, 1e-11));
      expect(solid.surfaceArea, closeTo(28 * math.pi, 1e-11));
    });

    test('an oblique cone and an oblique cylinder are read, and more '
        'than the right ones of their height', () {
      final leaning = cone(3, 2, 1, 4);
      expect(leaning.lateralArea, greaterThan(15 * math.pi));
      expect(
        leaning.surfaceArea,
        closeTo(leaning.lateralArea! + 9 * math.pi, 1e-11),
      );
      final sheared = cylinder(2, 3, -1, 5);
      expect(sheared.lateralArea, greaterThan(20 * math.pi));
      expect(
        sheared.surfaceArea,
        closeTo(sheared.lateralArea! + 8 * math.pi, 1e-11),
      );
      // Leaning the other way is the same solid in a mirror.
      c.moveFreePoint('ka', const Vec2(-2, -1));
      expect(leaning.lateralArea, closeTo(cone2(3, 4, math.sqrt(5)), 1e-7));
    });

    test('a prism\'s lateral area and its two ends are its surface', () {
      final cube = built<Prism>(
        CubeTool(newId: () => 'n${ids++}'),
        const Vec2(-1, 0.5),
        const Vec2(1.5, 2),
      );
      final ends = [
        for (final face in cube.endFaces)
          FaceAreaMeasurement(id: 'f$face', solid: cube, face: face).value!,
      ];
      expect(ends, hasLength(2));
      expect(
        cube.surfaceArea,
        closeTo(cube.lateralArea! + ends[0] + ends[1], 1e-11),
      );
    });

    test('are null while the solid is undefined, and come back', () {
      final pyramid = fixturePyramid();
      c.setFreePointHeight('a', 1);
      expect(pyramid.isDefined, isFalse);
      expect(pyramid.surfaceArea, isNull);
      expect(pyramid.lateralArea, isNull);
      c.setFreePointHeight('a', 0);
      expect(pyramid.surfaceArea, closeTo(4 + 4 * math.sqrt(3), 1e-12));
      final solid = cone(3, 0, 0, 4);
      c.moveFreePoint('kr', Vec2.zero);
      expect(solid.surfaceArea, isNull);
      expect(solid.lateralArea, isNull);
    });

    test('a flat solid has the area of what it collapsed onto', () {
      final solid = cone(3, 1, 0, 0);
      expect(solid.lateralArea, closeTo(9 * math.pi, 1e-11));
      expect(solid.surfaceArea, closeTo(18 * math.pi, 1e-11));
    });
  });

  group('SurfaceAreaMeasurement', () {
    test('reads the whole surface at the solid\'s centre, with no sheet', () {
      final pyramid = fixturePyramid();
      final s = added(SurfaceAreaMeasurement(id: 'x', solid: pyramid));
      expect(s.lateral, isFalse);
      expect(s.value, closeTo(4 + 4 * math.sqrt(3), 1e-12));
      expect(s.spaceAnchor, pyramid.spaceCentre);
      expect(s.anchor, isNull);
      expect(s.sheet.exists, isFalse);
      expect(s.witness, isNull);
    });

    test('lateral reads the side alone', () {
      final s = added(
        SurfaceAreaMeasurement(id: 'x', solid: fixturePyramid(), lateral: true),
      );
      expect(s.value, closeTo(4 * math.sqrt(3), 1e-12));
    });

    test('is undefined while the solid is, and in another geometry', () {
      final s = added(SurfaceAreaMeasurement(id: 'x', solid: fixturePyramid()));
      c.setFreePointHeight('a', 1);
      expect(s.isDefined, isFalse);
      c.setFreePointHeight('a', 0);
      expect(s.isDefined, isTrue);
      s.recompute(Absolute.hyperbolic);
      expect(s.isDefined, isFalse);
    });

    test('follows a session-level drag of a base corner, whole and '
        'lateral, and is the sum of the faces', () {
      final pyramid = fixturePyramid();
      final whole = added(SurfaceAreaMeasurement(id: 'w', solid: pyramid));
      final side = added(
        SurfaceAreaMeasurement(id: 'l', solid: pyramid, lateral: true),
      );
      void check() {
        final faces = [
          for (var f = 0; f < pyramid.faceCount; f++)
            FaceAreaMeasurement(id: 'f$f', solid: pyramid, face: f).value!,
        ];
        final sum = faces.reduce((a, b) => a + b);
        expect(whole.value, closeTo(sum, 1e-11));
        expect(side.value, closeTo(sum - faces[0], 1e-11));
      }

      // A triangle base keeps the pyramid defined wherever a corner goes;
      // the square's stays in its plane under a planar drag.
      final b = c.byId('b')! as FreePoint;
      final session = DragSession.start(c, b, b.position!)!
        ..update(const Vec2(2.9, -0.4))
        ..update(const Vec2(3.7, 0.8));
      check();
      final command = session.end()!..apply(c);
      check();
      expect(whole.value, isNot(closeTo(4 + 4 * math.sqrt(3), 1e-3)));
      command.undo(c);
      expect(whole.value, closeTo(4 + 4 * math.sqrt(3), 1e-12));
      expect(side.value, closeTo(4 * math.sqrt(3), 1e-12));
    });
  });

  group('SetSurfacePartCommand', () {
    test('switches to lateral and back, to the bit, and what reads the '
        'measurement follows', () {
      final s = added(
        SurfaceAreaMeasurement(
          id: 'x',
          solid: fixturePyramid(),
          attributes: const ObjectAttributes(name: 'S'),
        ),
      );
      final text = added(
        ExpressionText(
          id: 't',
          content: '{S}',
          anchor: Vec2.zero,
          references: [s],
        ),
      );
      final whole = s.value!;
      expect(text.renderedText, '10.93');
      final command = SetSurfacePartCommand(
        measurementId: 'x',
        from: false,
        to: true,
      )..apply(c);
      expect(s.lateral, isTrue);
      expect(s.value, closeTo(4 * math.sqrt(3), 1e-12));
      expect(text.renderedText, '6.93');
      command.undo(c);
      expect(s.lateral, isFalse);
      expect(s.value, whole);
      expect(text.renderedText, '10.93');
      command.apply(c);
      expect(s.lateral, isTrue);
    });

    test('a measurement of that id that is no surface area is an error', () {
      fixturePyramid();
      expect(() => c.setSurfacePart('py', lateral: true), throwsArgumentError);
    });
  });

  group('saved', () {
    test('the part is written and read back, at version 4, and the bytes '
        'come round', () {
      final pyramid = fixturePyramid();
      added(SurfaceAreaMeasurement(id: 'w', solid: pyramid));
      added(SurfaceAreaMeasurement(id: 'l', solid: pyramid, lateral: true));
      final json = encodeDocument(c, viewport: const ViewportState());
      expect(json['version'], 4);
      final back = decodeDocument(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      ).construction;
      expect((back.byId('w')! as SurfaceAreaMeasurement).lateral, isFalse);
      expect((back.byId('l')! as SurfaceAreaMeasurement).lateral, isTrue);
      expect(
        (back.byId('l')! as GeoMeasurement).value,
        closeTo(4 * math.sqrt(3), 1e-12),
      );
      expect(
        jsonEncode(encodeDocument(back, viewport: const ViewportState())),
        jsonEncode(json),
      );
    });

    test('a file without the part is refused, not guessed', () {
      final pyramid = fixturePyramid();
      added(SurfaceAreaMeasurement(id: 'w', solid: pyramid));
      final json = jsonDecode(
        jsonEncode(encodeDocument(c, viewport: const ViewportState())),
      ) as Map<String, dynamic>;
      for (final object in json['objects'] as List) {
        final map = object as Map<String, dynamic>;
        if (map['type'] == 'SurfaceAreaMeasurement') {
          (map['params'] as Map<String, dynamic>).remove('lateral');
        }
      }
      expect(() => decodeDocument(json), throwsFormatException);
    });
  });
}

/// The side of a cone by its triangles, for a figure the closed forms
/// do not reach.
double cone2(double r, double h, double d) {
  const n = 200000;
  var sum = 0.0;
  for (var i = 0; i < n; i++) {
    final a = 2 * math.pi * i / n;
    final b = 2 * math.pi * (i + 1) / n;
    final px = r * math.cos(a) - d;
    final py = r * math.sin(a);
    final qx = r * math.cos(b) - d;
    final qy = r * math.sin(b);
    // |(p − apex) × (q − apex)| ⁄ 2 with the apex at (0, 0, h) and the
    // rim in z = 0.
    final cx = -py * h + h * qy;
    final cy = -h * qx + px * h;
    final cz = px * qy - py * qx;
    sum += math.sqrt(cx * cx + cy * cy + cz * cz) / 2;
  }
  return sum;
}
