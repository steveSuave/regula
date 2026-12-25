// Intent 004, milestone 2: the saved pyramid. `test/fixtures/` is the
// version 1 corpus and stays that; space documents live in
// `test/space_fixtures/`.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/domain/commands/set_point_on_object_parameter_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/space_content.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/tools/drag_session.dart';

import '../../kitchen_sink.dart';

void main() {
  cubeSectionFixture();
  pyramidAnglesFixture();
  sphereMeetsFixture();
  roundSolidsFixture();
  roundSectionsFixture();
  solidMeetsFixture();

  final file = File('test/space_fixtures/pyramid_skeleton.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  test('is a version 4 document, and the encoder says so again', () {
    final json = read();
    expect(json['version'], 4);
    final decoded = decodeDocument(json);
    final again = encodeDocument(
      decoded.construction,
      viewport: decoded.viewport,
      settings: decoded.settings,
    );
    expect(again['version'], 4);
    expect(jsonEncode(again), jsonEncode(json));
  });

  test('loads with every object wired and defined', () {
    final construction = decodeDocument(read()).construction;
    expect(construction.objects, hasLength(14));
    expect(hasSpaceContent(construction.objects), isTrue);
    for (final object in construction.objects) {
      expect(object.isDefined, isTrue, reason: object.id);
    }
    final reloaded = decodeDocument(
      jsonDecode(jsonEncode(read())) as Map<String, dynamic>,
    ).construction;
    for (final object in construction.objects) {
      expect(
        geometryOf(reloaded.byId(object.id)!),
        geometryOf(object),
        reason: object.id,
      );
    }
  });

  test('is the pyramid it says: a square base, equilateral faces', () {
    final construction = decodeDocument(read()).construction;
    final apex = construction.byId('o')! as FreePoint;
    expect(apex.height, closeTo(200 / math.sqrt2, 1e-12));
    for (final edge in construction.objects.whereType<Segment>()) {
      expect(
        edge.point1.spacePosition!.distanceTo(edge.point2.spacePosition!),
        closeTo(200, 1e-9),
        reason: edge.id,
      );
    }
    final face = construction.byId('oab')! as GeoPlane;
    for (final id in ['o', 'a', 'b']) {
      final vertex = construction.byId(id)! as GeoPoint;
      expect(face.spacePlane!.contains(vertex.spacePoint!, 1e-9), isTrue);
    }
    // The base-to-face dihedral, read off the normals: arctan √2.
    final cosine = face.frame!.normal.z.abs();
    expect(math.acos(cosine), closeTo(math.atan(math.sqrt2), 1e-12));
  });
}

