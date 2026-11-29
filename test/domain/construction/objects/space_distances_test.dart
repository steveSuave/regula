// Intent 004, milestone 4: distances in space.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/drag_session.dart';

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
}
