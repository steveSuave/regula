// Intent 021, stage B: a face of a part is a place to work.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/space_incidence.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/plane_target.dart';
import 'package:regula/domain/tools/tool.dart';

import '../../../kitchen_sink.dart';

void main() {
  late Construction c;
  late Pyramid pyramid;
  late ThreePointPlane plane;
  late PolyhedronPart top;
  late PolyhedronPart frustum;

  /// Puts the cutting plane level at [height].
  void level(double height) {
    for (final (i, (x, y)) in const [
      (-1.0, -1.0),
      (9.0, -1.0),
      (-1.0, 9.0),
    ].indexed) {
      c
        ..moveFreePoint('w$i', Vec2(x, y))
        ..setFreePointHeight('w$i', height);
    }
  }

  /// Stands the cutting plane upright on the line x + y = [sum].
  void upright(double sum) {
    c
      ..moveFreePoint('w0', Vec2(sum, 0))
      ..setFreePointHeight('w0', 0)
      ..moveFreePoint('w1', Vec2(0, sum))
      ..setFreePointHeight('w1', 0)
      ..moveFreePoint('w2', Vec2(sum, 0))
      ..setFreePointHeight('w2', 5);
  }

  /// A pyramid of height 8 over a square of side 6, and a level plane
  /// at half its height whose normal points up. Face 0 is the base and
  /// face 1 + i stands on the base's side from corner i.
  setUp(() {
    c = Construction();
    final base = [
      for (final (i, (x, y)) in const [
        (0.0, 0.0),
        (6.0, 0.0),
        (6.0, 6.0),
        (0.0, 6.0),
      ].indexed)
        FreePoint(id: 'b$i', position: Vec2(x, y)),
    ];
    final foot = FreePoint(id: 'foot', position: const Vec2(3, 3));
    final apex = RaisedPoint(id: 'apex', foot: foot, height: 8);
    pyramid = Pyramid(id: 'pyramid', base: base, apex: apex);
    final on = [
      for (var i = 0; i < 3; i++) FreePoint(id: 'w$i', position: Vec2.zero),
    ];
    for (final object in [...base, foot, apex, pyramid, ...on]) {
      c.add(object);
    }
    level(4);
    plane = ThreePointPlane(
      id: 'plane',
      point1: on[0],
      point2: on[1],
      point3: on[2],
    );
    c.add(plane);
    top = PolyhedronPart(id: 'top', solid: pyramid, plane: plane, side: 1);
    frustum = PolyhedronPart(
      id: 'frustum',
      solid: pyramid,
      plane: plane,
      side: -1,
    );
    c
      ..add(top)
      ..add(frustum);
  });

  test('a point placed in a face of a part stays where it is while the '
      'plane moves, and is where the same point of the pyramid\'s face '
      'is', () {
    final onPart = FacePlane(id: 'ft', solid: top, face: 1);
    final onSolid = FacePlane(id: 'fs', solid: pyramid, face: 1);
    final p = FreePoint(id: 'p', position: const Vec2(3, 7), plane: onPart);
    final q = FreePoint(id: 'q', position: const Vec2(3, 7), plane: onSolid);
    for (final object in <GeoObject>[onPart, onSolid, p, q]) {
      c.add(object);
    }
    final at = p.spacePosition!;
    expect(at.distanceTo(q.spacePosition!), 0);
    expect(at.z, greaterThan(6));
    for (final height in const [2.0, 5.0, 6.0, 7.5, 1.0, 4.0]) {
      level(height);
      expect(p.spacePosition!.distanceTo(at), 0, reason: 'at $height');
    }
    // The plane's corners move under the point; the plane's frame is
    // not the face's.
    c.moveFreePoint('w0', const Vec2(-5, 2));
    expect(p.spacePosition!.distanceTo(at), 0);
  });

  test('what was built in a face is undefined while the plane has cut '
      'that face away whole, and back where it was after', () {
    final faces = [
      for (final part in [top, frustum])
        FacePlane(id: 'f${part.id}', solid: part, face: 1),
    ];
    final points = [
      for (final face in faces)
        FreePoint(id: 'p${face.id}', position: const Vec2(3, 4), plane: face),
    ];
    final middle = Midpoint(
      id: 'm',
      point1: points[0],
      point2: c.byId('b0')! as GeoPoint,
    );
    for (final object in <GeoObject>[...faces, ...points, middle]) {
      c.add(object);
    }
    final before = [for (final p in points) p.spacePosition!];
    final middleBefore = middle.spacePosition!;
    // An upright plane that cuts off the corner at (6, 6): face 1, over
    // the side from (0, 0) to (6, 0), is all on one side of it.
    upright(10);
    // A point in a plane keeps its coordinates there, and has a place
    // in space only while the plane has a frame: as in any plane that
    // is for a while not one.
    final defined = [for (final p in points) p.spacePosition != null];
    expect(defined.where((d) => d), hasLength(1));
    final away = defined.indexOf(false);
    final part = [top, frustum][away];
    expect(part.isDefined, isTrue);
    expect(part.volume, lessThan(pyramid.volume! / 4));
    expect(part.faceLoops(1), isEmpty);
    expect(faces[away].frame, isNull);
    expect(points[away].spacePosition, isNull);
    expect(middle.isDefined, away != 0);
    // The other part has the face whole.
    expect(points[1 - away].spacePosition!.distanceTo(before[1 - away]), 0);

    level(4);
    for (var i = 0; i < 2; i++) {
      expect(points[i].spacePosition!.distanceTo(before[i]), 0);
    }
    expect(middle.spacePosition!.distanceTo(middleBefore), 0);
  });

  test('a face left in two pieces is one face: one plane, one frame and '
      'one area', () {
    final u = buildUPrismSection();
    final prism = u.byId('u')! as Prism;
    final cut = u.byId('cut')! as GeoPlane;
    final parts = [
      for (final side in const [1, -1])
        PolyhedronPart(id: 'part$side', solid: prism, plane: cut, side: side),
    ];
    parts.forEach(u.add);
    // Each end of the prism is a U, and the part on the arms' side keeps
    // two pieces of each.
    final (part, face) = [
      for (final part in parts)
        for (var f = 0; f < part.faceCount; f++)
          if (part.faceLoops(f).length == 2 && part.faceSheet(f) == null)
            (part, f),
    ].first;
    final onPart = FacePlane(id: 'fp', solid: part, face: face);
    final area = FaceAreaMeasurement(id: 'fa', solid: part, face: face);
    final whole = FaceAreaMeasurement(id: 'fw', solid: prism, face: face);
    u
      ..add(onPart)
      ..add(area)
      ..add(whole);
    final frame = onPart.frame!;
    final source = prism.faceFrame(face)!;
    expect(frame.origin.distanceTo(source.origin), 0);
    expect(frame.normal.distanceTo(source.normal), 0);
    final other = parts.firstWhere((p) => !identical(p, part));
    final rest = FaceAreaMeasurement(id: 'fr', solid: other, face: face);
    u.add(rest);
    expect(area.value! + rest.value!, closeTo(whole.value!, 1e-9));
    expect(area.value, greaterThan(0));
    // Every piece is in the one plane.
    for (final loop in part.faceLoops(face)) {
      for (final corner in loop) {
        expect((corner - frame.origin).dot(frame.normal).abs(), lessThan(1e-9));
      }
    }
  });

  group('a tap on a face of a part', () {
    ToolInput tapOn(GeoSolid solid, int face, {GeoPlane? active}) => ToolInput(
      Vec2.zero,
      hit: solid,
      objects: c.objects,
      plane: active,
      faceUnder: (_) => face,
    );
    var ids = 0;
    String newId() => 'n${ids++}';

    test('makes the face\'s plane once', () {
      final first = planeTargetOf(tapOn(frustum, 2), newId)!;
      expect(first.isNew, isTrue);
      final made = first.plane as FacePlane;
      expect(identical(made.solid, frustum), isTrue);
      expect(made.face, 2);
      c.add(made);
      final again = planeTargetOf(tapOn(frustum, 2), newId)!;
      expect(again.isNew, isFalse);
      expect(identical(again.plane, made), isTrue);
    });

    test('on the cut face means the cutting plane, and no second plane '
        'is put beside it', () {
      for (final part in [top, frustum]) {
        final target = planeTargetOf(tapOn(part, part.cutFace), newId)!;
        expect(target.isNew, isFalse);
        expect(identical(target.plane, plane), isTrue);
        // With the cutting plane active the cut face is ground.
        expect(
          planeTargetOf(tapOn(part, part.cutFace, active: plane), newId),
          isNull,
        );
        expect(
          isGroundUnder(part, tapOn(part, part.cutFace, active: plane)),
          isTrue,
        );
      }
      expect(c.objects.whereType<FacePlane>(), isEmpty);
    });
  });

  group('lies in a face of a part, by construction', () {
    test('a corner of the pyramid, cut away or not', () {
      final face = FacePlane(id: 'f', solid: top, face: 1);
      c.add(face);
      GeoPoint point(String id) => c.byId(id)! as GeoPoint;
      expect(liesIn(point('b0'), face), isTrue);
      expect(liesIn(point('b1'), face), isTrue);
      expect(liesIn(point('apex'), face), isTrue);
      expect(liesIn(point('b2'), face), isFalse);
      expect(liesIn(point('foot'), face), isFalse);
      expect(
        liesIn(
          Midpoint(id: 'm', point1: point('b0'), point2: point('apex')),
          face,
        ),
        isTrue,
      );
    });

    test('what is in that face of the pyramid, or of the other part; and '
        'an adapter puts it where it is', () {
      final onSolid = FacePlane(id: 'fs', solid: pyramid, face: 1);
      final onTop = FacePlane(id: 'ft', solid: top, face: 1);
      final onFrustum = FacePlane(id: 'ff', solid: frustum, face: 1);
      final elsewhere = FacePlane(id: 'fe', solid: top, face: 2);
      final p = FreePoint(id: 'p', position: const Vec2(3, 2), plane: onSolid);
      final q = FreePoint(id: 'q', position: const Vec2(2, 3), plane: onTop);
      for (final object in <GeoObject>[
        onSolid,
        onTop,
        onFrustum,
        elsewhere,
        p,
        q,
      ]) {
        c.add(object);
      }
      expect(liesIn(p, onTop), isTrue);
      expect(liesIn(p, onFrustum), isTrue);
      expect(liesIn(q, onSolid), isTrue);
      expect(liesIn(q, onFrustum), isTrue);
      expect(liesIn(p, elsewhere), isFalse);
      expect(liesIn(p, plane), isFalse);
      final adapter = ChartPoint(id: 'a', source: p, plane: onFrustum);
      c.add(adapter);
      expect(
        adapter.spacePosition!.distanceTo(p.spacePosition!),
        lessThan(1e-9),
      );
    });

    test('the cut face is not a face of the pyramid, and a part of a '
        'part keeps the faces of both', () {
      final w = [
        for (final (i, (x, y)) in const [(3.5, -1.0), (3.5, 9.0)].indexed)
          FreePoint(id: 'v$i', position: Vec2(x, y)),
      ];
      final high = RaisedPoint(id: 'v2', foot: w[0], height: 5);
      final wall = ThreePointPlane(
        id: 'wall',
        point1: w[0],
        point2: w[1],
        point3: high,
      );
      final half = PolyhedronPart(
        id: 'half',
        solid: frustum,
        plane: wall,
        side: 1,
      );
      for (final object in <GeoObject>[...w, high, wall, half]) {
        c.add(object);
      }
      expect(half.isDefined, isTrue);
      expect(half.faceCount, 7);
      // Face 5 of the half is the frustum's cut face: the first plane's
      // own sheet. Face 6 is its own cut face, the wall's.
      expect(half.faceSheet(5), Sheet.of(plane));
      expect(half.faceSheet(6), Sheet.of(wall));
      // A lateral face is the pyramid's all the way down.
      final onHalf = FacePlane(id: 'fh', solid: half, face: 1);
      final onSolid = FacePlane(id: 'fs', solid: pyramid, face: 1);
      final p = FreePoint(id: 'p', position: const Vec2(3, 2), plane: onSolid);
      c
        ..add(onHalf)
        ..add(onSolid)
        ..add(p);
      expect(liesIn(p, onHalf), isTrue);
      expect(liesIn(c.byId('apex')! as GeoPoint, onHalf), isTrue);
      expect(onHalf.frame!.origin.distanceTo(onSolid.frame!.origin), 0);
    });
  });
}
