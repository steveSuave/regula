// Intent 004, milestone 4: area and volume in space.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/math/polygon_math.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/space_metric.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';

import '../../../kitchen_sink.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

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

  setUp(() {
    ids = 0;
    c = Construction();
  });

  group('AreaMeasurement on a polygon', () {
    test('in a sheet is what it was, to the bit', () {
      final polygon = added(
        Polygon(
          id: 'p',
          vertices: [
            point('a', 0.1, 0.2),
            point('b', 4.3, 0.7),
            point('d', 5.1, 3.9),
            point('e', 1.7, 4.4),
          ],
        ),
      );
      final area = added(AreaMeasurement(id: 'x', subject: polygon));
      expect(
        area.value,
        polygonSignedArea(const [
          Vec2(0.1, 0.2),
          Vec2(4.3, 0.7),
          Vec2(5.1, 3.9),
          Vec2(1.7, 4.4),
        ]).abs(),
      );
      expect(area.anchor, isNotNull);
      expect(area.spaceAnchor, isNull);
    });

    test('a triangle with a lifted vertex has its area in space, at the '
        'mean of its vertices, and returns to the sheet with the point', () {
      final polygon = added(
        Polygon(
          id: 'p',
          vertices: [point('a', 0, 0), point('b', 4, 0), point('o', 0, 0, 3)],
        ),
      );
      final area = added(AreaMeasurement(id: 'x', subject: polygon));
      expect(area.anchor, isNull);
      expect(area.isDefined, isTrue);
      expect(area.value, closeTo(6, 1e-12));
      expect(
        area.spaceAnchor!.distanceTo(const Vec3(4 / 3, 0, 1)),
        lessThan(1e-12),
      );
      c.setFreePointHeight('o', 0);
      c.moveFreePoint('o', const Vec2(0, 3));
      expect(area.spaceAnchor, isNull);
      expect(area.value, 6);
    });

    test('does not jump as a vertex leaves the plane', () {
      final polygon = added(
        Polygon(
          id: 'p',
          vertices: [
            point('a', 0, 0),
            point('b', 4, 0),
            point('d', 4, 3),
            point('e', 0, 3),
          ],
        ),
      );
      final area = added(AreaMeasurement(id: 'x', subject: polygon));
      c.setFreePointHeight('d', 1e-9);
      expect(area.value, closeTo(12, 1e-8));
    });

    test('in a tilted plane agrees with the shoelace sum of that plane', () {
      final wall = added(
        ThreePointPlane(
          id: 'w',
          point1: point('w1', 0, 0),
          point2: point('w2', 3, 1),
          point3: point('w3', 1, 2, 4),
        ),
      );
      const flat = [
        Vec2(0, 0),
        Vec2(4, 0),
        Vec2(5, 3),
        Vec2(2, 5),
        Vec2(-1, 2),
      ];
      final vertices = [
        for (final (i, at) in flat.indexed)
          added(FreePoint(id: 'v$i', position: at, plane: wall)),
      ];
      final polygon = added(Polygon(id: 'p', vertices: vertices));
      final area = added(AreaMeasurement(id: 'x', subject: polygon));
      expect(area.anchor, isNotNull, reason: 'on the wall\'s sheet');
      expect(
        vectorArea(polygon.spaceVertices!).norm,
        closeTo(area.value!, 1e-12),
      );
    });

    test('the sections of cube_section.rgl read the same area through '
        'their vertices in space as through their plane', () {
      final document = jsonDecode(
        File('test/space_fixtures/cube_section.rgl').readAsStringSync(),
      ) as Map<String, dynamic>;
      final fixture = decodeDocument(document).construction;
      for (final (section, area) in [
        ('corner', 'cornerArea'),
        ('hexagon', 'hexagonArea'),
      ]) {
        final polygon = fixture.byId(section)! as SectionPolygon;
        final measured = (fixture.byId(area)! as AreaMeasurement).value!;
        expect(
          vectorArea(polygon.spaceVertices!).norm,
          closeTo(measured, 1e-9 * measured),
          reason: section,
        );
      }
    });
  });

  group('FaceAreaMeasurement', () {
    test('each face of a cube is the side squared, at the face\'s centre', () {
      final cube = built<Prism>(
        CubeTool(newId: newId),
        Vec2.zero,
        const Vec2(4, 0),
      );
      for (var f = 0; f < cube.faces.length; f++) {
        final area = added(
          FaceAreaMeasurement(id: 'f$f', solid: cube, face: f),
        );
        expect(area.value, closeTo(16, 1e-12), reason: 'face $f');
        expect(area.anchor, isNull);
        expect(area.sheet.exists, isFalse);
      }
      final lid = c.byId('f1')! as FaceAreaMeasurement;
      expect(lid.spaceAnchor!.distanceTo(const Vec3(2, 2, 4)), lessThan(1e-12));
    });

    test('follows the solid, and goes with it', () {
      final cube = built<Prism>(
        CubeTool(newId: newId),
        Vec2.zero,
        const Vec2(4, 0),
      );
      final area = added(FaceAreaMeasurement(id: 'x', solid: cube, face: 3));
      c.moveFreePoint(cube.base[1].id, const Vec2(3, 4));
      expect(area.value, closeTo(25, 1e-12));
      c.setFreePointHeight(cube.base[0].id, 1);
      expect(area.isDefined, isFalse);
      c.setFreePointHeight(cube.base[0].id, 0);
      expect(area.value, closeTo(25, 1e-12));
    });

    test('refuses a face the solid does not have', () {
      final cube = built<Prism>(
        CubeTool(newId: newId),
        Vec2.zero,
        const Vec2(4, 0),
      );
      expect(
        () => FaceAreaMeasurement(id: 'x', solid: cube, face: 6),
        throwsArgumentError,
      );
    });
  });

  group('volume', () {
    test('a cube: the side cubed', () {
      final cube = built<Prism>(
        CubeTool(newId: newId),
        Vec2.zero,
        const Vec2(4, 0),
      );
      expect(cube.volume, closeTo(64, 1e-12));
      final volume = added(VolumeMeasurement(id: 'x', solid: cube));
      expect(volume.value, closeTo(64, 1e-12));
      expect(volume.anchor, isNull);
      expect(
        volume.spaceAnchor!.distanceTo(const Vec3(2, 2, 2)),
        lessThan(1e-12),
      );
    });

    test('a regular tetrahedron: a³ / (6√2)', () {
      final solid = built<Pyramid>(
        RegularTetrahedronTool(newId: newId),
        Vec2.zero,
        const Vec2(4, 0),
      );
      expect(solid.volume, closeTo(64 / (6 * math.sqrt2), 1e-12));
    });

    test('a right prism and an oblique one on the same base, of the same '
        'height, enclose the same', () {
      final base = [
        point('a', 0, 0),
        point('b', 4, 0),
        point('d', 5, 3),
        point('e', 1, 4),
      ];
      final area = polygonSignedArea(const [
        Vec2(0, 0),
        Vec2(4, 0),
        Vec2(5, 3),
        Vec2(1, 4),
      ]).abs();
      final upright = added(RaisedPoint(id: 'u', foot: base[0], height: 5));
      final right = added(Prism(id: 'r', base: base, top: upright));
      final leaning = point('l', 7, -2, 5);
      final oblique = added(Prism(id: 'o', base: base, top: leaning));
      expect(right.volume, closeTo(area * 5, 1e-12));
      expect(oblique.volume, closeTo(area * 5, 1e-12));
    });

    test('a base drawn in either sense, and a far end on either side', () {
      final a = point('a', 0, 0);
      final b = point('b', 3, 0);
      final d = point('d', 0, 4);
      final up = point('u', 1, 1, 5);
      final down = point('v', 1, 1, -5);
      for (final (i, (base, apex)) in [
        ([a, b, d], up),
        ([a, d, b], up),
        ([a, b, d], down),
      ].indexed) {
        final pyramid = added(Pyramid(id: 'p$i', base: base, apex: apex));
        expect(pyramid.volume, closeTo(10, 1e-12), reason: '$i');
      }
    });

    test('a non-convex base', () {
      // An L of area 3, height 2.
      final base = [
        point('a', 0, 0),
        point('b', 2, 0),
        point('d', 2, 1),
        point('e', 1, 1),
        point('f', 1, 2),
        point('g', 0, 2),
      ];
      final top = added(RaisedPoint(id: 'u', foot: base[0], height: 2));
      expect(
        added(Prism(id: 'p', base: base, top: top)).volume,
        closeTo(6, 1e-12),
      );
      final apex = point('o', 5, 5, 2);
      expect(
        added(Pyramid(id: 'q', base: base, apex: apex)).volume,
        closeTo(2, 1e-12),
      );
    });

    test('a pyramid on three points anywhere is the tetrahedron on the '
        'four', () {
      final pyramid = added(
        Pyramid(
          id: 'p',
          base: [point('a', 0, 0, 1), point('b', 2, 0, 3), point('d', 0, 2, 2)],
          apex: point('o', 1, 1, 7),
        ),
      );
      const a = Vec3(0, 0, 1);
      final expected =
          (const Vec3(2, 0, 3) - a)
              .cross(const Vec3(0, 2, 2) - a)
              .dot(const Vec3(1, 1, 7) - a)
              .abs() /
          6;
      expect(pyramid.volume, closeTo(expected, 1e-12));
    });

    test('is null while the solid is undefined, and back with it', () {
      final cube = built<Prism>(
        CubeTool(newId: newId),
        Vec2.zero,
        const Vec2(4, 0),
      );
      final volume = added(VolumeMeasurement(id: 'x', solid: cube));
      c.setFreePointHeight(cube.base[0].id, 1);
      expect(cube.volume, isNull);
      expect(volume.isDefined, isFalse);
      c.setFreePointHeight(cube.base[0].id, 0);
      expect(volume.value, closeTo(64, 1e-12));
    });

    test('a squashed solid encloses nothing', () {
      final a = point('a', 0, 0);
      final pyramid = added(
        Pyramid(
          id: 'p',
          base: [a, point('b', 3, 0), point('d', 0, 4)],
          apex: point('o', 1, 1),
        ),
      );
      expect(pyramid.volume, 0);
    });
  });

  group('on the intent\'s pyramid', () {
    void expectTheReadings(Construction c, double side) {
      double read(String id) => (c.byId(id)! as GeoMeasurement).value!;
      final s2 = side * side;
      expect(read('volume'), closeTo(s2 * side / (3 * math.sqrt2), 1e-6));
      expect(read('faceArea'), closeTo(math.sqrt(3) / 4 * s2, 1e-7));
      expect(read('baseArea'), closeTo(s2, 1e-7));
      // The triangle OAC on a diagonal: base a√2, height a/√2.
      expect(read('diagonalArea'), closeTo(s2 / 2, 1e-7));
    }

    test('its volume a³ / (3√2), a face √3/4 a², its base a², and the '
        'triangle on a diagonal a² / 2', () {
      expectTheReadings(buildSpaceQuantities(), 200);
    });

    test('they hold through a session-level drag of a base vertex', () {
      final c = buildSpaceQuantities();
      final b = c.byId('b')! as FreePoint;
      final session = DragSession.start(c, b, b.position!)!
        ..update(const Vec2(250, 80))
        ..update(const Vec2(300, 400));
      session.end()!.apply(c);
      expectTheReadings(c, 500);
    });
  });
}