/// Intent 004, milestone 3: the intent's second acceptance fixture — "a
/// cube cut by a plane through three points on its edges: the section
/// polygon, its side count and its area" — and a second cut of the same
/// cube whose section is a regular hexagon.
void cubeSectionFixture() {
  final file = File('test/space_fixtures/cube_section.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  /// The area of the triangle that cuts legs p, q, r off a corner where
  /// three edges meet at right angles.
  double cornerTriangle(double p, double q, double r) =>
      0.5 * math.sqrt(p * p * q * q + q * q * r * r + r * r * p * p);

  group('cube_section.rgl', () {
    test('is a version 4 document, and the encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      final again = encodeDocument(
        decoded.construction,
        viewport: decoded.viewport,
        settings: decoded.settings,
      );
      expect(jsonEncode(again), jsonEncode(json));
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
    });

    test('the plane through three points on three edges at a corner cuts a '
        'triangle of the area the legs give', () {
      final c = decodeDocument(read()).construction;
      final section = c.byId('corner')! as SectionPolygon;
      expect(section.sideCount, 3);
      // AP = 150 on AB, AQ = 100 on AD, AR = 120 on AE.
      for (final (id, at) in [
        ('p', const Vec3(150, 0, 0)),
        ('q', const Vec3(0, 100, 0)),
        ('r', const Vec3(0, 0, 120)),
      ]) {
        expect(
          (c.byId(id)! as GeoPoint).spacePosition!.distanceTo(at),
          lessThan(1e-9),
          reason: id,
        );
      }
      expect(
        (c.byId('cornerArea')! as AreaMeasurement).value,
        closeTo(cornerTriangle(150, 100, 120), 1e-9),
      );
    });

    test('the plane through three edge midpoints cuts a regular hexagon', () {
      final c = decodeDocument(read()).construction;
      final section = c.byId('hexagon')! as SectionPolygon;
      expect(section.sideCount, 6);
      final loop = section.spaceVertices!;
      for (var i = 0; i < 6; i++) {
        expect(
          loop[i].distanceTo(loop[(i + 1) % 6]),
          closeTo(200 / math.sqrt2, 1e-9),
        );
      }
      expect(
        (c.byId('hexagonArea')! as AreaMeasurement).value,
        closeTo(3 * math.sqrt(3) / 4 * 200 * 200, 1e-9),
      );
    });

    test('both hold through a session-level drag of a base corner', () {
      final c = decodeDocument(read()).construction;
      final b = c.byId('b')! as FreePoint;
      final session = DragSession.start(c, b, b.position!)!
        ..update(const Vec2(220, 60))
        ..update(const Vec2(240, 180));
      session.end()!.apply(c);
      // The cube is now of side 300, turned about A.
      final cube = c.byId('cube')! as GeoPolyhedron;
      final v = cube.spaceVertices!;
      for (final (i, j) in cube.edges) {
        expect(v[i].distanceTo(v[j]), closeTo(300, 1e-9));
      }
      // The glued points keep their distances from A, which is at the
      // origin of every line through it: the same triangle.
      final corner = c.byId('corner')! as SectionPolygon;
      expect(corner.sideCount, 3);
      expect(
        (c.byId('cornerArea')! as AreaMeasurement).value,
        closeTo(cornerTriangle(150, 100, 120), 1e-9),
      );
      // The midpoints are still midpoints: a regular hexagon of the new
      // cube.
      final hexagon = c.byId('hexagon')! as SectionPolygon;
      expect(hexagon.sideCount, 6);
      expect(
        (c.byId('hexagonArea')! as AreaMeasurement).value,
        closeTo(3 * math.sqrt(3) / 4 * 300 * 300, 1e-8),
      );
    });

    test('lifting a base corner takes the cube and both sections away, and '
        'they return with it', () {
      final c = decodeDocument(read()).construction;
      c.setFreePointHeight('b', 10);
      expect(c.byId('cube')!.isDefined, isFalse);
      expect(c.byId('corner')!.isDefined, isFalse);
      expect(c.byId('hexagon')!.isDefined, isFalse);
      c.setFreePointHeight('b', 0);
      expect((c.byId('corner')! as SectionPolygon).sideCount, 3);
      expect((c.byId('hexagon')! as SectionPolygon).sideCount, 6);
    });
  });
}

