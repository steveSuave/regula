// Intent 004, milestone 4: the Distance tool in space, and the distance
// between two lines.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/macro_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/line_distance_measurement.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/point_plane_distance_measurement.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/absolute.dart';
import 'package:regula/domain/tools/distance_tool.dart';
import 'package:regula/domain/tools/line_distance_tool.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

  // The intent's pyramid, side 2.
  late FreePoint a;
  late FreePoint b;
  late FreePoint cc;
  late FreePoint d;
  late FreePoint o;
  late Pyramid pyramid;
  late Segment ab;
  late Segment oa;
  late Segment cd;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  ToolInput tap(
    List<GeoObject> hits, {
    Vec2 at = Vec2.zero,
    int? face,
    GeoPlane? plane,
    double threshold = 0.5,
    double? spaceParameter,
  }) => ToolInput(
    at,
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    plane: plane,
    snapThreshold: threshold,
    faceUnder: (_) => face,
    spaceParameterOn: (_) => spaceParameter,
  );

  T commit<T extends GeoObject>(ToolResult result) {
    expect(result, isA<ToolCommitted>());
    (result as ToolCommitted).command.apply(c);
    return c.objects.whereType<T>().last;
  }

  setUp(() {
    ids = 0;
    c = Construction();
    a = added(FreePoint(id: 'a', position: Vec2.zero));
    b = added(FreePoint(id: 'b', position: const Vec2(2, 0)));
    cc = added(FreePoint(id: 'c', position: const Vec2(2, 2)));
    d = added(FreePoint(id: 'd', position: const Vec2(0, 2)));
    o = added(
      FreePoint(id: 'o', position: const Vec2(1, 1), height: math.sqrt2),
    );
    pyramid = added(Pyramid(id: 'py', base: [a, b, cc, d], apex: o));
    ab = added(Segment(id: 'ab', point1: a, point2: b));
    cd = added(Segment(id: 'cd', point1: cc, point2: d));
    oa = added(Segment(id: 'oa', point1: o, point2: a));
  });

  group('DistanceTool', () {
    late DistanceTool tool;

    setUp(() => tool = DistanceTool(newId: newId));

    test('is a tool of space', () {
      expect(tool.scope, ToolScope.space);
    });

    test('two points of the sheet are the distance they always were', () {
      tool.onInput(tap([a]));
      final result = tool.onInput(tap([cc]));
      expect((result as ToolCommitted).command, isA<AddObjectCommand>());
      final distance = commit<DistanceMeasurement>(result);
      expect(distance.value, const Vec2(2, 2).norm);
      expect(distance.anchor, const Vec2(1, 1));
      expect(distance.spaceAnchor, isNull);
    });

    test('a lifted point and a point of the sheet: the distance in '
        'space', () {
      tool.onInput(tap([o]));
      final distance = commit<DistanceMeasurement>(tool.onInput(tap([a])));
      expect(distance.anchor, isNull);
      expect(distance.value, closeTo(2, 1e-12));
    });

    test('a first tap on a circle still measures its length', () {
      final circle = added(CircleCenterPoint(id: 'k', center: a, onCircle: b));
      final length = commit<LengthMeasurement>(tool.onInput(tap([circle])));
      expect(length.value, closeTo(4 * math.pi, 1e-12));
    });

    test('a tap on a line of the sheet still glues a point to it', () {
      tool.onInput(tap([cc]));
      final result = tool.onInput(tap([ab], at: const Vec2(1.25, 0.1)));
      final command = (result as ToolCommitted).command as MacroCommand;
      expect(command.commands, hasLength(2));
      commit<DistanceMeasurement>(result);
      final glued = c.objects.whereType<PointOnObject>().single;
      expect(glued.curve, ab);
      expect(glued.position!.x, closeTo(1.25, 1e-12));
    });

    test('a tap on an edge of space glues a point to it by its screen '
        'reading', () {
      tool.onInput(tap([cc]));
      commit<DistanceMeasurement>(tool.onInput(tap([oa], spaceParameter: 0.5)));
      final glued = c.objects.whereType<PointOnObject>().single;
      expect(glued.curve, oa);
      expect(glued.position, isNull);
      expect(glued.spacePosition, isNotNull);
    });

    test('a tap on empty canvas places a point in the active plane', () {
      tool.onInput(tap([a]));
      final result = tool.onInput(tap([], at: const Vec2(5, 5)));
      commit<DistanceMeasurement>(result);
      final made = c.objects.whereType<FreePoint>().last;
      expect(made.position, const Vec2(5, 5));
      expect(made.plane, isNull);
    });

    test('a point, then a face: the distance to its plane, with the plane, '
        'in one command', () {
      tool.onInput(tap([a]));
      final result = tool.onInput(tap([pyramid], face: 2));
      final command = (result as ToolCommitted).command as MacroCommand;
      expect(command.commands, hasLength(2));
      final distance = commit<PointPlaneDistanceMeasurement>(result);
      expect((distance.plane as FacePlane).face, 2);
      expect(distance.value, closeTo(2 * math.sqrt(2 / 3), 1e-12));
      expect(tool.hasPartialInput, isFalse);
      command.undo(c);
      expect(c.objects.whereType<FacePlane>(), isEmpty);
    });

    test('a point, then a patch', () {
      final floor = added(
        ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
      );
      tool.onInput(tap([o]));
      final result = tool.onInput(tap([floor]));
      expect((result as ToolCommitted).command, isA<AddObjectCommand>());
      final distance = commit<PointPlaneDistanceMeasurement>(result);
      expect(distance.value, closeTo(math.sqrt2, 1e-12));
    });

    test('a new point, then a face: the point comes with it', () {
      tool.onInput(tap([], at: const Vec2(7, 1)));
      final result = tool.onInput(tap([pyramid], face: 1));
      final command = (result as ToolCommitted).command as MacroCommand;
      expect(command.commands, hasLength(3), reason: 'point, plane, distance');
      final distance = commit<PointPlaneDistanceMeasurement>(result);
      expect((distance.point as FreePoint).position, const Vec2(7, 1));
      expect(distance.isDefined, isTrue);
    });

    test('the same point and plane again is refused, and the point is '
        'still held', () {
      tool.onInput(tap([a]));
      commit<PointPlaneDistanceMeasurement>(
        tool.onInput(tap([pyramid], face: 2)),
      );
      tool.onInput(tap([a]));
      expect(tool.onInput(tap([pyramid], face: 2)), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
    });

    test('the active plane\'s patch is ground: a second tap on it places a '
        'point in it', () {
      final floor = added(
        ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
      );
      tool.onInput(tap([o], plane: floor));
      final result = tool.onInput(
        tap([floor], at: const Vec2(0.5, 0.5), plane: floor),
      );
      final distance = commit<DistanceMeasurement>(result);
      expect((distance.point2 as FreePoint).plane, floor);
      expect(c.objects.whereType<PointPlaneDistanceMeasurement>(), isEmpty);
    });

    test('a first tap on a face is ground too', () {
      expect(
        tool.onInput(tap([pyramid], at: const Vec2(9, 9), face: 1)),
        isA<ToolAccepted>(),
      );
      expect(tool.previewPositions, [const Vec2(9, 9)]);
    });

    test('a point over a face is the point', () {
      tool.onInput(tap([a]));
      final distance = commit<DistanceMeasurement>(
        tool.onInput(tap([o, pyramid], face: 1)),
      );
      expect(distance.point2, o);
    });

    test('a line of another plane cannot take a point from here, and the '
        'tap says so', () {
      final wall = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: o),
      );
      final inWall = added(
        FreePoint(id: 'm', position: const Vec2(1, 1), plane: wall),
      );
      final other = added(
        FreePoint(id: 'n', position: const Vec2(0.5, 0.2), plane: wall),
      );
      final line = added(Segment(id: 'mn', point1: inWall, point2: other));
      expect(line.sheet, Sheet.of(wall));
      tool.onInput(tap([a]));
      final result = tool.onInput(tap([line]));
      expect(result, isA<ToolRefused>());
      expect((result as ToolRefused).reason, ScopeRefusal.notInPlane);
      // With its own plane active it takes a point as any line does.
      tool.reset();
      tool.onInput(tap([inWall], plane: wall));
      final glued = tool.onInput(
        tap([line], at: const Vec2(0.75, 0.6), plane: wall),
      );
      expect(glued, isA<ToolCommitted>());
    });
  });

  group('LineDistanceTool', () {
    late LineDistanceTool tool;

    setUp(() => tool = LineDistanceTool(newId: newId));

    test('two taps on two lines: one command, the common perpendicular', () {
      expect(tool.scope, ToolScope.space);
      expect(tool.onInput(tap([oa])), isA<ToolAccepted>());
      expect(tool.previewObjectIds, ['oa']);
      final result = tool.onInput(tap([cd]));
      expect((result as ToolCommitted).command, isA<AddObjectCommand>());
      final distance = commit<LineDistanceMeasurement>(result);
      expect(distance.value, closeTo(2 * math.sqrt(2 / 3), 1e-12));
      expect(tool.hasPartialInput, isFalse);
    });

    test('a line seen through a face is taken; anything else is ignored', () {
      expect(tool.onInput(tap([pyramid], face: 1)), isA<ToolIgnored>());
      expect(tool.onInput(tap([a])), isA<ToolIgnored>());
      expect(tool.onInput(tap([])), isA<ToolIgnored>());
      expect(tool.onInput(tap([a, ab, pyramid])), isA<ToolAccepted>());
      expect(tool.onInput(tap([ab])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
    });

    test('the same pair again, in either order, is refused', () {
      tool.onInput(tap([oa]));
      commit<LineDistanceMeasurement>(tool.onInput(tap([cd])));
      tool.onInput(tap([cd]));
      expect(tool.onInput(tap([oa])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isFalse);
    });

    test('does nothing in another geometry', () {
      expect(
        tool.onInput(
          ToolInput(Vec2.zero, hit: oa, absolute: Absolute.hyperbolic),
        ),
        isA<ToolIgnored>(),
      );
      expect(tool.hasPartialInput, isFalse);
    });

    test('reset forgets the first line', () {
      tool.onInput(tap([oa]));
      tool.reset();
      expect(tool.hasPartialInput, isFalse);
    });
  });
}
