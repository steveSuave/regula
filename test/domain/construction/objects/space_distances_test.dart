// Intent 004, milestone 4: distances in space.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/line_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/point_line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/point_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/absolute.dart';
import 'package:regula/domain/tools/drag_session.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';

import '../../../kitchen_sink.dart';

void main() {
  late Construction c;

  FreePoint point(String id, double x, double y, [double height = 0]) {
    final p = FreePoint(id: id, position: Vec2(x, y), height: height);
    c.add(p);
    return p;
  }

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  setUp(() => c = Construction());

  group('DistanceMeasurement', () {
    test('in a sheet is what it was, and has no space anchor', () {
      final a = point('a', 1, 2);
      final b = point('b', 4, 6);
      final d = added(DistanceMeasurement(id: 'd', point1: a, point2: b));
      expect(d.value, const Vec2(1, 2).distanceTo(const Vec2(4, 6)));
      expect(d.anchor, const Vec2(1, 2).lerp(const Vec2(4, 6), 0.5));
      expect(d.spaceAnchor, isNull);
      expect(d.witness, isNull);
    });

    test('with an end lifted is the distance in space, at the midpoint in '
        'space, and comes back to the sheet with the point', () {
      final a = point('a', 0, 0);
      final b = point('b', 3, 0, 4);
      final d = added(DistanceMeasurement(id: 'd', point1: a, point2: b));
      expect(d.anchor, isNull);
      expect(d.isDefined, isTrue);
      expect(d.value, 5);
      expect(d.spaceAnchor, const Vec3(1.5, 0, 2));
      expect(d.witness, isNull, reason: 'the two points say it');
      c.setFreePointHeight('b', 0);
      expect(d.spaceAnchor, isNull);
      expect(d.value, 3);
      expect(d.anchor, const Vec2(1.5, 0));
    });

    test('does not jump as a point leaves its plane', () {
      final a = point('a', 0, 0);
      final b = point('b', 3, 4);
      final d = added(DistanceMeasurement(id: 'd', point1: a, point2: b));
      c.setFreePointHeight('b', 1e-9);
      expect(d.value, closeTo(5, 1e-12));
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
      final floor = point('f', 0, 4);
      final d = added(
        DistanceMeasurement(id: 'd', point1: inWall, point2: floor),
      );
      expect(d.sheet.exists, isFalse);
      expect(d.value, closeTo(5, 1e-12));
    });

    test('a planar degeneracy stays what it was', () {
      final a = point('a', 2, 2);
      final b = point('b', 2, 2);
      final d = added(DistanceMeasurement(id: 'd', point1: a, point2: b));
      expect(d.value, 0);
      expect(d.anchor, const Vec2(2, 2));
    });
  });

  group('PointPlaneDistanceMeasurement', () {
    late ThreePointPlane floor;

    setUp(() {
      floor = added(
        ThreePointPlane(
          id: 'f',
          point1: point('a', 0, 0),
          point2: point('b', 1, 0),
          point3: point('d', 0, 1),
        ),
      );
    });

    test('is the length of the perpendicular, whose foot it shows', () {
      final p = point('p', 3, 4, 5);
      final d = added(
        PointPlaneDistanceMeasurement(id: 'x', point: p, plane: floor),
      );
      expect(d.value, 5);
      expect(d.anchor, isNull);
      expect(d.witness, (const Vec3(3, 4, 5), const Vec3(3, 4, 0)));
      expect(d.spaceAnchor, const Vec3(3, 4, 2.5));
      expect(d.sheet.exists, isFalse);
    });

    test('is the same on either side of the plane', () {
      final p = point('p', 3, 4, -5);
      final d = added(
        PointPlaneDistanceMeasurement(id: 'x', point: p, plane: floor),
      );
      expect(d.value, 5);
    });

    test('a point in the plane reads 0 and stays defined', () {
      final p = point('p', 3, 4);
      final d = added(
        PointPlaneDistanceMeasurement(id: 'x', point: p, plane: floor),
      );
      expect(d.value, 0);
      expect(d.isDefined, isTrue);
    });

    test('follows the plane as it tilts, and goes with it', () {
      final p = point('p', 0, 0, 2);
      final d = added(
        PointPlaneDistanceMeasurement(id: 'x', point: p, plane: floor),
      );
      // The plane through (0,0,0), (1,0,0) and (0,1,1): at 45° about x.
      c.setFreePointHeight('d', 1);
      expect(d.value, closeTo(math.sqrt2, 1e-12));
      // Collapsed: three points in a line.
      c.setFreePointHeight('d', 0);
      c.moveFreePoint('d', const Vec2(2, 0));
      expect(d.isDefined, isFalse);
    });

    test('to a face of the intent\'s pyramid: a vertex of the base is '
        '√(2/3) of a side from the face opposite', () {
      final a = point('pa', 0, 0);
      final b = point('pb', 2, 0);
      final cc = point('pc', 2, 2);
      final dd = point('pd', 0, 2);
      final o = point('po', 1, 1, math.sqrt2);
      final pyramid = added(Pyramid(id: 'py', base: [a, b, cc, dd], apex: o));
      final obc = added(FacePlane(id: 'fp', solid: pyramid, face: 2));
      final d = added(
        PointPlaneDistanceMeasurement(id: 'x', point: a, plane: obc),
      );
      expect(d.value, closeTo(2 * math.sqrt(2 / 3), 1e-12));
      final height = added(
        PointPlaneDistanceMeasurement(
          id: 'h',
          point: o,
          plane: added(FacePlane(id: 'fb', solid: pyramid, face: 0)),
        ),
      );
      expect(height.value, closeTo(math.sqrt2, 1e-12));
    });
  });

  group('LineDistanceMeasurement', () {
    test('skew lines: the common perpendicular, with the value at its '
        'middle', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 4, 0)),
      );
      final m = added(
        Segment(
          id: 'm',
          point1: point('p', 1, -2, 3),
          point2: point('q', 1, 5, 3),
        ),
      );
      final d = added(LineDistanceMeasurement(id: 'x', line1: l, line2: m));
      expect(d.value, closeTo(3, 1e-12));
      final (from, to) = d.witness!;
      expect(from.distanceTo(const Vec3(1, 0, 0)), lessThan(1e-12));
      expect(to.distanceTo(const Vec3(1, 0, 3)), lessThan(1e-12));
      expect(d.spaceAnchor!.distanceTo(const Vec3(1, 0, 1.5)), lessThan(1e-12));
      expect(d.anchor, isNull);
    });

    test('measures carriers: the feet need not be on what is drawn', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 1, 0)),
      );
      final m = added(
        Segment(
          id: 'm',
          point1: point('p', 9, 1, 2),
          point2: point('q', 9, 2, 2),
        ),
      );
      final d = added(LineDistanceMeasurement(id: 'x', line1: l, line2: m));
      expect(d.value, closeTo(2, 1e-12));
      expect(d.witness!.$1.distanceTo(const Vec3(9, 0, 0)), lessThan(1e-12));
    });

    test('lines that meet are at 0', () {
      final a = point('a', 0, 0);
      final l = added(Segment(id: 'l', point1: a, point2: point('b', 4, 0)));
      final m = added(Segment(id: 'm', point1: a, point2: point('q', 1, 1, 3)));
      final d = added(LineDistanceMeasurement(id: 'x', line1: l, line2: m));
      expect(d.value, closeTo(0, 1e-12));
      expect(d.isDefined, isTrue);
    });

    test('exactly parallel lines read the gap; a hair from parallel they '
        'read how close they really get', () {
      final l = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', 0, 0),
          point2: point('b', 1, 0),
        ),
      );
      final m = added(
        LineThroughTwoPoints(
          id: 'm',
          point1: point('p', 0, 3, 4),
          point2: point('q', 1, 3, 4),
        ),
      );
      final d = added(LineDistanceMeasurement(id: 'x', line1: l, line2: m));
      expect(d.value, closeTo(5, 1e-12));
      // Turned by a hair in its own horizontal plane: the two lines now
      // pass over one another far away, 4 apart, and that is the answer.
      c.moveFreePoint('q', const Vec2(1, 3 + 1e-6));
      expect(d.value, closeTo(4, 1e-6));
      expect(d.witness!.$1.x.abs(), greaterThan(1e6));
      c.moveFreePoint('q', const Vec2(1, 3));
      expect(d.value, closeTo(5, 1e-12));
    });

    test('is undefined while a line is', () {
      final a = point('a', 0, 0);
      final l = added(Segment(id: 'l', point1: a, point2: point('b', 0, 0)));
      final m = added(
        Segment(
          id: 'm',
          point1: point('p', 1, 1, 1),
          point2: point('q', 2, 1, 1),
        ),
      );
      final d = added(LineDistanceMeasurement(id: 'x', line1: l, line2: m));
      expect(d.isDefined, isFalse);
      c.moveFreePoint('b', const Vec2(0, 5));
      expect(d.value, closeTo(1, 1e-12));
    });
  });

  group('on the intent\'s pyramid', () {
    void expectTheReadings(Construction c, double side) {
      double read(String id) => (c.byId(id)! as GeoMeasurement).value!;
      expect(read('slant'), closeTo(side, 1e-9));
      expect(read('height'), closeTo(side / math.sqrt2, 1e-9));
      expect(read('toFace'), closeTo(side * math.sqrt(2 / 3), 1e-9));
      expect(read('skewGap'), closeTo(side * math.sqrt(2 / 3), 1e-9));
    }

    test('the slant edge, the height, a corner to the face across, and two '
        'skew edges', () {
      final c = buildSpaceQuantities();
      expectTheReadings(c, 200);
      // The height's witness drops from the apex to the centre of the
      // base.
      final (from, to) = (c.byId('height')! as GeoMeasurement).witness!;
      expect(
        from.distanceTo(const Vec3(100, 100, 100 * math.sqrt2)),
        lessThan(1e-9),
      );
      expect(to.distanceTo(const Vec3(100, 100, 0)), lessThan(1e-9));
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

  // Intent 017.
  group('PointLineDistanceMeasurement', () {
    test('in a sheet: the perpendicular, drawn in the sheet', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 4, 0)),
      );
      final p = point('p', 1, 3);
      final d = added(PointLineDistanceMeasurement(id: 'x', point: p, line: l));
      expect(d.value, 3);
      expect(d.sheetWitness, (const Vec2(1, 3), const Vec2(1, 0)));
      expect(d.anchor, const Vec2(1, 1.5));
      expect(d.witness, isNull);
      expect(d.spaceAnchor, isNull);
      expect(d.sheet, Sheet.base);
    });

    test('the line is its carrier: the foot can lie off the segment', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 4, 0)),
      );
      final d = added(
        PointLineDistanceMeasurement(id: 'x', point: point('p', 9, 2), line: l),
      );
      expect(d.value, 2);
      expect(d.sheetWitness!.$2, const Vec2(9, 0));
    });

    test('a point on the line reads 0 and stays defined', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 4, 0)),
      );
      final d = added(
        PointLineDistanceMeasurement(id: 'x', point: point('p', 1, 0), line: l),
      );
      expect(d.value, 0);
      expect(d.isDefined, isTrue);
    });

    test('with the point lifted it is read in space, does not jump, and '
        'comes back to the sheet with the point', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 4, 0)),
      );
      final p = point('p', 1, 3);
      final d = added(PointLineDistanceMeasurement(id: 'x', point: p, line: l));
      c.setFreePointHeight('p', 1e-9);
      expect(d.value, closeTo(3, 1e-12));
      c.setFreePointHeight('p', 4);
      expect(d.value, closeTo(5, 1e-12));
      expect(d.anchor, isNull);
      expect(d.sheetWitness, isNull);
      expect(d.witness, (const Vec3(1, 3, 4), const Vec3(1, 0, 0)));
      expect(d.spaceAnchor, const Vec3(1, 1.5, 2));
      c.setFreePointHeight('p', 0);
      expect(d.value, 3);
      expect(d.anchor, const Vec2(1, 1.5));
      expect(d.witness, isNull);
    });

    test('to a line of space', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 0, 0, 5)),
      );
      final d = added(
        PointLineDistanceMeasurement(
          id: 'x',
          point: point('p', 3, 4, 2),
          line: l,
        ),
      );
      expect(d.value, closeTo(5, 1e-12));
      expect(d.witness!.$2.distanceTo(const Vec3(0, 0, 2)), lessThan(1e-12));
    });

    test('is undefined in another geometry, and while the line is', () {
      final a = point('a', 0, 0);
      final b = point('b', 4, 0);
      final l = added(Segment(id: 'l', point1: a, point2: b));
      final d = added(
        PointLineDistanceMeasurement(id: 'x', point: point('p', 1, 3), line: l),
      );
      d.recompute(Absolute.hyperbolic);
      expect(d.isDefined, isFalse);
      d.recompute();
      expect(d.isDefined, isTrue);
      c.moveFreePoint('b', Vec2.zero);
      expect(d.isDefined, isFalse);
      c.moveFreePoint('b', const Vec2(4, 0));
      expect(d.value, 3);
    });
  });

  group('PlaneDistanceMeasurement', () {
    ThreePointPlane level(String id, double height) => added(
      ThreePointPlane(
        id: id,
        point1: point('${id}1', 0, 0, height),
        point2: point('${id}2', 1, 0, height),
        point3: point('${id}3', 0, 1, height),
      ),
    );

    test('parallel planes: the gap, and the perpendicular it is', () {
      final d = added(
        PlaneDistanceMeasurement(
          id: 'x',
          plane1: level('f', 0),
          plane2: level('g', 3),
        ),
      );
      expect(d.value, 3);
      final (from, to) = d.witness!;
      expect(from.z, 3);
      expect(to, Vec3(from.x, from.y, 0));
      expect(d.spaceAnchor, (from + to) * 0.5);
      expect(d.anchor, isNull);
      expect(d.sheet.exists, isFalse);
    });

    test('planes that meet read 0 on their common line, with no witness, '
        'and the gap comes back with the parallel', () {
      final floor = level('f', 0);
      final other = level('g', 3);
      final d = added(
        PlaneDistanceMeasurement(id: 'x', plane1: floor, plane2: other),
      );
      c.setFreePointHeight('g2', 4);
      expect(d.value, 0);
      expect(d.isDefined, isTrue);
      expect(d.witness, isNull);
      final at = d.spaceAnchor!;
      expect(at.z.abs(), lessThan(1e-12));
      expect(other.frame!.heightOf(at).abs(), lessThan(1e-9));
      c.setFreePointHeight('g2', 3);
      expect(d.value, 3);
      expect(d.witness, isNotNull);
    });

    test('is undefined while a plane is', () {
      final d = added(
        PlaneDistanceMeasurement(
          id: 'x',
          plane1: level('f', 0),
          plane2: level('g', 3),
        ),
      );
      c.moveFreePoint('g3', const Vec2(2, 0));
      expect(d.isDefined, isFalse);
      c.moveFreePoint('g3', const Vec2(0, 1));
      expect(d.value, 3);
    });
  });

  group('LinePlaneDistanceMeasurement', () {
    late ThreePointPlane floor;

    setUp(() {
      floor = added(
        ThreePointPlane(
          id: 'f',
          point1: point('f1', 0, 0),
          point2: point('f2', 1, 0),
          point3: point('f3', 0, 1),
        ),
      );
    });

    test('a parallel segment: the gap, shown at its middle', () {
      final l = added(
        Segment(
          id: 'l',
          point1: point('a', 0, 0, 2),
          point2: point('b', 4, 2, 2),
        ),
      );
      final d = added(
        LinePlaneDistanceMeasurement(id: 'x', line: l, plane: floor),
      );
      expect(d.value, closeTo(2, 1e-12));
      final (from, to) = d.witness!;
      expect(from.distanceTo(const Vec3(2, 1, 2)), lessThan(1e-12));
      expect(to.distanceTo(const Vec3(2, 1, 0)), lessThan(1e-12));
    });

    test('a line that meets the plane reads 0 where it meets it, and the '
        'gap comes back', () {
      final l = added(
        Segment(
          id: 'l',
          point1: point('a', 0, 0, 2),
          point2: point('b', 4, 0, 2),
        ),
      );
      final d = added(
        LinePlaneDistanceMeasurement(id: 'x', line: l, plane: floor),
      );
      c.setFreePointHeight('b', 1);
      expect(d.value, 0);
      expect(d.witness, isNull);
      expect(d.spaceAnchor!.distanceTo(const Vec3(8, 0, 0)), lessThan(1e-9));
      c.setFreePointHeight('b', 2);
      expect(d.value, closeTo(2, 1e-12));
    });

    test('a line in the plane reads 0 and stays defined', () {
      final l = added(
        Segment(id: 'l', point1: point('a', 0, 0), point2: point('b', 4, 0)),
      );
      final d = added(
        LinePlaneDistanceMeasurement(id: 'x', line: l, plane: floor),
      );
      expect(d.value, 0);
      expect(d.isDefined, isTrue);
    });

    test('a whole line is shown near the plane\'s anchor', () {
      final l = added(
        LineThroughTwoPoints(
          id: 'l',
          point1: point('a', 50, 0, 2),
          point2: point('b', 60, 0, 2),
        ),
      );
      final d = added(
        LinePlaneDistanceMeasurement(id: 'x', line: l, plane: floor),
      );
      expect(d.value, closeTo(2, 1e-12));
      expect(d.witness!.$1.x.abs(), lessThan(1));
    });
  });

  group('a cube built by the tool (intent 017)', () {
    // Corners whose rotations and translations do not round to parallel.
    const seeds = [
      (Vec2(0.1, 0.2), Vec2(2.37, 0.91)),
      (Vec2(-1.3, 0.77), Vec2(1.9, 3.14159)),
      (Vec2(0, 0), Vec2(2, 0)),
      (Vec2(0.3333, 0.1), Vec2(1.7, -2.2)),
      (Vec2(812.5, -640.25), Vec2(813.1, -639.7)),
    ];
    var ids = 0;

    Prism cube(Vec2 from, Vec2 to) {
      final tool = CubeTool(newId: () => 'n${ids++}');
      tool.onInput(ToolInput(from, objects: c.objects));
      (tool.onInput(ToolInput(to, objects: c.objects)) as ToolCommitted).command
          .apply(c);
      return c.objects.whereType<Prism>().last;
    }

    bool parallelOnPaper(Segment l, Segment m) {
      final u = l.spaceLine!.direction;
      final v = m.spaceLine!.direction;
      return u.cross(v).norm < 1e-6 * u.norm * v.norm;
    }

    /// Every reading the fixture asks for, on the cube as it stands.
    void expectReadings(Prism solid) {
      final corners = solid.spaceVertices!;
      final side = corners[0].distanceTo(corners[1]);
      final tolerance = 1e-9 * side;
      final edges = c.objects.whereType<Segment>().toList();
      var pairs = 0;
      for (var i = 0; i < edges.length; i++) {
        for (var j = i + 1; j < edges.length; j++) {
          if (!parallelOnPaper(edges[i], edges[j])) {
            continue;
          }
          pairs++;
          final d = LineDistanceMeasurement(
            id: 't',
            line1: edges[i],
            line2: edges[j],
          ).value!;
          expect(
            (d - side).abs() < tolerance ||
                (d - side * math.sqrt2).abs() < tolerance,
            isTrue,
            reason: '${edges[i].id} to ${edges[j].id} read $d, side $side',
          );
        }
      }
      expect(pairs, 18);
      // Faces: 0 and 1 are the ends; side i + 2 is over base edge i.
      final faces = [
        for (var f = 0; f < 6; f++) FacePlane(id: 'f$f', solid: solid, face: f),
      ];
      for (final (p, q) in [(0, 1), (2, 4), (3, 5)]) {
        for (final (one, other) in [(p, q), (q, p)]) {
          final d = PlaneDistanceMeasurement(
            id: 't',
            plane1: faces[one],
            plane2: faces[other],
          );
          expect(d.value, closeTo(side, tolerance), reason: 'faces $p, $q');
          expect(d.witness, isNotNull);
        }
      }
      // Each edge is parallel to two faces it is not in, at a side, and
      // lies in two, at 0.
      for (final edge in edges) {
        final readings = [
          for (final face in faces)
            LinePlaneDistanceMeasurement(
              id: 't',
              line: edge,
              plane: face,
            ).value!,
        ];
        expect(
          readings.where((d) => (d - side).abs() < tolerance).length,
          2,
          reason: '${edge.id}: $readings',
        );
        expect(
          readings.where((d) => d.abs() < tolerance).length,
          4,
          reason: '${edge.id}: $readings',
        );
      }
    }

    for (final (from, to) in seeds) {
      test('from $from to $to: parallel edges, opposite faces, and an edge '
          'to the face opposite all read the side, before and after a '
          'drag', () {
        final solid = cube(from, to);
        expectReadings(solid);
        final first = solid.base.first as FreePoint;
        c.moveFreePoint(first.id, from + const Vec2(0.613, -0.27));
        expectReadings(solid);
      });
    }

    test('a corner to a space diagonal not through it: a√6⁄3', () {
      final solid = cube(const Vec2(0.1, 0.2), const Vec2(2.37, 0.91));
      void check() {
        final corners = solid.spaceVertices!;
        final side = corners[0].distanceTo(corners[1]);
        final far = c.objects.whereType<TranslatedPoint>().toList();
        // From the first base corner to the far corner over the third.
        final diagonal = Segment(
          id: 'dg',
          point1: solid.base[0],
          point2: far[1],
        );
        final d = PointLineDistanceMeasurement(
          id: 't',
          point: solid.base[1],
          line: diagonal,
        );
        expect(d.value, closeTo(side * math.sqrt(6) / 3, 1e-9 * side));
      }

      check();
      c.moveFreePoint((solid.base[1] as FreePoint).id, const Vec2(3.01, -0.4));
      check();
    });
  });
}
