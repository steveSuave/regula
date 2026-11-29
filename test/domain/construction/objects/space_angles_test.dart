// Intent 004, milestone 4: angles of space.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/dihedral_angle.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_plane_angle.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/space_line_angle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/math/angle_geometry.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';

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

  setUp(() {
    ids = 0;
    c = Construction();
  });

  group('VertexAngle', () {
    test('in a sheet is what it was, and has no space value', () {
      final a = point('a', 3, 0);
      final v = point('v', 0, 0);
      final b = point('b', -1, -2);
      final angle = added(VertexAngle(id: 'x', arm1: a, vertex: v, arm2: b));
      final chart = AngleGeometry.fromRays(
        const Vec2(3, 0),
        Vec2.zero,
        const Vec2(-1, -2),
      )!;
      expect(angle.angle!.sweep, chart.sweep);
      expect(angle.measure, chart.measure);
      expect(angle.measure, greaterThan(math.pi));
      expect(angle.spaceAngle, isNull);
    });

    test('with a point lifted is the angle between the rays in space', () {
      final a = point('a', 1, 0);
      final v = point('v', 0, 0);
      final b = point('b', 0, 0, 1);
      final angle = added(VertexAngle(id: 'x', arm1: a, vertex: v, arm2: b));
      expect(angle.angle, isNull);
      expect(angle.isDefined, isTrue);
      final space = angle.spaceAngle!;
      expect(space.vertex, Vec3.zero);
      expect(space.arm1, const Vec3(1, 0, 0));
      expect(space.arm2, const Vec3(0, 0, 1));
      expect(angle.measure, math.pi / 2);
    });

    test('a reflex reading is its other side while a point is off the '
        'sheet, and returns with it', () {
      final a = point('a', 3, 0);
      final v = point('v', 0, 0);
      final b = point('b', 0, -3);
      final angle = added(VertexAngle(id: 'x', arm1: a, vertex: v, arm2: b));
      expect(angle.measure, closeTo(3 * math.pi / 2, 1e-12));
      c.setFreePointHeight('a', 1e-9);
      expect(angle.angle, isNull);
      expect(angle.measure, closeTo(math.pi / 2, 1e-9));
      c.setFreePointHeight('a', 0);
      expect(angle.spaceAngle, isNull);
      expect(angle.measure, closeTo(3 * math.pi / 2, 1e-12));
    });

    test('a planar degeneracy stays undefined', () {
      final a = point('a', 0, 0);
      final v = point('v', 0, 0);
      final b = point('b', 1, 0);
      final angle = added(VertexAngle(id: 'x', arm1: a, vertex: v, arm2: b));
      expect(angle.isDefined, isFalse);
      expect(angle.spaceAngle, isNull);
    });

    test('an arm lifted onto the vertex is undefined in space too', () {
      final a = point('a', 0, 0, 1);
      final v = point('v', 0, 0, 1);
      final b = point('b', 1, 0);
      final angle = added(VertexAngle(id: 'x', arm1: a, vertex: v, arm2: b));
      expect(angle.isDefined, isFalse);
    });

    test('reads points of two sheets', () {
      final p = point('p', 0, 0);
      final q = point('q', 4, 0);
      final r = point('r', 0, 0, 4);
      final wall = added(
        ThreePointPlane(id: 'w', point1: p, point2: q, point3: r),
      );
      final inWall = added(
        FreePoint(id: 'm', position: const Vec2(0, 3), plane: wall),
      );
      final floor = point('f', 0, 5);
      final angle = added(
        VertexAngle(id: 'x', arm1: inWall, vertex: p, arm2: floor),
      );
      expect(angle.sheet.exists, isFalse);
      expect(angle.measure, closeTo(math.pi / 2, 1e-12));
    });

    test('∠OAC of the square pyramid with equilateral faces is 45°', () {
      final a = point('a', 0, 0);
      final cc = point('c', 2, 2);
      final o = point('o', 1, 1, math.sqrt2);
      final angle = added(VertexAngle(id: 'x', arm1: o, vertex: a, arm2: cc));
      expect(angle.measure, closeTo(math.pi / 4, 1e-15));
    });
  });

  group('on a cube', () {
    late Prism cube;
    late List<GeoPoint> corners;

    Segment edge(int i, int j) =>
        added(Segment(id: newId(), point1: corners[i], point2: corners[j]));

    FacePlane face(int f) =>
        added(FacePlane(id: newId(), solid: cube, face: f));

    // Corners 0–3 the base, counter-clockwise from the origin, side 4;
    // 4–7 over them. Face 0 the base, 1 the lid, 2 + i the side over
    // base edge i.
    setUp(() {
      final tool = CubeTool(newId: newId)
        ..onInput(ToolInput(Vec2.zero, objects: c.objects));
      (tool.onInput(
        ToolInput(const Vec2(4, 0), objects: c.objects),
      ) as ToolCommitted).command.apply(c);
      cube = c.objects.whereType<Prism>().single;
      corners = [
        ...cube.base,
        cube.top,
        ...c.objects.whereType<TranslatedPoint>().where(
          (t) => identical(t.vectorTo, cube.top),
        ),
      ];
      // A cube from rotations is a cube to the last bit, not exactly.
      expect(
        corners[6].spacePosition!.distanceTo(const Vec3(4, 4, 4)),
        lessThan(1e-12),
      );
    });

    group('SpaceLineAngle', () {
      test('skew edges: a right angle, marked on the first line at the '
          'foot of the common perpendicular', () {
        final l = edge(0, 1);
        final m = edge(5, 6);
        final angle = added(SpaceLineAngle(id: 'x', line1: l, line2: m));
        expect(angle.angle, isNull);
        expect(angle.measure, closeTo(math.pi / 2, 1e-15));
        final space = angle.spaceAngle!;
        expect(space.vertex.distanceTo(const Vec3(4, 0, 0)), lessThan(1e-12));
        expect(space.arm1.cross(const Vec3(1, 0, 0)).norm, lessThan(1e-12));
        expect(space.arm2.cross(const Vec3(0, 1, 0)).norm, lessThan(1e-12));
      });

      test('a body diagonal and a skew face diagonal', () {
        final diagonal = edge(0, 6);
        final across = edge(1, 3);
        final angle = added(
          SpaceLineAngle(id: 'x', line1: diagonal, line2: across),
        );
        expect(angle.measure, closeTo(math.pi / 2, 1e-12));
      });

      test('lines that meet are marked where they meet, acute', () {
        final diagonal = edge(0, 6);
        final e = edge(6, 7);
        final angle = added(SpaceLineAngle(id: 'x', line1: diagonal, line2: e));
        expect(
          angle.spaceAngle!.vertex.distanceTo(const Vec3(4, 4, 4)),
          lessThan(1e-9),
        );
        expect(angle.measure, closeTo(math.atan(math.sqrt2), 1e-12));
      });

      test('exactly parallel lines have no angle, and get one back', () {
        final a = point('a', 0, 0);
        final b = point('b', 1, 0);
        final p = point('p', 0, 3, 2);
        final q = point('q', 1, 3, 2);
        final l = added(LineThroughTwoPoints(id: 'l', point1: a, point2: b));
        final m = added(LineThroughTwoPoints(id: 'm', point1: p, point2: q));
        final angle = added(SpaceLineAngle(id: 'x', line1: l, line2: m));
        expect(angle.isDefined, isFalse);
        c.moveFreePoint('q', const Vec2(1, 4));
        expect(angle.isDefined, isTrue);
        expect(angle.measure, closeTo(math.pi / 4, 1e-12));
        c.moveFreePoint('q', const Vec2(1, 3));
        expect(angle.isDefined, isFalse);
      });

      test('follows a drag of the cube', () {
        final diagonal = edge(0, 6);
        final e = edge(0, 1);
        final angle = added(SpaceLineAngle(id: 'x', line1: diagonal, line2: e));
        final before = angle.measure!;
        c.moveFreePoint(corners[1].id, const Vec2(1, 7));
        expect(angle.measure, closeTo(before, 1e-12));
        expect(before, closeTo(math.atan(math.sqrt2), 1e-12));
      });
    });

    group('LinePlaneAngle', () {
      test('a body diagonal with the base, marked where it lands', () {
        final diagonal = edge(6, 0);
        final angle = added(
          LinePlaneAngle(id: 'x', line: diagonal, plane: face(0)),
        );
        expect(angle.measure, closeTo(math.atan(1 / math.sqrt2), 1e-12));
        final space = angle.spaceAngle!;
        expect(space.vertex.distanceTo(Vec3.zero), lessThan(1e-9));
        // The second arm is the first one's foot in the plane.
        expect(space.arm2.z.abs(), lessThan(1e-12));
        expect(space.arm1.dot(space.arm2), greaterThan(0));
      });

      test('an upright edge reads a right angle, with an arm in the '
          'plane', () {
        final upright = edge(1, 5);
        final base = face(0);
        final angle = added(
          LinePlaneAngle(id: 'x', line: upright, plane: base),
        );
        expect(angle.measure, closeTo(math.pi / 2, 1e-12));
        expect(
          angle.spaceAngle!.vertex.distanceTo(const Vec3(4, 0, 0)),
          lessThan(1e-12),
        );
      });

      test('an exact normal has no foot, and takes the plane\'s own axis '
          'for its arm', () {
        final a = point('a', 0, 0);
        final b = point('b', 1, 0);
        final d = point('d', 0, 1);
        final up = point('u', 0, 0, 3);
        final floor = added(
          ThreePointPlane(id: 'p', point1: a, point2: b, point3: d),
        );
        final normal = added(Segment(id: 's', point1: a, point2: up));
        final angle = added(
          LinePlaneAngle(id: 'x', line: normal, plane: floor),
        );
        expect(angle.measure, math.pi / 2);
        expect(angle.spaceAngle!.arm2, floor.frame!.u);
      });

      test('a line parallel to the plane, or in it, has no angle', () {
        final a = point('a', 0, 0);
        final b = point('b', 1, 0);
        final d = point('d', 0, 1);
        final p = point('p', 0, 0, 2);
        final q = point('q', 1, 1, 2);
        final floor = added(
          ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
        );
        final above = added(
          LinePlaneAngle(
            id: 'x',
            line: added(Segment(id: 's', point1: p, point2: q)),
            plane: floor,
          ),
        );
        final within = added(
          LinePlaneAngle(
            id: 'y',
            line: added(Segment(id: 't', point1: a, point2: b)),
            plane: floor,
          ),
        );
        expect(above.isDefined, isFalse);
        expect(within.isDefined, isFalse);
        c.setFreePointHeight('q', 3);
        expect(above.isDefined, isTrue);
      });

      test('with a plane through three points', () {
        final cut = added(
          ThreePointPlane(
            id: 'p',
            point1: corners[0],
            point2: corners[1],
            point3: corners[6],
          ),
        );
        // The plane through an edge and the opposite edge of the lid
        // stands at 45° to every upright edge.
        final angle = added(
          LinePlaneAngle(id: 'x', line: edge(2, 6), plane: cut),
        );
        expect(angle.measure, closeTo(math.pi / 4, 1e-12));
      });
    });

    group('DihedralAngle', () {
      test('two faces that share an edge: a right angle on that edge, '
          'for the wedge the cube fills', () {
        final base = face(0);
        final side = face(2);
        final angle = added(
          DihedralAngle.near(
            id: 'x',
            plane1: base,
            plane2: side,
            towards1: base.labelAnchor,
            towards2: side.labelAnchor,
          ),
        );
        expect(angle.measure, closeTo(math.pi / 2, 1e-12));
        final space = angle.spaceAngle!;
        // On the shared edge, at its middle.
        expect(space.vertex.distanceTo(const Vec3(2, 0, 0)), lessThan(1e-9));
        // Each arm points into its own face.
        expect(space.arm1.closeTo(const Vec3(0, 1, 0), 1e-12), isTrue);
        expect(space.arm2.closeTo(const Vec3(0, 0, 1), 1e-12), isTrue);
      });

      test('a face and a diagonal plane: the four sign pairs are the '
          'wedge and its supplement', () {
        final base = face(0);
        final cut = added(
          ThreePointPlane(
            id: 'p',
            point1: corners[0],
            point2: corners[1],
            point3: corners[6],
          ),
        );
        double read(int s1, int s2) => DihedralAngle(
          id: newId(),
          plane1: base,
          plane2: cut,
          side1: s1,
          side2: s2,
        ).measure!;
        final theta = read(1, 1);
        expect(math.min(theta, math.pi - theta), closeTo(math.pi / 4, 1e-12));
        expect(read(-1, -1), closeTo(theta, 1e-12));
        expect(read(1, -1), closeTo(math.pi - theta, 1e-12));
        expect(read(-1, 1), closeTo(math.pi - theta, 1e-12));
      });

      test('near takes the wedge that holds the two points', () {
        final base = face(0);
        final cut = added(
          ThreePointPlane(
            id: 'p',
            point1: corners[0],
            point2: corners[1],
            point3: corners[6],
          ),
        );
        // Inside the cube, between the base and the cut: 45°.
        final inside = DihedralAngle.near(
          id: 'x',
          plane1: base,
          plane2: cut,
          towards1: const Vec3(2, 2, 0),
          towards2: const Vec3(2, 2, 2),
        );
        expect(inside.measure, closeTo(math.pi / 4, 1e-12));
        // The base on the far side of the shared edge: 135°.
        final outside = DihedralAngle.near(
          id: 'y',
          plane1: base,
          plane2: cut,
          towards1: const Vec3(2, -2, 0),
          towards2: const Vec3(2, 2, 2),
        );
        expect(outside.measure, closeTo(3 * math.pi / 4, 1e-12));
      });

      test('parallel planes have no dihedral angle', () {
        final floor = added(
          ThreePointPlane(
            id: 'f',
            point1: point('a', 0, 0),
            point2: point('b', 1, 0),
            point3: point('d', 0, 1),
          ),
        );
        final ceiling = added(
          ThreePointPlane(
            id: 'g',
            point1: point('p', 0, 0, 2),
            point2: point('q', 1, 0, 2),
            point3: point('r', 0, 1, 2),
          ),
        );
        final angle = added(
          DihedralAngle(id: 'x', plane1: floor, plane2: ceiling),
        );
        expect(angle.isDefined, isFalse);
        c.setFreePointHeight('r', 3);
        expect(angle.measure, closeTo(math.pi / 4, 1e-12));
      });

      test('follows a drag, and is gone while the solid is', () {
        final angle = added(
          DihedralAngle(id: 'x', plane1: face(0), plane2: face(2)),
        );
        c.moveFreePoint(corners[1].id, const Vec2(1, 7));
        expect(angle.measure, closeTo(math.pi / 2, 1e-12));
        c.setFreePointHeight(corners[0].id, 1);
        expect(angle.isDefined, isFalse);
        c.setFreePointHeight(corners[0].id, 0);
        expect(angle.measure, closeTo(math.pi / 2, 1e-12));
      });

      test('refuses a side that is not a sign', () {
        expect(
          () => DihedralAngle(
            id: 'x',
            plane1: face(0),
            plane2: face(2),
            side1: 2,
          ),
          throwsArgumentError,
        );
      });
    });
  });
}
