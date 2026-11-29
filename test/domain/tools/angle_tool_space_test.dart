// Intent 004, milestone 4: the Angle tool on what is not in one plane.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/macro_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/dihedral_angle.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_angle.dart';
import 'package:regula/domain/construction/objects/line_plane_angle.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/space_line_angle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/angle_tool.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  late AngleTool tool;
  var ids = 0;
  String newId() => 'n${ids++}';

  // The intent's pyramid: a square base of side 2 and an apex √2 over
  // its centre, so every lateral face is equilateral.
  late FreePoint a;
  late FreePoint b;
  late FreePoint cc;
  late FreePoint d;
  late FreePoint o;
  late Pyramid pyramid;
  late Segment ab;
  late Segment oa;
  late Segment oc;
  late Segment cd;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A tap whose hits are [hits], over face [face] of the pyramid when
  /// one is named, in the active plane [plane].
  ToolInput tap(
    List<GeoObject> hits, {
    Vec2 at = Vec2.zero,
    int? face,
    GeoPlane? plane,
    Map<GeoPlane, Vec3> on = const {},
  }) => ToolInput(
    at,
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    plane: plane,
    faceUnder: (_) => face,
    spacePointOn: (p) => on[p],
  );

  T commit<T extends GeoObject>(ToolResult result) {
    expect(result, isA<ToolCommitted>());
    (result as ToolCommitted).command.apply(c);
    return c.objects.whereType<T>().last;
  }

  setUp(() {
    ids = 0;
    c = Construction();
    tool = AngleTool(newId: newId);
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
    oc = added(Segment(id: 'oc', point1: o, point2: cc));
  });

  test('is a tool of space', () {
    expect(tool.scope, ToolScope.space);
  });

  group('three points', () {
    test('with one lifted: one command, the angle read in space', () {
      expect(tool.onInput(tap([o])), isA<ToolAccepted>());
      expect(tool.onInput(tap([a])), isA<ToolAccepted>());
      final result = tool.onInput(tap([cc]));
      expect((result as ToolCommitted).command, isA<AddObjectCommand>());
      final angle = commit<VertexAngle>(result);
      expect(angle.angle, isNull);
      expect(angle.measure, closeTo(math.pi / 4, 1e-12));
    });

    test('a tap inside a face or a patch lands in the active plane', () {
      final wall = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: o),
      );
      tool.onInput(tap([a]));
      // The pyramid's face and a plane's patch are ground in point mode.
      expect(
        tool.onInput(tap([pyramid, wall], at: const Vec2(5, 5), face: 1)),
        isA<ToolAccepted>(),
      );
      final result = tool.onInput(tap([b]));
      final command = (result as ToolCommitted).command as MacroCommand;
      expect(command.commands, hasLength(2));
      final angle = commit<VertexAngle>(result);
      final vertex = angle.vertex as FreePoint;
      expect(vertex.plane, isNull);
      expect(vertex.position, const Vec2(5, 5));
      expect(angle.angle, isNotNull, reason: 'three points of the base sheet');
    });

    test('a first tap on the active plane places a point in it', () {
      final wall = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: o),
      );
      expect(
        tool.onInput(tap([wall], at: const Vec2(1, 1), plane: wall)),
        isA<ToolAccepted>(),
      );
      expect(tool.previewPositions, hasLength(1));
      expect(tool.previewObjectIds, isEmpty);
    });
  });

  group('two lines', () {
    test('of the active sheet are the LineAngle they always were', () {
      final ad = added(Segment(id: 'ad', point1: a, point2: d));
      tool.onInput(tap([ab], at: const Vec2(1, 0)));
      final angle = commit<LineAngle>(
        tool.onInput(tap([ad], at: const Vec2(0, 1))),
      );
      final expected = LineAngle.near(
        id: 'e',
        line1: ab,
        line2: ad,
        tap1: const Vec2(1, 0),
        tap2: const Vec2(0, 1),
      );
      expect(angle.sign1, expected.sign1);
      expect(angle.sign2, expected.sign2);
      expect(angle.measure, expected.measure);
    });

    test('an edge to a lifted point gives the angle in space', () {
      tool.onInput(tap([oa]));
      final result = tool.onInput(tap([ab]));
      expect((result as ToolCommitted).command, isA<AddObjectCommand>());
      final angle = commit<SpaceLineAngle>(result);
      expect(angle.measure, closeTo(math.pi / 3, 1e-12));
    });

    test('skew edges', () {
      tool.onInput(tap([oa]));
      final angle = commit<SpaceLineAngle>(tool.onInput(tap([cd])));
      expect(angle.measure, closeTo(math.pi / 3, 1e-12));
    });

    test('the same pair again, in either order, is refused', () {
      tool.onInput(tap([oa]));
      commit<SpaceLineAngle>(tool.onInput(tap([cd])));
      tool.onInput(tap([cd]));
      expect(tool.onInput(tap([oa])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isFalse);
    });

    test('lines of the base sheet are measured in space while another '
        'plane is active', () {
      final wall = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: o),
      );
      final ad = added(Segment(id: 'ad', point1: a, point2: d));
      tool.onInput(tap([ab], plane: wall));
      final angle = commit<SpaceLineAngle>(
        tool.onInput(tap([ad], plane: wall)),
      );
      expect(angle.measure, closeTo(math.pi / 2, 1e-12));
    });
  });

  group('a line and a plane', () {
    late ThreePointPlane floor;

    setUp(() {
      floor = added(ThreePointPlane(id: 'f', point1: a, point2: b, point3: d));
    });

    test('line then patch', () {
      tool.onInput(tap([oa]));
      final result = tool.onInput(tap([floor]));
      expect((result as ToolCommitted).command, isA<AddObjectCommand>());
      final angle = commit<LinePlaneAngle>(result);
      expect(angle.measure, closeTo(math.pi / 4, 1e-12));
    });

    test('patch then line', () {
      expect(tool.onInput(tap([floor])), isA<ToolAccepted>());
      expect(tool.previewObjectIds, ['f']);
      final angle = commit<LinePlaneAngle>(tool.onInput(tap([oa])));
      expect(angle.line, oa);
      expect(angle.plane, floor);
    });

    test('line then face: the face\'s plane rides in the same command', () {
      tool.onInput(tap([oc]));
      final result = tool.onInput(tap([pyramid], face: 0));
      final command = (result as ToolCommitted).command as MacroCommand;
      expect(command.commands, hasLength(2));
      final angle = commit<LinePlaneAngle>(result);
      final plane = angle.plane as FacePlane;
      expect(plane.face, 0);
      expect(c.contains(plane.id), isTrue);
      expect(angle.measure, closeTo(math.pi / 4, 1e-12));
      command.undo(c);
      expect(c.objects.whereType<FacePlane>(), isEmpty);
      expect(c.objects.whereType<LinePlaneAngle>(), isEmpty);
    });

    test('face then line, and the solid is what is highlighted', () {
      expect(tool.onInput(tap([pyramid], face: 2)), isA<ToolAccepted>());
      expect(tool.previewObjectIds, ['py']);
      final angle = commit<LinePlaneAngle>(tool.onInput(tap([oa])));
      // OA against the face OBC opposite... the face through b, c, o.
      expect((angle.plane as FacePlane).face, 2);
      expect(angle.isDefined, isTrue);
    });

    test('the same pair again is refused', () {
      tool.onInput(tap([oa]));
      commit<LinePlaneAngle>(tool.onInput(tap([floor])));
      tool.onInput(tap([floor]));
      expect(tool.onInput(tap([oa])), isA<ToolIgnored>());
    });

    test('a section or a region drawn in the plane is seen through', () {
      final region = added(
        ThreePointPlane(id: 'g', point1: a, point2: b, point3: o),
      );
      tool.onInput(tap([oc]));
      final angle = commit<LinePlaneAngle>(tool.onInput(tap([region, floor])));
      expect(angle.plane, region);
    });

    test('a tap on a point or on nothing takes no plane', () {
      tool.onInput(tap([oa]));
      expect(tool.onInput(tap([a, floor])), isA<ToolIgnored>());
      expect(tool.onInput(tap([])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
    });
  });

  group('two planes', () {
    test('the base and a lateral face: arctan √2, the wedge the pyramid '
        'fills', () {
      tool.onInput(tap([pyramid], face: 0));
      final result = tool.onInput(tap([pyramid], face: 1));
      final command = (result as ToolCommitted).command as MacroCommand;
      expect(command.commands, hasLength(3), reason: 'two planes, one angle');
      final angle = commit<DihedralAngle>(result);
      expect(angle.measure, closeTo(math.atan(math.sqrt2), 1e-12));
      // On the shared edge AB.
      expect(angle.spaceAngle!.vertex.y.abs(), lessThan(1e-12));
      expect(angle.spaceAngle!.vertex.z.abs(), lessThan(1e-12));
      command.undo(c);
      expect(c.objects.whereType<FacePlane>(), isEmpty);
    });

    test('two lateral faces: arccos(−1/3), obtuse', () {
      tool.onInput(tap([pyramid], face: 1));
      final angle = commit<DihedralAngle>(
        tool.onInput(tap([pyramid], face: 2)),
      );
      expect(angle.measure, closeTo(math.acos(-1 / 3), 1e-12));
    });

    test('a second angle on a face reuses its plane', () {
      tool.onInput(tap([pyramid], face: 0));
      commit<DihedralAngle>(tool.onInput(tap([pyramid], face: 1)));
      tool.onInput(tap([pyramid], face: 0));
      final result = tool.onInput(tap([pyramid], face: 2));
      final command = (result as ToolCommitted).command as MacroCommand;
      expect(command.commands, hasLength(2), reason: 'one new plane');
      commit<DihedralAngle>(result);
      expect(c.objects.whereType<FacePlane>(), hasLength(3));
    });

    test('the same face twice is not two planes', () {
      tool.onInput(tap([pyramid], face: 1));
      expect(tool.onInput(tap([pyramid], face: 1)), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
    });

    test('a face that is active and not yet worked in lends its pending '
        'plane, and the scope commits it', () {
      final pending = FacePlane(id: 'pending', solid: pyramid, face: 1);
      final scope = PlaneScope();
      ToolResult through(ToolInput input) =>
          tool.onInput(scope.adapt(input, tool, newId).input!);
      // The active face itself is ground to a first tap...
      expect(
        through(tap([pyramid], face: 1, plane: pending)),
        isA<ToolAccepted>(),
      );
      expect(tool.previewPositions, hasLength(1), reason: 'a free point');
      tool.reset();
      scope.reset();
      // ...and a plane once another plane is held.
      through(tap([pyramid], face: 2, plane: pending));
      final result = through(tap([pyramid], face: 1, plane: pending));
      scope.commit((result as ToolCommitted).command).apply(c);
      final angle = c.objects.whereType<DihedralAngle>().single;
      expect(angle.plane2, same(pending));
      expect(c.objects.whereType<FacePlane>(), hasLength(2));
      expect(c.contains('pending'), isTrue);
    });

    test('two patches: the wedge the taps are in', () {
      final floor = added(
        ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
      );
      final wall = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: o),
      );
      // Under the pyramid, on the face's side: the acute wedge.
      tool.onInput(tap([floor], on: {floor: const Vec3(1, 1, 0)}));
      final inside = commit<DihedralAngle>(
        tool.onInput(tap([wall], on: {wall: const Vec3(1, 0.5, 0.7)})),
      );
      expect(inside.measure, closeTo(math.atan(math.sqrt2), 1e-12));
      // The floor outside the pyramid: the supplement.
      tool.onInput(tap([floor], on: {floor: const Vec3(1, -1, 0)}));
      final outside = commit<DihedralAngle>(
        tool.onInput(tap([wall], on: {wall: const Vec3(1, 0.5, 0.7)})),
      );
      expect(outside.measure, closeTo(math.pi - math.atan(math.sqrt2), 1e-12));
      // The first wedge again is refused; it exists.
      tool.onInput(tap([wall], on: {wall: const Vec3(1, 0.5, 0.7)}));
      expect(
        tool.onInput(tap([floor], on: {floor: const Vec3(1, 1, 0)})),
        isA<ToolIgnored>(),
      );
    });

    test('the active plane is taken once a plane is held', () {
      final floor = added(
        ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
      );
      final wall = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: o),
      );
      tool.onInput(tap([floor], plane: wall));
      final angle = commit<DihedralAngle>(
        tool.onInput(tap([wall], plane: wall)),
      );
      expect(angle.plane2, wall);
    });
  });

  test('reset forgets a held plane', () {
    tool.onInput(tap([pyramid], face: 0));
    expect(tool.hasPartialInput, isTrue);
    tool.reset();
    expect(tool.hasPartialInput, isFalse);
    expect(tool.previewObjectIds, isEmpty);
  });
}