/// Intent 004, milestone 4: the intent's first acceptance fixture —
/// "pyramid OABCD, square base of side a, equilateral lateral faces:
/// ∠OAC = 45°, base-to-face dihedral = arctan √2 ≈ 54.7356°,
/// face-to-face dihedral = arccos(−1/3) ≈ 109.4712°, stable under a drag
/// of a base vertex".
void pyramidAnglesFixture() {
  final file = File('test/space_fixtures/pyramid_angles.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  /// 1e-9 of a degree, in radians: what the readings are held to.
  const tolerance = 1e-9 * math.pi / 180;

  double measure(Construction construction, String id) =>
      (construction.byId(id)! as GeoAngle).measure!;

  void expectTheReadings(Construction c) {
    expect(measure(c, 'oac'), closeTo(math.pi / 4, tolerance));
    expect(measure(c, 'baseFace'), closeTo(math.atan(math.sqrt2), tolerance));
    expect(measure(c, 'faceFace'), closeTo(math.acos(-1 / 3), tolerance));
    // And two more that the figure gives: a slant edge stands at 45° to
    // the base, and is at 60° to the base side it does not meet.
    expect(measure(c, 'edgeBase'), closeTo(math.pi / 4, tolerance));
    expect(measure(c, 'skew'), closeTo(math.pi / 3, tolerance));
  }

  group('pyramid_angles.rgl', () {
    test('is a version 4 document, and the encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      final again = encodeDocument(
        decoded.construction,
        viewport: decoded.viewport,
        settings: decoded.settings,
      );
      expect(jsonEncode(again), jsonEncode(json));
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
    });

    test('is what the builder builds', () {
      final built = encodeDocument(
        buildSpaceMeasures(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('is the pyramid it says: every edge the side of the base', () {
      final c = decodeDocument(read()).construction;
      final pyramid = c.byId('pyramid')! as GeoPolyhedron;
      final v = pyramid.spaceVertices!;
      for (final (i, j) in pyramid.edges) {
        expect(v[i].distanceTo(v[j]), closeTo(200, 1e-9));
      }
    });

    test('reads 45°, arctan √2 and arccos(−1/3)', () {
      final c = decodeDocument(read()).construction;
      expectTheReadings(c);
      expect(measure(c, 'baseFace') * 180 / math.pi, closeTo(54.7356, 5e-5));
      expect(measure(c, 'faceFace') * 180 / math.pi, closeTo(109.4712, 5e-5));
    });

    test('the dihedral angles stand on the edges their faces share', () {
      final c = decodeDocument(read()).construction;
      final baseFace = (c.byId('baseFace')! as GeoAngle).spaceAngle!;
      // On AB, at its middle.
      expect(baseFace.vertex.distanceTo(const Vec3(100, 0, 0)), lessThan(1e-9));
      final faceFace = (c.byId('faceFace')! as GeoAngle).spaceAngle!;
      // On OB: in line with O and B.
      final o = (c.byId('o')! as GeoPoint).spacePosition!;
      final b = (c.byId('b')! as GeoPoint).spacePosition!;
      expect(
        (faceFace.vertex - b).cross(o - b).norm / (o - b).normSquared,
        lessThan(1e-12),
      );
    });

    test('they hold through a session-level drag of each base vertex', () {
      final c = decodeDocument(read()).construction;
      for (final (id, path) in [
        ('b', [const Vec2(220, 60), const Vec2(140, 310)]),
        ('a', [const Vec2(-40, 25), const Vec2(-170, -90)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.position!)!;
        for (final at in path) {
          session.update(at);
          expectTheReadings(c);
        }
        session.end()!.apply(c);
        expectTheReadings(c);
      }
      // No longer the pyramid of side 200, and still that pyramid.
      final pyramid = c.byId('pyramid')! as GeoPolyhedron;
      final v = pyramid.spaceVertices!;
      final side = v[0].distanceTo(v[1]);
      expect(side, isNot(closeTo(200, 1)));
      for (final (i, j) in pyramid.edges) {
        expect(v[i].distanceTo(v[j]), closeTo(side, 1e-9));
      }
    });

    test('a cancelled drag leaves them as they were', () {
      final c = decodeDocument(read()).construction;
      final b = c.byId('b')! as FreePoint;
      DragSession.start(c, b, b.position!)!
        ..update(const Vec2(90, 400))
        ..cancel();
      expect(b.position, const Vec2(200, 0));
      expectTheReadings(c);
    });

    test('lifting a base vertex takes the faces\' angles away, and they '
        'return with it', () {
      final c = decodeDocument(read()).construction;
      c.setFreePointHeight('b', 10);
      expect(c.byId('pyramid')!.isDefined, isFalse);
      expect(c.byId('baseFace')!.isDefined, isFalse);
      expect(c.byId('faceFace')!.isDefined, isFalse);
      c.setFreePointHeight('b', 0);
      expectTheReadings(c);
    });
  });
}

/// Intent 004, milestone 5: a sphere, a line's two meets with it, and
/// the circles two planes cut it in.
void sphereMeetsFixture() {
  final file = File('test/space_fixtures/sphere_meets.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  Vec3 at(Construction c, String id) =>
      (c.byId(id)! as GeoPoint).spacePosition!;

  /// Both meets on the sphere, on the line, and in order from A to B.
  void expectTheMeets(Construction c) {
    final shape = (c.byId('sphere')! as GeoRoundSolid).shape! as SphereShape;
    final a = at(c, 'sa');
    final b = at(c, 'sb');
    final along = (b - a).normalizedOrNull!;
    final first = at(c, 'smeet0');
    final second = at(c, 'smeet1');
    for (final meet in [first, second]) {
      expect(
        meet.distanceTo(shape.centre),
        closeTo(shape.radius, 1e-9 * shape.radius),
      );
      expect((meet - a).cross(along).norm, lessThan(1e-9 * shape.radius));
    }
    expect((first - a).dot(along), lessThan((second - a).dot(along)));
  }

  group('sphere_meets.rgl', () {
    test('is a version 4 document, and the encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      final again = encodeDocument(
        decoded.construction,
        viewport: decoded.viewport,
        settings: decoded.settings,
      );
      expect(jsonEncode(again), jsonEncode(json));
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
    });

    test('is what the builder builds', () {
      final built = encodeDocument(
        buildSphereKinds(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('a reader that does not know a sphere refuses it by name', () {
      final json = read();
      final types = [
        for (final object in json['objects'] as List)
          (object as Map<String, dynamic>)['type'],
      ];
      expect(
        types,
        containsAll([
          'Sphere',
          'LineSphereIntersectionPoint',
          'SphereSectionCircle',
        ]),
      );
    });

    test('reads its sphere, its equator and its other cut', () {
      final c = decodeDocument(read()).construction;
      final sphere = c.byId('sphere')! as GeoSolid;
      expect(sphere.volume, closeTo(4 / 3 * math.pi * 1e6, 1e-3));
      expect((c.byId('svolume')! as GeoMeasurement).value, sphere.volume);
      final equator = (c.byId('sequator')! as GeoCircle).circle!;
      expect(equator.center, Vec2.zero);
      expect(equator.radius, 100);
      // The other plane passes at some height d over the centre, and
      // cuts a circle of radius √(r² − d²) about the centre's foot.
      final plane = c.byId('splane')! as GeoPlane;
      final cut = (c.byId('scut')! as GeoCircle).circle!;
      final d = plane.frame!.heightOf(Vec3.zero);
      expect(cut.radius, closeTo(math.sqrt(1e4 - d * d), 1e-9));
      expect(
        plane.frame!.lift(cut.center).distanceTo(plane.frame!.normal * -d),
        lessThan(1e-9),
      );
      // And the point glued to that circle is on the sphere.
      expect(at(c, 'sglue').norm, closeTo(100, 1e-9));
      expectTheMeets(c);
    });

    test('the meets keep their names through session-level drags of the '
        'sphere and of the line', () {
      final c = decodeDocument(read()).construction;
      for (final (id, path) in [
        ('sr', [const Vec2(140, 30), const Vec2(60, -50)]),
        ('sa', [const Vec2(-150, 10), const Vec2(-120, -30)]),
        ('so', [const Vec2(20, 10), const Vec2(-15, 25)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.chartPosition)!;
        for (final to in path) {
          session.update(to);
          expectTheMeets(c);
        }
        session.end()!.apply(c);
        expectTheMeets(c);
      }
    });

    test('a line dragged clear of the sphere loses its meets and gets '
        'them back, each where it was', () {
      final c = decodeDocument(read()).construction;
      final before = (at(c, 'smeet0'), at(c, 'smeet1'));
      final a = c.byId('sa')! as FreePoint;
      final b = c.byId('sb')! as FreePoint;
      final home = (a.chartPosition, b.chartPosition);
      for (final (point, away) in [
        (a, const Vec2(-160, 400)),
        (b, const Vec2(160, 400)),
      ]) {
        final session = DragSession.start(c, point, point.chartPosition)!
          ..update(away);
        session.end()!.apply(c);
      }
      expect(c.byId('smeet0')!.isDefined, isFalse);
      expect(c.byId('smeet1')!.isDefined, isFalse);
      for (final (point, back) in [(a, home.$1), (b, home.$2)]) {
        final session = DragSession.start(c, point, point.chartPosition)!
          ..update(back);
        session.end()!.apply(c);
      }
      expect(at(c, 'smeet0').distanceTo(before.$1), lessThan(1e-9));
      expect(at(c, 'smeet1').distanceTo(before.$2), lessThan(1e-9));
    });
  });
}

/// Intent 004, milestone 5, stage C: two cones and a cylinder.
void roundSolidsFixture() {
  final file = File('test/space_fixtures/round_solids.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  Vec3 at(Construction c, String id) =>
      (c.byId(id)! as GeoPoint).spacePosition!;

  DiscSolidShape shapeOf(Construction c, String id) =>
      (c.byId(id)! as GeoRoundSolid).shape! as DiscSolidShape;

  group('round_solids.rgl', () {
    test('is a version 4 document, and the encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      final again = encodeDocument(
        decoded.construction,
        viewport: decoded.viewport,
        settings: decoded.settings,
      );
      expect(jsonEncode(again), jsonEncode(json));
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
    });

    test('is what the builder builds', () {
      final built = encodeDocument(
        buildRoundSolids(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('names its kinds, so that a reader without them refuses it by '
        'name', () {
      final types = [
        for (final object in read()['objects'] as List)
          (object as Map<String, dynamic>)['type'],
      ];
      expect(types, containsAll(['Cone', 'Cylinder', 'SolidEndCircle']));
    });

    test('a cone alone is enough to need version 4', () {
      final json = read();
      final kept = {'ko', 'kr', 'kc', 'ka', 'cone'};
      final objects = [
        for (final object in json['objects'] as List)
          if (kept.contains((object as Map<String, dynamic>)['id'])) object,
      ];
      final small = decodeDocument({...json, 'objects': objects});
      expect(
        encodeDocument(small.construction, viewport: small.viewport)['version'],
        4,
      );
    });

    test('reads its volumes: a third of base times height, and base '
        'times height', () {
      final c = decodeDocument(read()).construction;
      final cone = c.byId('cone')! as GeoSolid;
      expect(cone.volume, closeTo(math.pi * 3600 * 150 / 3, 1e-6));
      expect((c.byId('kvolume')! as GeoMeasurement).value, cone.volume);
      final cylinder = c.byId('cyl')! as GeoSolid;
      expect(cylinder.volume, closeTo(math.pi * 3600 * 140, 1e-6));
      expect((c.byId('yvolume')! as GeoMeasurement).value, cylinder.volume);
      // The one in the tilted plane: radius 45, height 90 along that
      // plane's normal.
      final tilted = shapeOf(c, 'tcone');
      expect(tilted.radius, closeTo(45, 1e-9));
      expect(tilted.height.abs(), closeTo(90, 1e-9));
      expect(
        (c.byId('tcone')! as GeoSolid).volume,
        closeTo(math.pi * 2025 * 90 / 3, 1e-6),
      );
    });

    test('the pulled cones are right, and stay right as their base '
        'moves and its plane tilts', () {
      final c = decodeDocument(read()).construction;
      void expectRight(String id) {
        final shape = shapeOf(c, id);
        expect(
          shape.rise.cross(shape.normal).norm,
          lessThan(1e-9 * shape.rise.norm),
          reason: id,
        );
      }

      expectRight('cone');
      expectRight('tcone');
      c
        ..moveFreePoint('ko', const Vec2(-300, 90))
        ..setFreePointHeight('tp3', -60)
        ..moveFreePoint('to', const Vec2(60, 120));
      expectRight('cone');
      expectRight('tcone');
      expect(shapeOf(c, 'cone').far, const Vec3(-300, 90, 150));
      // Lifting the apex is its height.
      c.setPointHeight('ka', 40);
      expect(
        (c.byId('cone')! as GeoSolid).volume,
        closeTo(
          math.pi *
              shapeOf(c, 'cone').radius *
              shapeOf(c, 'cone').radius *
              40 /
              3,
          1e-6,
        ),
      );
    });

    test('the cylinder\'s far circle follows its far centre, and the '
        'point glued to it stays on the cylinder', () {
      final c = decodeDocument(read()).construction;
      void expectOnFarRim() {
        final shape = shapeOf(c, 'cyl');
        final glued = at(c, 'yglue');
        expect(
          glued.distanceTo(shape.far),
          closeTo(shape.radius, 1e-9 * shape.radius),
        );
        expect(
          (glued - shape.far).dot(shape.normal).abs(),
          lessThan(1e-9 * shape.radius),
        );
      }

      expectOnFarRim();
      c
        ..moveFreePoint('yt', const Vec2(-40, 200))
        ..setFreePointHeight('yt', 220)
        ..moveFreePoint('yr', const Vec2(80, 95));
      expect(shapeOf(c, 'cyl').far, const Vec3(-40, 200, 220));
      expect(shapeOf(c, 'cyl').radius, 95);
      expectOnFarRim();
      // Flat: the far circle lies on the base plane, and is still there.
      c.setFreePointHeight('yt', 0);
      expect((c.byId('cyl')! as GeoSolid).volume, 0);
      expect(c.byId('yfar')!.isDefined, isTrue);
      expectOnFarRim();
    });

    test('an end circle that is not the far end of a cylinder is a bad '
        'file, said by name', () {
      final json = read();
      final objects = [
        for (final object in json['objects'] as List)
          switch (object as Map<String, dynamic>) {
            {'id': 'yend'} => {
              ...object,
              'params': {'face': 0},
            },
            _ => object,
          },
      ];
      expect(
        () => decodeDocument({...json, 'objects': objects}),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('yfar'),
          ),
        ),
      );
    });
  });
}

/// Intent 015: a cone cut in a parabola and in a triangle, a cylinder in
/// an ellipse.
void roundSectionsFixture() {
  final file = File('test/space_fixtures/round_sections.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  RoundCut cutOf(Construction c, String id) =>
      (c.byId(id)! as RoundSection).cut!;
  double valueOf(Construction c, String id) =>
      (c.byId(id)! as GeoMeasurement).value!;

  /// The glued point [id] is on its section's plane and on its solid's
  /// side, on the line of the side its number names.
  void expectOnSide(Construction c, String id) {
    final glued = c.byId(id)! as PointOnObject;
    final section = glued.curve as RoundSection;
    final solid = section.solid.shape! as DiscSolidShape;
    final p = glued.spacePosition!;
    expect(section.sheet.frame!.heightOf(p), closeTo(0, 1e-9));
    final level = solid.normal.dot(p - solid.centre) / solid.height;
    final foot = solid is ConeShape
        ? solid.far + (p - solid.far) / (1 - level)
        : p - solid.rise * level;
    expect(foot.distanceTo(solid.rim(glued.parameter)), closeTo(0, 1e-9));
  }

  group('round_sections.rgl', () {
    test('is a version 4 document, what the builder builds, and the '
        'encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      for (final c in [decoded.construction, buildRoundSections()]) {
        expect(
          jsonEncode(encodeDocument(c, viewport: decoded.viewport)),
          jsonEncode(json),
        );
      }
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
      final types = [
        for (final object in json['objects'] as List)
          (object as Map<String, dynamic>)['type'],
      ];
      expect(types.where((type) => type == 'RoundSection'), hasLength(3));
    });

    test('reads its shapes, its areas and its glued points', () {
      final c = decodeDocument(read()).construction;
      expect(cutOf(c, 'parabola').kind, RoundCutKind.parabola);
      expect(cutOf(c, 'triangle').kind, RoundCutKind.triangle);
      expect(cutOf(c, 'ellipse').kind, RoundCutKind.ellipse);
      // The acceptance figures, on a cone as high as its base is wide:
      // the parabola has 2√2/3 r², the triangle through the axis r².
      c.setPointHeight('ka', 80);
      expect(valueOf(c, 'parea'), closeTo(2 * math.sqrt2 / 3 * 6400, 1e-8));
      expectOnSide(c, 'pglue');
      expectOnSide(c, 'eglue');
      SetPointOnObjectParameterCommand(
        pointId: 'west',
        from: 2.6,
        to: math.pi / 2,
      ).apply(c);
      expect(cutOf(c, 'triangle').kind, RoundCutKind.triangle);
      expect(valueOf(c, 'tarea'), closeTo(6400, 1e-8));
    });

    test('the slanting plane dropped until it is clear of the far end, '
        'and back: every reading returns', () {
      final c = decodeDocument(read()).construction;
      final area = valueOf(c, 'earea');
      final glued = c.byId('eglue')! as PointOnObject;
      final start = glued.spacePosition!;
      expect(cutOf(c, 'ellipse').cutsFarEnd, isTrue);
      c.setPointHeight('s3', 100);
      expect(cutOf(c, 'ellipse').cutsFarEnd, isFalse);
      expect(cutOf(c, 'ellipse').edges, hasLength(1));
      expectOnSide(c, 'eglue');
      c.setPointHeight('s3', 170);
      expect(valueOf(c, 'earea'), area);
      expect(glued.spacePosition, start);
    });
  });
}

/// Intent 015, stage B: a slanting line through a cone and a cylinder,
/// and the line from the cone's apex to its rim.
void solidMeetsFixture() {
  final file = File('test/space_fixtures/solid_meets.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  void expectAt(Construction c, String id, Vec3 place) => expect(
    (c.byId(id)! as GeoPoint).spacePosition!.distanceTo(place),
    lessThan(1e-9),
    reason: id,
  );

  /// The line climbs one in eight; the cone's side comes in by half of
  /// what it climbs.
  void expectTheMeets(Construction c) {
    Vec3 on(double x) => Vec3(x, 0, 57.5 + x / 8);
    expectAt(c, 'kmeet0', on(-151.25 * 16 / 15));
    expectAt(c, 'kmeet1', on(-68.75 * 16 / 17));
    expectAt(c, 'ymeet0', on(40));
    expectAt(c, 'ymeet1', on(160));
  }

  group('solid_meets.rgl', () {
    test('is a version 4 document, what the builder builds, and the '
        'encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      for (final c in [decoded.construction, buildSolidMeets()]) {
        expect(
          jsonEncode(encodeDocument(c, viewport: decoded.viewport)),
          jsonEncode(json),
        );
      }
      final types = [
        for (final object in json['objects'] as List)
          (object as Map<String, dynamic>)['type'],
      ];
      expect(
        types.where((type) => type == 'LineSolidIntersectionPoint'),
        hasLength(6),
      );
    });

    test('reads each meet where it is by hand, the side\'s own line at the '
        'apex and the rim', () {
      final c = decodeDocument(read()).construction;
      expectTheMeets(c);
      final ends = [
        for (final id in ['smeet0', 'smeet1'])
          (c.byId(id)! as GeoPoint).spacePosition!,
      ]..sort((p, q) => p.z.compareTo(q.z));
      expect(ends[0].distanceTo(const Vec3(-40, 0, 0)), lessThan(1e-9));
      expect(ends[1].distanceTo(const Vec3(-110, 0, 140)), lessThan(1e-9));
    });

    test('the meets keep their names through a session-level drag of the '
        'line off both solids and back', () {
      final c = decodeDocument(read()).construction;
      final far = c.byId('b')! as FreePoint;
      final from = far.chartPosition;
      final session = DragSession.start(c, far, from)!;
      for (final to in [const Vec2(200, 60), const Vec2(-150, 300)]) {
        session.update(to);
      }
      for (final id in ['kmeet0', 'kmeet1', 'ymeet0', 'ymeet1']) {
        expect(c.byId(id)!.isDefined, isFalse, reason: id);
      }
      session.update(from);
      expectTheMeets(c);
      session.cancel();
      expectTheMeets(c);
    });
  });
}
