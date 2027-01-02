// Intent 004, milestone 2: the saved pyramid. `test/fixtures/` is the
// version 1 corpus and stays that; space documents live in
// `test/space_fixtures/`.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/set_point_on_object_parameter_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/arc_angle.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/geo_sphere.dart';
import 'package:regula/domain/construction/objects/great_circle_arc.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/parallel_plane.dart';
import 'package:regula/domain/construction/objects/plane_trace_line.dart';
import 'package:regula/domain/construction/objects/point_line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_on_side.dart';
import 'package:regula/domain/construction/objects/point_on_sphere.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/section_corner.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/spherical_triangle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_content.dart';
import 'package:regula/domain/math/round_shape.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/complex.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/projective/space/side_parameter.dart';
import 'package:regula/domain/projective/space/sphere3.dart';
import 'package:regula/domain/projective/space/sphere_parameter.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/side_slide_session.dart';
import 'package:regula/domain/tools/sphere_slide_session.dart';

import '../../kitchen_sink.dart';

void main() {
  cubeSectionFixture();
  pyramidAnglesFixture();
  sphereMeetsFixture();
  moreSpheresFixture();
  pointOnSphereFixture();
  pointOnSideFixture();
  greatCircleArcFixture();
  sphericalTriangleFixture();
  circleMeetsFixture();
  solidSpheresFixtures();
  roundSolidsFixture();
  roundSectionsFixture();
  solidMeetsFixture();
  cubeDistancesFixture();
  sectionPartsFixtures();
  solidPartFixtures();
  roundPartFixtures();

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

/// Intent 019, stage A: a sphere through four points with its centre and
/// a plane that touches it, one of a stated radius, the circle the two
/// meet in with a point glued to it, and one on a diameter.
void moreSpheresFixture() {
  final file = File('test/space_fixtures/more_spheres.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  Vec3 at(Construction c, String id) =>
      (c.byId(id)! as GeoPoint).spacePosition!;
  SphereShape ball(Construction c, String id) =>
      (c.byId(id)! as GeoRoundSolid).shape! as SphereShape;

  /// Everything the figure says of itself, whatever has been dragged.
  void expectTheFigure(Construction c) {
    final around = ball(c, 'around');
    final stated = ball(c, 'stated');
    for (final id in ['a', 'b', 'c', 'd']) {
      expect(
        at(c, id).distanceTo(around.centre),
        closeTo(around.radius, 1e-9 * around.radius),
        reason: id,
      );
    }
    expect(at(c, 'o'), around.centre);
    expect(stated.centre, at(c, 'm'));
    expect(stated.radius, 60);
    final touching = (c.byId('touching')! as GeoPlane).frame!;
    expect(
      touching.heightOf(around.centre).abs(),
      closeTo(around.radius, 1e-9 * around.radius),
    );
    expect(touching.heightOf(at(c, 'a')).abs(), lessThan(1e-9));
    final circle = (c.byId('circle')! as GeoCircle).circle;
    final apart = around.centre.distanceTo(stated.centre);
    expect(
      circle != null,
      apart < around.radius + stated.radius &&
          apart > (around.radius - stated.radius).abs(),
    );
    if (circle != null) {
      // Heron: the radius is twice the area of the triangle of the two
      // radii and the distance, over the distance.
      final half = (around.radius + stated.radius + apart) / 2;
      final area = math.sqrt(
        half * (half - around.radius) * (half - stated.radius) * (half - apart),
      );
      expect(circle.radius, closeTo(2 * area / apart, 1e-9));
      final glued = at(c, 'g');
      expect(
        glued.distanceTo(around.centre),
        closeTo(around.radius, 1e-9 * around.radius),
      );
      expect(glued.distanceTo(stated.centre), closeTo(60, 1e-9));
    }
  }

  group('more_spheres.rgl', () {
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
        buildMoreSpheres(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('a reader that does not know these kinds refuses them by name', () {
      expect(
        [
          for (final object in read()['objects'] as List)
            (object as Map<String, dynamic>)['type'],
        ],
        containsAll([
          'FourPointSphere',
          'FixedRadiusSphere',
          'DiameterSphere',
          'SphereCenter',
          'SphereTangentPlane',
          'SphereMeetPlane',
          'SphereMeetCircle',
        ]),
      );
    });

    test('a radius that is none is a format error', () {
      for (final radius in [0, -3, 'wide']) {
        final json = read();
        for (final object in json['objects'] as List) {
          if ((object as Map<String, dynamic>)['type'] == 'FixedRadiusSphere') {
            (object['params'] as Map<String, dynamic>)['radius'] = radius;
          }
        }
        expect(() => decodeDocument(json), throwsFormatException);
      }
    });

    test('reads as it was built, through session-level drags', () {
      final c = decodeDocument(read()).construction;
      expectTheFigure(c);
      expect(ball(c, 'across').radius, closeTo(math.sqrt(1700), 1e-12));
      for (final (id, path) in [
        ('a', [const Vec2(-90, -20), const Vec2(-60, -70)]),
        ('c', [const Vec2(20, 95), const Vec2(-30, 60)]),
        ('m', [const Vec2(80, 40), const Vec2(110, -20)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.chartPosition)!;
        for (final to in path) {
          session.update(to);
          expectTheFigure(c);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
      }
    });

    test('the spheres pulled apart and back: the point on their circle is '
        'where it was', () {
      final c = decodeDocument(read()).construction;
      final before = at(c, 'g');
      final m = c.byId('m')! as FreePoint;
      final home = m.chartPosition;
      (DragSession.start(c, m, home)!
            ..update(const Vec2(180, 20))
            ..update(const Vec2(320, 40)))
          .end()!
          .apply(c);
      expect(c.byId('circle')!.isDefined, isFalse);
      expect(c.byId('shared')!.isDefined, isTrue);
      expect(c.byId('g')!.isDefined, isFalse);
      (DragSession.start(c, m, m.chartPosition)!
            ..update(const Vec2(150, -20))
            ..update(home))
          .end()!
          .apply(c);
      expect(at(c, 'g').distanceTo(before), lessThan(1e-9));
      expectTheFigure(c);
    });
  });
}

/// Intent 022: points glued to spheres, the plane that touches at one
/// and the great circle through two.
void pointOnSphereFixture() {
  final file = File('test/space_fixtures/point_on_sphere.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  Vec3 at(Construction c, String id) =>
      (c.byId(id)! as GeoPoint).spacePosition!;
  SphereShape ball(Construction c, String id) =>
      (c.byId(id)! as GeoRoundSolid).shape! as SphereShape;
  Map<String, dynamic> entry(Map<String, dynamic> json, String id) =>
      (json['objects'] as List).cast<Map<String, dynamic>>().singleWhere(
        (object) => object['id'] == id,
      );

  /// Everything the figure says of itself, wherever it has been dragged.
  void expectTheFigure(Construction c) {
    final sphere = ball(c, 'ball');
    final scale = 1e-12 * (sphere.radius + sphere.centre.norm + 1);
    for (final id in ['p', 'q']) {
      expect(
        (at(c, id).distanceTo(sphere.centre) - sphere.radius).abs(),
        lessThan(scale),
        reason: id,
      );
    }
    final touching = (c.byId('touching')! as GeoPlane).frame!;
    expect(touching.heightOf(at(c, 'p')).abs(), lessThan(scale));
    expect(
      touching.heightOf(sphere.centre).abs(),
      closeTo(sphere.radius, scale),
    );
    // The cut through the centre is a great circle, and both are on it.
    final circle = (c.byId('circle')! as GeoCircle).circle!;
    expect(circle.radius, closeTo(sphere.radius, 1e3 * scale));
    final small = ball(c, 'small');
    expect(at(c, 'top').distanceTo(small.centre + const Vec3(0, 0, 40)), 0);
  }

  group('point_on_sphere.rgl', () {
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
        buildPointOnSphere(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('a reader that does not know the kind refuses it by name, and '
        'the point is one complex number and a pole', () {
      final p = entry(read(), 'p');
      expect(p['type'], 'PointOnSphere');
      expect(p['parents'], ['ball']);
      expect(p['params'], {'re': -0.25, 'im': 0.25, 'pole': 1});
    });

    test('a number outside the unit disc is kept as it was written', () {
      final decoded = decodeDocument(read()).construction;
      final top = decoded.byId('top')! as PointOnSphere;
      expect(top.parameter, SphereParameter(const Complex(0, 1e200), 0));
      expect(entry(read(), 'top')['params'], {
        're': 0.0,
        'im': 1e200,
        'pole': 0,
      });
    });

    test('a place that is none is a format error', () {
      for (final (key, value) in [
        ('pole', 2),
        ('pole', -1),
        ('pole', 0.5),
        ('pole', null),
        ('re', 'east'),
        ('im', null),
        ('re', double.infinity),
        ('im', double.nan),
      ]) {
        final json = read();
        (entry(json, 'q')['params'] as Map<String, dynamic>)[key] = value;
        expect(
          () => decodeDocument(json),
          throwsFormatException,
          reason: '$key: $value',
        );
      }
    });

    test('a number JSON spells past the range of a double is one too', () {
      final text = file.readAsStringSync().replaceFirst(
        '"re": -0.25',
        '"re": 1e999',
      );
      expect(text, contains('1e999'));
      expect(
        () => decodeDocument(jsonDecode(text) as Map<String, dynamic>),
        throwsFormatException,
      );
    });

    test('a host that is no sphere is a format error', () {
      final json = read();
      entry(json, 'q')['parents'] = ['great'];
      expect(() => decodeDocument(json), throwsFormatException);
    });

    test('reads as it was built, through session-level drags of the '
        'sphere and of the points on it', () {
      final c = decodeDocument(read()).construction;
      expectTheFigure(c);
      for (final (id, path) in [
        ('o', [const Vec2(40, -30), const Vec2(-500, 900)]),
        ('r', [const Vec2(300, 10), const Vec2(-20, 35)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.chartPosition)!;
        for (final to in path) {
          session.update(to);
          expectTheFigure(c);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
      }
      for (final (id, path) in [
        (
          'p',
          [const Vec3(0, 0, 1), const Vec3(1, 0, 0), const Vec3(2, -1, -2)],
        ),
        ('q', [const Vec3(0, 0, -1), const Vec3(-3, 4, 0)]),
      ]) {
        final point = c.byId(id)! as PointOnSphere;
        final session = SphereSlideSession.start(c, point)!;
        for (final towards in path) {
          session.update(ball(c, 'ball').centre + towards);
          expectTheFigure(c);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
        expect(
          point.parameter.direction.distanceTo(path.last.normalizedOrNull!),
          lessThan(1e-15),
        );
      }
    });

    test('a drag of a point on it, undone, leaves the bytes it had', () {
      final decoded = decodeDocument(read());
      final c = decoded.construction;
      String bytes() => jsonEncode(
        encodeDocument(
          c,
          viewport: decoded.viewport,
          settings: decoded.settings,
        ),
      );
      final before = bytes();
      final session = SphereSlideSession.start(
        c,
        c.byId('p')! as PointOnSphere,
      )!;
      session.update(const Vec3(70, -20, 10));
      final command = session.end()!;
      expect(bytes(), before);
      command.apply(c);
      expect(bytes(), isNot(before));
      command.undo(c);
      expect(bytes(), before);
    });
  });
}

/// Intent 030: points glued to the side of a cone and of a cylinder.
void pointOnSideFixture() {
  final file = File('test/space_fixtures/point_on_side.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  Vec3 at(Construction c, String id) =>
      (c.byId(id)! as GeoPoint).spacePosition!;
  DiscSolidShape side(Construction c, String id) =>
      (c.byId(id)! as GeoRoundSolid).shape! as DiscSolidShape;
  PointOnSide glued(Construction c, String id) => c.byId(id)! as PointOnSide;
  Map<String, dynamic> entry(Map<String, dynamic> json, String id) =>
      (json['objects'] as List).cast<Map<String, dynamic>>().singleWhere(
        (object) => object['id'] == id,
      );

  /// Everything the figure says of itself, wherever it has been dragged.
  void expectTheFigure(Construction c) {
    final cone = side(c, 'cone');
    final cylinder = side(c, 'cyl');
    final scale =
        1e-12 *
        (cone.radius + cone.rise.norm + cone.centre.norm + cylinder.rise.norm);
    for (final (id, shape) in [
      ('p', cone),
      ('apex', cone),
      ('q', cylinder),
      ('w', cylinder),
    ]) {
      final parameter = glued(c, id).parameter;
      expect(
        at(c, id),
        shape.sidePoint(parameter.angle, parameter.along),
        reason: id,
      );
    }
    expect(at(c, 'apex').distanceTo(cone.far), lessThan(scale));
    // `foot` is on the base circle at `p`'s angle for as long as `p`
    // keeps it: then the three are in line with the apex.
    final p = glued(c, 'p').parameter;
    if (p.angle == -0.5) {
      final foot = at(c, 'foot');
      expect(
        at(c, 'p').distanceTo(foot + (cone.far - foot) * p.along),
        lessThan(scale),
      );
    }
    // The lines of the sides through `p` and `q`: each point is on its
    // own, and the ends are on the rims at its angle.
    final q = glued(c, 'q').parameter;
    expect(at(c, 'pf'), cone.sidePoint(p.angle, 0));
    expect(at(c, 'qf'), cylinder.sidePoint(q.angle, 0));
    expect(at(c, 'qt'), cylinder.sidePoint(q.angle, 1));
    for (final (on, from, to) in [
      ('p', at(c, 'pf'), cone.far),
      ('q', at(c, 'qf'), at(c, 'qt')),
    ]) {
      final along = to - from;
      expect(
        along.cross(at(c, on) - from).norm,
        lessThan(scale * along.norm),
        reason: on,
      );
    }
    // `w` is on the far rim for as long as it is stored past it.
    if (glued(c, 'w').parameter.along >= 1) {
      expect(
        cylinder.normal.dot(at(c, 'w') - cylinder.far).abs(),
        lessThan(scale),
      );
    }
  }

  group('point_on_side.rgl', () {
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
        buildPointOnSide(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('the point is an angle and a share of the height, under a type '
        'name a reader that does not know it refuses', () {
      final p = entry(read(), 'p');
      expect(p['type'], 'PointOnSide');
      expect(p['parents'], ['cone']);
      expect(p['params'], {'angle': -0.5, 'along': 0.25});
      final older = read();
      entry(older, 'p')['type'] = 'PointOnSomethingNew';
      expect(() => decodeDocument(older), throwsFormatException);
    });

    test('a share past an end and an angle past a turn are kept as they '
        'were written', () {
      final decoded = decodeDocument(read()).construction;
      expect(glued(decoded, 'w').parameter, SideParameter(7, 1.5));
      expect(entry(read(), 'w')['params'], {'angle': 7.0, 'along': 1.5});
    });

    test('a place that is none is a format error', () {
      for (final (key, value) in [
        ('angle', 'east'),
        ('angle', null),
        ('along', null),
        ('along', 'half'),
        ('angle', double.infinity),
        ('along', double.nan),
      ]) {
        final json = read();
        (entry(json, 'q')['params'] as Map<String, dynamic>)[key] = value;
        expect(
          () => decodeDocument(json),
          throwsFormatException,
          reason: '$key: $value',
        );
      }
    });

    test('an end of a line of the side is its point and which rim; a far '
        'end on a cone, or an end of anything else, is a format error', () {
      expect(entry(read(), 'qt')['type'], 'SideLineEnd');
      expect(entry(read(), 'qt')['parents'], ['q']);
      expect(entry(read(), 'qt')['params'], {'far': true});
      for (final change in <void Function(Map<String, dynamic>)>[
        (json) => (entry(json, 'pf')['params'] as Map)['far'] = true,
        (json) => (entry(json, 'qf')['params'] as Map).remove('far'),
        (json) => (entry(json, 'qf')['params'] as Map)['far'] = 1,
        (json) => entry(json, 'qf')['parents'] = ['foot'],
        (json) => entry(json, 'qf')['parents'] = ['cyl'],
      ]) {
        final json = read();
        change(json);
        expect(() => decodeDocument(json), throwsFormatException);
      }
    });

    test('a host that is neither a cone nor a cylinder is a format error', () {
      for (final host in ['kc', 'yend', 'ko']) {
        final json = read();
        entry(json, 'q')['parents'] = [host];
        expect(() => decodeDocument(json), throwsFormatException, reason: host);
      }
    });

    test('reads as it was built, through session-level drags of the '
        'solids and of the points on them', () {
      final c = decodeDocument(read()).construction;
      expectTheFigure(c);
      for (final (id, path) in [
        ('ko', [const Vec2(40, -30), const Vec2(-500, 900)]),
        ('kr', [const Vec2(300, 10), const Vec2(-20, 35)]),
        ('yt', [const Vec2(-300, 10), const Vec2(90, 5)]),
        ('yr', [const Vec2(85, 2), const Vec2(400, 400)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.chartPosition)!;
        for (final to in path) {
          session.update(to);
          expectTheFigure(c);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
      }
      for (final (id, path) in [
        ('p', [(2.0, 0.9), (null, 1.0), (-3.0, 0.1)]),
        ('q', [(0.1, 0.0), (-1.0, 1.0), (3.0, 0.5)]),
        ('w', [(7.5, 0.5)]),
      ]) {
        final point = glued(c, id);
        final session = SideSlideSession.start(c, point)!;
        for (final (angle, along) in path) {
          session.update(angle: angle, along: along);
          expectTheFigure(c);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
        expect(point.parameter.along, path.last.$2);
        expect(point.parameter.angle, inInclusiveRange(-3.15, 3.15));
      }
    });

    test('a drag of a point on it, undone, leaves the bytes it had', () {
      final decoded = decodeDocument(read());
      final c = decoded.construction;
      String bytes() => jsonEncode(
        encodeDocument(
          c,
          viewport: decoded.viewport,
          settings: decoded.settings,
        ),
      );
      final before = bytes();
      for (final id in ['p', 'w']) {
        final session = SideSlideSession.start(c, glued(c, id))!;
        session.update(angle: 1.25, along: 0.625);
        final command = session.end()!;
        expect(bytes(), before);
        command.apply(c);
        expect(bytes(), isNot(before));
        command.undo(c);
        expect(bytes(), before);
      }
    });
  });
}

/// Intent 031: arcs of great circles on a sphere.
void greatCircleArcFixture() {
  final file = File('test/space_fixtures/great_circle_arc.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  Vec3 at(Construction c, String id) =>
      (c.byId(id)! as GeoPoint).spacePosition!;
  GreatCircleArc arc(Construction c, String id) =>
      c.byId(id)! as GreatCircleArc;
  Vec3 onArc(GreatCircleArc arc, double t) =>
      arc.plane.frame!.lift(arc.circle!.pointAt(arc.sweep! * t));

  /// Everything the figure says of itself, wherever it has been dragged:
  /// each arc runs from its first end to its second on the sphere, `ab`
  /// the shorter way and `bc` the longer, and `g` is on `ab`.
  void expectTheFigure(Construction c) {
    final ball = (c.byId('ball')! as GeoSphere).sphere3!;
    final scale = 1e-10 * (ball.radius + ball.centre.norm);
    for (final (id, from, to) in [('ab', 'a', 'b'), ('bc', 'b', 'c')]) {
      final it = arc(c, id);
      expect(it.isDefined, isTrue, reason: id);
      expect(onArc(it, 0).distanceTo(at(c, from)), lessThan(scale));
      expect(onArc(it, 1).distanceTo(at(c, to)), lessThan(scale));
      for (final t in [0.25, 0.5, 0.75]) {
        expect(
          (onArc(it, t).distanceTo(ball.centre) - ball.radius).abs(),
          lessThan(scale),
          reason: id,
        );
      }
    }
    expect(arc(c, 'ab').sweep, lessThan(math.pi));
    expect(arc(c, 'bc').sweep, greaterThan(math.pi));
    expect(
      (at(c, 'g').distanceTo(ball.centre) - ball.radius).abs(),
      lessThan(scale),
    );
    expect(
      (c.byId('len')! as LengthMeasurement).value,
      closeTo(ball.radius * arc(c, 'ab').sweep!, scale),
    );
  }

  group('great_circle_arc.rgl', () {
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
        buildGreatCircleArc(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('reads as it was built, through session-level drags of the sphere '
        'and of the ends', () {
      final c = decodeDocument(read()).construction;
      expectTheFigure(c);
      for (final (id, path) in [
        ('o', [const Vec2(40, -30), const Vec2(-500, 900)]),
        ('r', [const Vec2(300, 10), const Vec2(-20, 35)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.chartPosition)!;
        for (final to in path) {
          session.update(to);
          expectTheFigure(c);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
      }
      final centre = (c.byId('ball')! as GeoSphere).sphere3!.centre;
      for (final (id, path) in [
        ('a', [const Vec3(1, 0, 0), const Vec3(0, -1, 1)]),
        ('c', [const Vec3(0, 1, 0), const Vec3(1, 1, -1)]),
      ]) {
        final point = c.byId(id)! as PointOnSphere;
        final session = SphereSlideSession.start(c, point)!;
        for (final towards in path) {
          session.update(centre + towards);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
      }
      expect(c.holdsArcs, isFalse);
    });

    test('a drag of an end, undone, leaves the bytes it had', () {
      final decoded = decodeDocument(read());
      final c = decoded.construction;
      String bytes() => jsonEncode(
        encodeDocument(
          c,
          viewport: decoded.viewport,
          settings: decoded.settings,
        ),
      );
      final before = bytes();
      final centre = (c.byId('ball')! as GeoSphere).sphere3!.centre;
      for (final id in ['a', 'b', 'c']) {
        final session = SphereSlideSession.start(
          c,
          c.byId(id)! as PointOnSphere,
        )!;
        session.update(centre + const Vec3(1, 2, 3));
        final command = session.end()!;
        expect(bytes(), before);
        command.apply(c);
        expect(bytes(), isNot(before));
        command.undo(c);
        expect(bytes(), before);
      }
    });
  });
}

/// Intent 031, stage B: a triangle on a sphere.
void sphericalTriangleFixture() {
  final file = File('test/space_fixtures/spherical_triangle.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  SphericalTriangle triangle(Construction c) =>
      c.byId('t')! as SphericalTriangle;

  /// Everything the figure says of itself, wherever it has been dragged:
  /// the corners are the three points, the area is the excess times the
  /// squared radius, the angle at `a` is the kernel's, and the excess is
  /// the three angles less a half turn.
  void expectTheFigure(Construction c) {
    final t = triangle(c);
    final kernel = t.triangle!;
    final ball = (c.byId('ball')! as GeoSphere).sphere3!;
    final scale = 1e-9 * (ball.radius + ball.centre.norm);
    for (final (i, id) in ['a', 'b', 'c'].indexed) {
      final at = (c.byId(id)! as GeoPoint).spacePosition!;
      expect(t.corners[i].id, id);
      expect(
        (ball.centre + kernel.corners[i] * ball.radius).distanceTo(at),
        lessThan(scale),
      );
    }
    expect(kernel.radius, closeTo(ball.radius, scale));
    expect(
      (c.byId('ar')! as AreaMeasurement).value,
      closeTo(kernel.excess * ball.radius * ball.radius, scale * ball.radius),
    );
    expect(
      (c.byId('ang')! as ArcAngle).measure,
      closeTo(kernel.angleAt(0), 1e-9),
    );
    expect(
      kernel.angleAt(0) + kernel.angleAt(1) + kernel.angleAt(2) - math.pi,
      closeTo(kernel.excess, 1e-9),
    );
    expect((c.byId('tx')! as ExpressionText).renderedText, isNotNull);
  }

  group('spherical_triangle.rgl', () {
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
        buildSphericalTriangle(),
        viewport: decodeDocument(read()).viewport,
      );
      expect(jsonEncode(built), jsonEncode(read()));
    });

    test('reads as it was built, through session-level drags of the sphere '
        'and of the corners', () {
      final c = decodeDocument(read()).construction;
      expectTheFigure(c);
      for (final (id, path) in [
        ('o', [const Vec2(40, -30), const Vec2(-500, 900)]),
        ('r', [const Vec2(300, 10), const Vec2(-20, 35)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.chartPosition)!;
        for (final to in path) {
          session.update(to);
          expectTheFigure(c);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
      }
      final centre = (c.byId('ball')! as GeoSphere).sphere3!.centre;
      for (final (id, path) in [
        ('a', [const Vec3(1, 0, 0.2), const Vec3(0.3, -1, 1)]),
        ('c', [const Vec3(0, 1, 0), const Vec3(-1, 1, -1)]),
      ]) {
        final point = c.byId(id)! as PointOnSphere;
        final session = SphereSlideSession.start(c, point)!;
        for (final towards in path) {
          session.update(centre + towards);
        }
        session.end()!.apply(c);
        expectTheFigure(c);
      }
      expect(c.holdsArcs, isFalse);
    });

    test('a corner carried past the place opposite another leaves no '
        'inside while it is held, and the triangle is back when it is let '
        'go', () {
      final c = decodeDocument(read()).construction;
      final t = triangle(c);
      final ball = (c.byId('ball')! as GeoSphere).sphere3!;
      final b = (c.byId('b')! as GeoPoint).spacePosition! - ball.centre;
      final a = c.byId('a')! as PointOnSphere;
      final from = a.spacePosition! - ball.centre;
      // Round the great circle of a and b, away from b, through the
      // place opposite b and a little on.
      final side = b.cross(from).cross(b).normalizedOrNull!;
      final unit = b / b.norm;
      final session = SphereSlideSession.start(c, a)!;
      var lost = false;
      for (final degrees in [100, 140, 170, 179, 181, 190]) {
        final angle = degrees * math.pi / 180;
        session.update(
          ball.centre +
              (unit * math.cos(angle) + side * math.sin(angle)) * ball.radius,
        );
        if (degrees > 180) {
          expect(t.isDefined, isFalse, reason: '$degrees');
          expect((c.byId('ar')! as AreaMeasurement).value, isNull);
          lost = true;
        } else {
          expect(t.isDefined, isTrue, reason: '$degrees');
        }
      }
      expect(lost, isTrue);
      session.end()!.apply(c);
      expectTheFigure(c);
    });

    test('a drag of a corner, undone, leaves the bytes it had', () {
      final decoded = decodeDocument(read());
      final c = decoded.construction;
      String bytes() => jsonEncode(
        encodeDocument(
          c,
          viewport: decoded.viewport,
          settings: decoded.settings,
        ),
      );
      final before = bytes();
      final centre = (c.byId('ball')! as GeoSphere).sphere3!.centre;
      for (final id in ['a', 'b', 'c']) {
        final session = SphereSlideSession.start(
          c,
          c.byId(id)! as PointOnSphere,
        )!;
        session.update(centre + const Vec3(1, 2, 3));
        final command = session.end()!;
        expect(bytes(), before);
        command.apply(c);
        expect(bytes(), isNot(before));
        command.undo(c);
        expect(bytes(), before);
      }
    });
  });
}

/// Intent 019, stage B: what a circle meets a sphere and a plane in, on
/// the sphere's hidden cut and the plane's trace.
void circleMeetsFixture() {
  final file = File('test/space_fixtures/circle_meets.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  Vec3 at(Construction c, String id) =>
      (c.byId(id)! as GeoPoint).spacePosition!;

  /// Every meet that is there is on both of the things that meet.
  int expectTheFigure(Construction c) {
    var there = 0;
    bool shown(String id) {
      final is_ = c.byId(id)!.isDefined;
      there += is_ ? 1 : 0;
      return is_;
    }

    for (final id in ['s1', 's2', 'w1', 'w2']) {
      if (shown(id)) {
        expect(at(c, id).z.abs(), lessThan(1e-9), reason: id);
        expect(
          at(c, id).distanceTo(at(c, 'o')),
          closeTo(at(c, 'a').distanceTo(at(c, 'o')), 1e-6),
          reason: id,
        );
      }
    }
    for (final id in ['h1', 'h2']) {
      if (shown(id)) {
        expect(at(c, id).distanceTo(at(c, 'h')), closeTo(60, 1e-6));
      }
    }
    for (final id in ['s1', 's2', 'h1', 'h2']) {
      if (c.byId(id)!.isDefined) {
        expect(at(c, id).distanceTo(at(c, 'm')), closeTo(60, 1e-6), reason: id);
      }
    }
    final wall = (c.byId('wall')! as GeoPlane).frame!;
    for (final id in ['w1', 'w2', 'h1', 'h2']) {
      if (c.byId(id)!.isDefined) {
        expect(wall.heightOf(at(c, id)).abs(), lessThan(1e-6), reason: id);
      }
    }
    return there;
  }

  group('circle_meets.rgl', () {
    test('is a version 4 document, is what the builder builds, and the '
        'encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      final again = encodeDocument(
        decoded.construction,
        viewport: decoded.viewport,
        settings: decoded.settings,
      );
      expect(jsonEncode(again), jsonEncode(json));
      final built = encodeDocument(
        buildCircleMeets(),
        viewport: decoded.viewport,
      );
      expect(jsonEncode(built), jsonEncode(json));
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
      expect([
        for (final object in json['objects'] as List)
          (object as Map<String, dynamic>)['type'],
      ], contains('PlaneTraceLine'));
    });

    test('a trace on a plane of its own keeps both', () {
      final c = buildCircleMeets();
      final wall = c.byId('wall')! as GeoPlane;
      final level = ParallelPlane(
        id: 'level',
        through: c.byId('m')! as GeoPoint,
        reference: ThreePointPlane(
          id: 'ground',
          point1: c.byId('o')! as GeoPoint,
          point2: c.byId('a')! as GeoPoint,
          point3: c.byId('p')! as GeoPoint,
        ),
      );
      c
        ..add(level.reference)
        ..add(level);
      final trace = PlaneTraceLine(id: 'onto', plane: level, onto: wall);
      c
        ..add(trace)
        ..add(
          IntersectionPoint(
            id: 'x',
            curve1: c.byId('hoop')!,
            curve2: trace,
            branchIndex: 0,
          ),
        );
      final json = encodeDocument(c, viewport: const ViewportState());
      final back = decodeDocument(json).construction;
      final read = back.byId('onto')! as PlaneTraceLine;
      expect(read.plane.id, 'level');
      expect(read.onto!.id, 'wall');
      expect(read.projLine, trace.projLine);
    });

    test('the meets hold and keep their names through session-level drags, '
        'to where there are none and back', () {
      final c = decodeDocument(read()).construction;
      expect(expectTheFigure(c), 6);
      final before = {
        for (final id in ['s1', 's2', 'w1', 'w2', 'h1', 'h2']) id: at(c, id),
      };
      var fewest = 6;
      for (final (id, path) in [
        ('m', [const Vec2(120, 90), const Vec2(300, 200), const Vec2(50, 55)]),
        ('q', [const Vec2(80, 140), const Vec2(20, 140)]),
        ('o', [const Vec2(-90, 30), const Vec2(-40, -30), Vec2.zero]),
        ('h', [const Vec2(150, 60), const Vec2(150, -20)]),
      ]) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.chartPosition)!;
        for (final to in path) {
          session.update(to);
          final there = expectTheFigure(c);
          fewest = there < fewest ? there : fewest;
        }
        session.end()?.apply(c);
        expect(expectTheFigure(c), 6, reason: id);
        before.forEach(
          (name, p) =>
              expect(at(c, name).distanceTo(p), lessThan(1e-6), reason: name),
        );
      }
      expect(fewest, lessThan(4));
    });
  });
}

/// Intent 019, stage C: a cube and a regular tetrahedron, each with the
/// sphere around it and the one inside it.
void solidSpheresFixtures() {
  Sphere3? of(Construction c, String id) => (c.byId(id)! as GeoSphere).sphere3;

  for (final (name, build) in [
    ('cube_spheres', buildCubeSpheres),
    ('tetrahedron_spheres', buildTetrahedronSpheres),
  ]) {
    test('$name.rgl is a version 4 document, is what the builder builds, '
        'and the encoder says so again', () {
      final json = jsonDecode(
        File('test/space_fixtures/$name.rgl').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      final again = encodeDocument(
        decoded.construction,
        viewport: decoded.viewport,
        settings: decoded.settings,
      );
      expect(jsonEncode(again), jsonEncode(json));
      final built = encodeDocument(build(), viewport: decoded.viewport);
      expect(jsonEncode(built), jsonEncode(json));
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
      expect([
        for (final object in json['objects'] as List)
          (object as Map<String, dynamic>)['type'],
      ], containsAll(['CircumscribedSphere', 'InscribedSphere']));
    });
  }

  Construction read(String name) => decodeDocument(
    jsonDecode(File('test/space_fixtures/$name.rgl').readAsStringSync())
        as Map<String, dynamic>,
  ).construction;

  test('the cube keeps both spheres through session-level drags', () {
    final c = read('cube_spheres');
    void expectTheFigure() {
      final cube = c.objects.whereType<Prism>().single;
      final a = cube.spaceVertices![0].distanceTo(cube.spaceVertices![1]);
      expect(of(c, 'around')!.radius, closeTo(a * math.sqrt(3) / 2, 1e-9));
      expect(of(c, 'inside')!.radius, closeTo(a / 2, 1e-9));
    }

    expectTheFigure();
    expect(of(c, 'inside')!.radius, closeTo(60, 1e-12));
    final corner = c.objects.whereType<FreePoint>().last;
    final session = DragSession.start(c, corner, corner.chartPosition)!;
    for (var i = 1; i <= 40; i++) {
      session.update(Vec2(60 + 13.7 * i, -60 + 7.1 * i));
      expectTheFigure();
    }
    session.end()!.apply(c);
    expectTheFigure();
  });

  test('the tetrahedron has the radii of the closed forms, one centre, and '
      'both spheres wherever a corner is dragged', () {
    final c = read('tetrahedron_spheres');
    expect(of(c, 'around')!.radius, closeTo(30 * math.sqrt(6), 1e-11));
    expect(of(c, 'inside')!.radius, closeTo(10 * math.sqrt(6), 1e-11));
    Vec3 at(String id) => (c.byId(id)! as GeoPoint).spacePosition!;
    expect(at('o').distanceTo(at('i')), lessThan(1e-11));
    final corner = c.byId('b')! as FreePoint;
    final session = DragSession.start(c, corner, corner.chartPosition)!;
    for (var i = 1; i <= 60; i++) {
      session.update(Vec2(60 - 9.3 * i, -30 + 4.7 * i));
      for (final id in ['a', 'b', 'c', 'd']) {
        final sphere = of(c, 'around')!;
        expect(
          at(id).distanceTo(sphere.centre),
          closeTo(sphere.radius, 1e-9 * sphere.radius),
          reason: '$id at $i',
        );
      }
      final volume = c.objects.whereType<GeoPolyhedron>().single;
      // V = r S ⁄ 3.
      expect(
        of(c, 'inside')!.radius,
        closeTo(3 * volume.volume! / volume.surfaceArea!, 1e-9),
      );
    }
    session.end()!.apply(c);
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

/// Intent 017: the distances of a cube the Cube tool built, on corners
/// that do not round to parallel.
void cubeDistancesFixture() {
  final file = File('test/space_fixtures/cube_distances.rgl');
  Map<String, dynamic> read() =>
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  /// Every reading, for the cube as it stands in [c].
  void expectTheReadings(Construction c) {
    final corners = c.objects.whereType<GeoPolyhedron>().single.spaceVertices!;
    final side = corners[0].distanceTo(corners[1]);
    double valueOf(String id) => (c.byId(id)! as GeoMeasurement).value!;
    for (final id in [
      'ends',
      'sides02',
      'sides13',
      'topEdge',
      'baseEdge',
      'baseEdges',
    ]) {
      expect(valueOf(id), closeTo(side, 1e-9 * side), reason: id);
    }
    for (final id in ['uprights', 'across']) {
      expect(valueOf(id), closeTo(side * math.sqrt2, 1e-9 * side), reason: id);
    }
    expect(
      valueOf('corner'),
      closeTo(side * math.sqrt(6) / 3, 1e-9 * side),
      reason: 'a corner to a space diagonal not through it',
    );
    for (final object in c.objects) {
      expect(object.isDefined, isTrue, reason: object.id);
    }
  }

  group('cube_distances.rgl', () {
    test('is a version 4 document, what the builder builds, and the '
        'encoder says so again', () {
      final json = read();
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      for (final c in [decoded.construction, buildCubeDistances()]) {
        expect(
          jsonEncode(encodeDocument(c, viewport: decoded.viewport)),
          jsonEncode(json),
        );
      }
      final types = [
        for (final object in json['objects'] as List)
          (object as Map<String, dynamic>)['type'],
      ];
      expect(types.where((t) => t == 'PlaneDistanceMeasurement'), hasLength(3));
      expect(
        types.where((t) => t == 'LinePlaneDistanceMeasurement'),
        hasLength(2),
      );
      expect(
        types.where((t) => t == 'PointLineDistanceMeasurement'),
        hasLength(1),
      );
      expect(types.where((t) => t == 'FacePlane'), hasLength(6));
    });

    test('a build that does not know a kind refuses the file by its name', () {
      final json = read();
      for (final object in json['objects'] as List) {
        final map = object as Map<String, dynamic>;
        if (map['type'] == 'PlaneDistanceMeasurement') {
          map['type'] = 'KindOfALaterBuild';
        }
      }
      expect(
        () => decodeDocument(json),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('KindOfALaterBuild'),
          ),
        ),
      );
    });

    test('a planar document with a point\'s distance to a line is not a '
        'document of space', () {
      final c = Construction();
      final a = FreePoint(id: 'a', position: Vec2.zero);
      final b = FreePoint(id: 'b', position: const Vec2(4, 0));
      final p = FreePoint(id: 'p', position: const Vec2(1, 3));
      final l = Segment(id: 'l', point1: a, point2: b);
      for (final object in [
        a,
        b,
        p,
        l,
        PointLineDistanceMeasurement(id: 'x', point: p, line: l),
      ]) {
        c.add(object);
      }
      final json = encodeDocument(c, viewport: const ViewportState());
      expect(json['version'], 1);
      final back = decodeDocument(json).construction;
      expect((back.byId('x')! as GeoMeasurement).value, 3);
      expect(
        jsonEncode(encodeDocument(back, viewport: const ViewportState())),
        jsonEncode(json),
      );
    });

    test('reads the side between opposite faces, from an edge to the face '
        'opposite and between parallel edges, and a√6⁄3 from a corner to '
        'a space diagonal', () {
      expectTheReadings(decodeDocument(read()).construction);
    });

    test('and still does after a session-level drag of each free '
        'corner', () {
      final c = decodeDocument(read()).construction;
      final free = c.objects.whereType<FreePoint>().toList();
      expect(free, hasLength(2));
      for (final (corner, stops) in [
        (free[0], [const Vec2(-12.5, 33.3), const Vec2(-91.7, 5.13)]),
        (free[1], [const Vec2(140.2, -77.7), const Vec2(31.9, 88.01)]),
      ]) {
        final session = DragSession.start(c, corner, corner.position!)!;
        for (final to in stops) {
          session.update(to);
          expectTheReadings(c);
        }
        final command = session.end()!..apply(c);
        expectTheReadings(c);
        command.undo(c);
        expectTheReadings(c);
        command.apply(c);
        expectTheReadings(c);
      }
    });
  });
}

/// Intent 020: a cube's hexagon and a cone's triangle, with their
/// corners as points and their sides as segments.
void sectionPartsFixtures() {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('test/space_fixtures/$name.rgl').readAsStringSync())
          as Map<String, dynamic>;
  double valueOf(Construction c, String id) =>
      (c.byId(id)! as GeoMeasurement).value!;
  double lengthOf(Construction c, String id) {
    final side = c.byId(id)! as Segment;
    return side.point1.spacePosition!.distanceTo(side.point2.spacePosition!);
  }

  for (final (name, build, corners) in [
    ('cube_hexagon', buildCubeHexagon, 18),
    ('cone_axial_section', buildConeAxialSection, 8),
    ('u_prism_section', buildUPrismSection, 0),
  ]) {
    test('$name.rgl is a version 4 document, what the builder builds, and '
        'the encoder says so again', () {
      final json = read(name);
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      for (final c in [decoded.construction, build()]) {
        expect(
          jsonEncode(encodeDocument(c, viewport: decoded.viewport)),
          jsonEncode(json),
        );
      }
      for (final object in decoded.construction.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
      }
      expect(
        decoded.construction.objects.whereType<SectionCorner>(),
        hasLength(corners),
      );
    });
  }

  group('cube_hexagon.rgl', () {
    test('a regular hexagon: six corners on six edges, six sides of '
        'a√2⁄2 in six faces', () {
      final c = decodeDocument(read('cube_hexagon')).construction;
      final section = c.byId('hex')! as SectionPolygon;
      expect(section.sideCount, 6);
      const side = 60 * math.sqrt2;
      final names = <SectionCornerName>{};
      for (var k = 0; k < 6; k++) {
        final corner = c.byId('k$k')! as SectionCorner;
        expect(corner.name.place, SectionCornerPlace.edge);
        expect(names.add(corner.name), isTrue);
        expect(section.polygonVertices, contains(corner.position));
        expect(lengthOf(c, 'side$k'), closeTo(side, 1e-9));
        expect((c.byId('side${k}a')! as SectionCorner).isInternal, isTrue);
      }
      expect(valueOf(c, 'len'), closeTo(side, 1e-9));
      expect(valueOf(c, 'around'), closeTo(6 * side, 1e-9));
    });

    test('the cube made half again as large, every corner stays on the '
        'middle of its own edge and every side in its own face', () {
      final c = decodeDocument(read('cube_hexagon')).construction;
      final section = c.byId('hex')! as SectionPolygon;
      final cube = section.solid;
      final free = c.objects.whereType<FreePoint>().toList();
      expect(free, hasLength(2));
      final from = free[0].position!;
      c.moveFreePoint(free[1].id, from + (free[1].position! - from) * 1.5);
      expect(section.sideCount, 6);
      final vertices = cube.spaceVertices!;
      for (var k = 0; k < 6; k++) {
        final corner = c.byId('k$k')! as SectionCorner;
        final middle = (vertices[corner.name.a] + vertices[corner.name.b]) / 2;
        expect(corner.spacePosition!.distanceTo(middle), lessThan(1e-9));
        expect(lengthOf(c, 'side$k'), closeTo(90 * math.sqrt2, 1e-9));
        expect(valueOf(c, 'around'), closeTo(540 * math.sqrt2, 1e-9));
        final end = c.byId('side${k}a')! as SectionCorner;
        expect(
          cube.faceFrame(end.name.a)!.heightOf(end.spacePosition!).abs(),
          lessThan(1e-9),
        );
      }
    });
  });

  group('u_prism_section.rgl', () {
    test('a U prism cut across both arms: one section in two pieces, one '
        'area and one perimeter; lowered, the pieces join', () {
      final c = decodeDocument(read('u_prism_section')).construction;
      final section = c.byId('pieces')! as SectionPolygon;
      final slant = math.sqrt(1.25);
      expect(section.polygonLoops, hasLength(2));
      expect(section.polygonVertices, isNull);
      expect(valueOf(c, 'area'), closeTo(2 * 60 * 90 * slant, 1e-9));
      expect(valueOf(c, 'around'), closeTo(2 * (120 + 180 * slant), 1e-9));
      // The plane lowered 45 down the U: its two points on the ground
      // by a drag each, and the lifted one, which has no place in the
      // base plane for a planar drag to start from, by its foot.
      for (final id in ['w0', 'w1']) {
        final point = c.byId(id)! as FreePoint;
        final session = DragSession.start(c, point, point.position!)!
          ..update(Vec2(point.position!.x, 90));
        session.end()!.apply(c);
      }
      c.moveFreePoint('w2', const Vec2(-30, 45));
      expect(section.polygonLoops, hasLength(1));
      expect(section.polygonVertices, hasLength(8));
      // Two thirds of the height over the arms, a third over the bar.
      expect(valueOf(c, 'area'), closeTo((120 * 60 + 180 * 30) * slant, 1e-9));
    });
  });

  group('cone_axial_section.rgl', () {
    test('a triangle through the axis: the two lines of the side are the '
        'slant height, the third the diameter', () {
      final c = decodeDocument(read('cone_axial_section')).construction;
      final section = c.byId('tri')! as RoundSection;
      expect(section.cut!.kind, RoundCutKind.triangle);
      final slant = math.sqrt(80 * 80 + 160 * 160);
      expect(valueOf(c, 'slant0'), closeTo(slant, 1e-9));
      expect(valueOf(c, 'slant1'), closeTo(slant, 1e-9));
      expect(valueOf(c, 'across'), closeTo(160, 1e-9));
      expect(lengthOf(c, 'chord'), closeTo(160, 1e-9));
      expect(valueOf(c, 'around'), closeTo(160 + 2 * slant, 1e-9));
      // The rim corners are the ends of the diameter the plane stands on.
      final onRim = {
        for (final id in ['east', 'west'])
          (c.byId(id)! as GeoPoint).spacePosition!,
      };
      for (final id in ['r0', 'r1']) {
        final at = (c.byId(id)! as GeoPoint).spacePosition!;
        expect(onRim.any((p) => p.distanceTo(at) < 1e-9), isTrue);
      }
    });

    test('the apex raised, the slant follows; the plane turned off the '
        'axis, the sides stay sides of the section', () {
      final c = decodeDocument(read('cone_axial_section')).construction;
      c.setPointHeight('ka', 60);
      expect(valueOf(c, 'slant0'), closeTo(100, 1e-9));
      expect(valueOf(c, 'slant1'), closeTo(100, 1e-9));
      // One rim point round by a quarter: a chord, no longer a diameter,
      // and still a triangle through the apex.
      SetPointOnObjectParameterCommand(
        pointId: 'west',
        from: 0.4 + math.pi,
        to: 0.4 + math.pi / 2,
      ).apply(c);
      final section = c.byId('tri')! as RoundSection;
      expect(section.cut!.kind, RoundCutKind.triangle);
      expect(valueOf(c, 'across'), closeTo(80 * math.sqrt2, 1e-9));
      expect(valueOf(c, 'around'), closeTo(200 + 80 * math.sqrt2, 1e-9));
      expect(valueOf(c, 'slant0'), closeTo(100, 1e-9));
      expect(valueOf(c, 'slant1'), closeTo(100, 1e-9));
    });
  });
}

/// Intent 021: a cube's corner cut off and a pyramid's frustum, each as
/// the Cut tool leaves it.
void solidPartFixtures() {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('test/space_fixtures/$name.rgl').readAsStringSync())
          as Map<String, dynamic>;
  double valueOf(Construction c, String id) =>
      (c.byId(id)! as GeoMeasurement).value!;

  for (final (name, build, solid) in [
    ('cube_corner_cut', buildCubeCornerCut, 'c'),
    ('pyramid_frustum', buildPyramidFrustum, 'pyr'),
    ('cube_cut_twice', buildCubeCutTwice, 'c'),
  ]) {
    test('$name.rgl is a version 4 document, what the builder builds, and '
        'the encoder says so again; the solid and its edges are hidden '
        'and nothing else is', () {
      final json = read(name);
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      for (final c in [decoded.construction, build()]) {
        expect(
          jsonEncode(encodeDocument(c, viewport: decoded.viewport)),
          jsonEncode(json),
        );
      }
      final c = decoded.construction;
      for (final object in c.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
        // What a cut hid: the solid, its edges, and a part that was
        // cut again.
        final cutAway =
            object is Segment ||
            (object is GeoPolyhedron && object is! PolyhedronPart) ||
            c.objects.any(
              (o) => o is PolyhedronPart && identical(o.solid, object),
            );
        expect(object.attributes.visible, !cutAway, reason: object.id);
      }
      final cuts = c.objects.whereType<SectionPolygon>().length;
      expect(cuts, name == 'cube_cut_twice' ? 2 : 1);
      expect(c.objects.whereType<PolyhedronPart>(), hasLength(2 * cuts));
      expect(solid, isNotEmpty);
    });
  }

  test('cube_corner_cut.rgl: 1 : 5, and still 1 : 5 with the cube made '
      'half again as large', () {
    final c = decodeDocument(read('cube_corner_cut')).construction;
    const whole = 120.0 * 120 * 120;
    expect(valueOf(c, 'vc'), closeTo(whole / 6, 1e-6));
    expect(valueOf(c, 'vr'), closeTo(whole * 5 / 6, 1e-6));
    expect((c.byId('tri')! as SectionPolygon).sideCount, 3);
    final free = c.objects.whereType<FreePoint>().toList();
    expect(free, hasLength(2));
    final session = DragSession.start(c, free[1], free[1].position!)!;
    final from = free[0].position!;
    for (var k = 1; k <= 10; k++) {
      session.update(from + (free[1].position! - from) * (1 + 0.05 * k));
      expect(valueOf(c, 'vr') / valueOf(c, 'vc'), closeTo(5, 1e-9));
    }
    session.end()!.apply(c);
    expect(valueOf(c, 'vr') / valueOf(c, 'vc'), closeTo(5, 1e-9));
    expect(
      valueOf(c, 'vr') + valueOf(c, 'vc'),
      closeTo(c.objects.whereType<Prism>().single.volume!, 1e-6),
    );
    expect(valueOf(c, 'vc'), greaterThan(whole / 6 * 1.2));
  });

  test('cube_cut_twice.rgl: three parts that fill the cube, through a '
      'drag of each plane and of the cube', () {
    final c = decodeDocument(read('cube_cut_twice')).construction;
    final cube = c.objects.whereType<Prism>().single;
    double sum() => valueOf(c, 'vu') + valueOf(c, 'vn') + valueOf(c, 'vf');
    expect(valueOf(c, 'vu'), closeTo(1152000, 1e-6));
    expect(valueOf(c, 'vn'), closeTo(312000, 1e-6));
    expect(valueOf(c, 'vf'), closeTo(264000, 1e-6));
    expect((c.byId('wall')! as SectionPolygon).sideCount, 4);
    // The leaning plane's foot dragged across the cube: from all of the
    // slab on one side to all of it on the other.
    final foot = c.byId('b0')! as FreePoint;
    final other = c.byId('b1')! as FreePoint;
    final session = DragSession.start(c, foot, foot.position!)!;
    final from = foot.position!;
    for (var k = -8; k <= 8; k++) {
      session.update(from + Vec2(10.0 * k, 0));
      expect(sum(), closeTo(cube.volume!, 1e-6), reason: 'foot at $k');
    }
    session.end()!.apply(c);
    c.moveFreePoint('b1', other.position! + const Vec2(-35, 0));
    expect(sum(), closeTo(cube.volume!, 1e-6));
    // The level plane from under the cube to over it.
    for (final height in const [-10.0, 0.0, 15.0, 119.0, 120.0, 130.0, 70.0]) {
      for (final id in const ['a0', 'a1', 'a2']) {
        c.setFreePointHeight(id, height);
      }
      final parts = [
        for (final id in const ['vu', 'vn', 'vf'])
          (c.byId(id)! as GeoMeasurement).value ?? 0,
      ];
      expect(
        parts.reduce((a, b) => a + b),
        closeTo(cube.volume!, 1e-6),
        reason: 'level at $height',
      );
    }
    // And the cube itself made larger.
    final free = c.objects.whereType<FreePoint>().toList();
    c.moveFreePoint(
      free[1].id,
      free[0].position! + (free[1].position! - free[0].position!) * 1.4,
    );
    expect(cube.volume, closeTo(1728000 * 1.4 * 1.4 * 1.4, 1e-3));
    expect(sum(), closeTo(cube.volume!, 1e-6));
  });

  test('pyramid_frustum.rgl: 1 : 7 and the frustum\'s sides, and 1 : 7 '
      'through every drag of the apex and of a base corner', () {
    final c = decodeDocument(read('pyramid_frustum')).construction;
    const whole = 120.0 * 120 * 160 / 3;
    expect(valueOf(c, 'vt'), closeTo(whole / 8, 1e-6));
    expect(valueOf(c, 'vf'), closeTo(whole * 7 / 8, 1e-6));
    expect(valueOf(c, 'lat'), closeTo(4 * 90 * math.sqrt(7300), 1e-6));
    expect((c.byId('square')! as SectionPolygon).sideCount, 4);
    final pyramid = c.byId('pyr')! as Pyramid;
    // The plane is on the midpoints of the slant edges, so it stays at
    // half the height whatever the pyramid becomes.
    // A lifted point has no place in the base plane for a planar drag
    // to start from: the apex is moved by its foot.
    for (final to in const [Vec2(10, 95), Vec2(-140, 20), Vec2(200, 300)]) {
      c.moveFreePoint('apex', to);
      expect(valueOf(c, 'vf') / valueOf(c, 'vt'), closeTo(7, 1e-9));
      expect(
        valueOf(c, 'vf') + valueOf(c, 'vt'),
        closeTo(pyramid.volume!, 1e-6),
      );
    }
    c.moveFreePoint('apex', const Vec2(60, 60));
    final corner = c.byId('p2')! as FreePoint;
    final session = DragSession.start(c, corner, corner.position!)!;
    for (final to in const [Vec2(150, 90), Vec2(70, 70), Vec2(260, 10)]) {
      session.update(to);
      expect(valueOf(c, 'vf') / valueOf(c, 'vt'), closeTo(7, 1e-9));
      expect(
        valueOf(c, 'vf') + valueOf(c, 'vt'),
        closeTo(pyramid.volume!, 1e-6),
      );
    }
    final command = session.end()!..apply(c);
    expect(valueOf(c, 'vf') / valueOf(c, 'vt'), closeTo(7, 1e-9));
    command.undo(c);
    expect(valueOf(c, 'vf'), closeTo(whole * 7 / 8, 1e-6));
    command.apply(c);
    // The apex lowered: the parts follow.
    c.setFreePointHeight('apex', 40);
    expect(valueOf(c, 'vf') / valueOf(c, 'vt'), closeTo(7, 1e-9));
    // And lowered through the base. A part is one side of its plane,
    // and the plane's normal still points up: what is under the plane
    // is now the end with the apex, so the two have changed places and
    // still add up.
    c.setFreePointHeight('apex', -40);
    expect(valueOf(c, 'vt') / valueOf(c, 'vf'), closeTo(7, 1e-9));
    expect(valueOf(c, 'vf') + valueOf(c, 'vt'), closeTo(pyramid.volume!, 1e-6));
  });
}

/// Intent 021, stage C: a cone's frustum and a sphere's cap, as the Cut
/// tool makes them.
void roundPartFixtures() {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('test/space_fixtures/$name.rgl').readAsStringSync())
          as Map<String, dynamic>;
  double? valueOf(Construction c, String id) =>
      (c.byId(id)! as GeoMeasurement).value;

  for (final (name, build) in [
    ('cone_frustum', buildConeFrustum),
    ('sphere_cap', buildSphereCap),
  ]) {
    test('$name.rgl is a version 4 document, what the builder builds, and '
        'the encoder says so again; the solid and its base circle are '
        'hidden and nothing else is', () {
      final json = read(name);
      expect(json['version'], 4);
      final decoded = decodeDocument(json);
      for (final c in [decoded.construction, build()]) {
        expect(
          jsonEncode(encodeDocument(c, viewport: decoded.viewport)),
          jsonEncode(json),
        );
      }
      final c = decoded.construction;
      expect(hasSpaceContent(c.objects), isTrue);
      for (final object in c.objects) {
        expect(object.isDefined, isTrue, reason: object.id);
        final cutAway =
            (object is GeoRoundSolid && object is! RoundPart) ||
            c.objects.any((o) => o is Cone && identical(o.base, object));
        expect(object.attributes.visible, !cutAway, reason: object.id);
      }
      final parts = c.objects.whereType<RoundPart>().toList();
      expect(parts, hasLength(2));
      expect(parts[0].side, -parts[1].side);
      expect(parts[0].solid, same(parts[1].solid));
    });
  }

  test('cone_frustum.rgl: 1 : 7 under three quarters of the side; the two '
      'fill the cone through a drag of its radius, and with the plane '
      'at a quarter of the height the tip is 27 of 64', () {
    final c = decodeDocument(read('cone_frustum')).construction;
    final cone = c.byId('cone')! as Cone;
    const whole = math.pi * 60 * 60 * 160 / 3;
    expect(valueOf(c, 'vf'), closeTo(whole * 7 / 8, 1e-6));
    expect(valueOf(c, 'vt'), closeTo(whole / 8, 1e-6));
    final side = math.pi * 60 * math.sqrt(60 * 60 + 160 * 160);
    expect(valueOf(c, 'lat'), closeTo(side * 3 / 4, 1e-6));
    expect(valueOf(c, 'all'), closeTo(side * 3 / 4 + math.pi * 4500, 1e-6));
    final rim = c.byId('kr')! as FreePoint;
    final session = DragSession.start(c, rim, rim.position!)!;
    for (final to in const [Vec2(90, 0), Vec2(20, 30), Vec2(-150, 40)]) {
      session.update(to);
      // The plane stays at half the height: still 1 : 7.
      expect(valueOf(c, 'vf')! / valueOf(c, 'vt')!, closeTo(7, 1e-9));
      expect(
        valueOf(c, 'vf')! + valueOf(c, 'vt')!,
        closeTo(cone.volume!, 1e-6 * cone.volume!),
      );
    }
    session.end()!.apply(c);
    for (var i = 0; i < 3; i++) {
      c.setFreePointHeight('level$i', 40);
    }
    expect(valueOf(c, 'vt')! / cone.volume!, closeTo(27 / 64, 1e-9));
    // The plane over the apex: no tip, and nothing said of it.
    for (var i = 0; i < 3; i++) {
      c.setFreePointHeight('level$i', 170);
    }
    expect(valueOf(c, 'vt'), isNull);
    expect(valueOf(c, 'vf'), closeTo(cone.volume!, 1e-6 * cone.volume!));
  });

  test('sphere_cap.rgl: a cap 40 high, and the two fill the sphere through '
      'a drag of its radius, down to a sphere the plane misses', () {
    final c = decodeDocument(read('sphere_cap')).construction;
    final sphere = c.byId('sphere')! as GeoRoundSolid;
    expect(valueOf(c, 'vc'), closeTo(math.pi * 1600 * 260 / 3, 1e-6));
    expect(valueOf(c, 'ac'), closeTo(math.pi * 8000, 1e-6));
    expect(
      valueOf(c, 'vc')! + valueOf(c, 'vr')!,
      closeTo(sphere.volume!, 1e-6),
    );
    final through = c.byId('sr')! as FreePoint;
    final session = DragSession.start(c, through, through.position!)!;
    for (final to in const [Vec2(140, 0), Vec2(50, 60), Vec2(61, 0)]) {
      session.update(to);
      final r = to.norm;
      final h = r - 60;
      expect(
        valueOf(c, 'vc'),
        closeTo(math.pi * h * h * (3 * r - h) / 3, 1e-6),
      );
      expect(
        valueOf(c, 'vc')! + valueOf(c, 'vr')!,
        closeTo(sphere.volume!, 1e-6 * sphere.volume!),
      );
    }
    session.update(const Vec2(50, 0));
    expect(valueOf(c, 'vc'), isNull);
    expect(valueOf(c, 'vr'), closeTo(sphere.volume!, 1e-6));
    session.end()!.apply(c);
    expect(valueOf(c, 'vc'), isNull);
  });
}
