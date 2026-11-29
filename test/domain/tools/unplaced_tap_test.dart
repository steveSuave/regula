// A tap that names no point of the active plane, because the plane is
// seen edge-on (`ToolInput.placed`): what each tool may still do with
// it. Before this, such a tap never reached a tool, and every tool was
// dead in the Front and Side views.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_angle.dart';
import 'package:regula/domain/construction/objects/line_through_two_points.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/space_line_angle.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/vertex_angle.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/angle_tool.dart';
import 'package:regula/domain/tools/distance_tool.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/plane_tool.dart';
import 'package:regula/domain/tools/point_and_plane_tool.dart';
import 'package:regula/domain/tools/point_resolution.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';
import 'package:regula/domain/tools/volume_tool.dart';

void main() {
  late Construction c;
  var ids = 0;
  String newId() => 'n${ids++}';

  late FreePoint a;
  late FreePoint b;
  late FreePoint d;
  late FreePoint o;
  late Segment ab;
  late Segment ad;
  late Segment oa;
  late Pyramid pyramid;

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  /// A tap with no place in the active plane, over [hits].
  ToolInput unplaced(List<GeoObject> hits, {double? spaceParameter}) =>
      ToolInput(
        Vec2.zero,
        hit: hits.firstOrNull,
        extraHits: hits.skip(1).toList(),
        objects: c.objects,
        snapThreshold: 1,
        spaceParameterOn: (_) => spaceParameter,
        placed: false,
      );

  setUp(() {
    ids = 0;
    c = Construction();
    a = added(FreePoint(id: 'a', position: Vec2.zero));
    b = added(FreePoint(id: 'b', position: const Vec2(2, 0)));
    d = added(FreePoint(id: 'd', position: const Vec2(0, 2)));
    o = added(FreePoint(id: 'o', position: const Vec2(1, 1), height: 2));
    ab = added(Segment(id: 'ab', point1: a, point2: b));
    ad = added(Segment(id: 'ad', point1: a, point2: d));
    oa = added(Segment(id: 'oa', point1: o, point2: a));
    pyramid = added(Pyramid(id: 'py', base: [a, b, d], apex: o));
  });

  test('an input is placed unless it says otherwise, and keeps saying so '
      'when its hits are replaced', () {
    expect(const ToolInput(Vec2.zero).placed, isTrue);
    expect(unplaced([a]).withHits([b]).placed, isFalse);
  });

  group('tryResolvePoint', () {
    test('placed, it is the ladder', () {
      final resolved = tryResolvePoint(const ToolInput(Vec2(3, 4)), newId)!;
      expect(resolved.isNew, isTrue);
      expect(resolved.point.position, const Vec2(3, 4));
    });

    test('unplaced, an existing point is taken', () {
      expect(tryResolvePoint(unplaced([o, pyramid]), newId)!.point, same(o));
    });

    test('unplaced, a line of space takes a point by its screen reading', () {
      final (from, to) = oa.spaceParameterExtent!;
      final within = (from! + to!) / 2;
      final resolved = tryResolvePoint(
        unplaced([oa], spaceParameter: within),
        newId,
      )!;
      final glued = resolved.point as PointOnObject;
      expect(glued.curve, same(oa));
      expect(glued.parameter, within);
    });

    test('unplaced, nothing else makes a point: not empty canvas, not a '
        'line of the plane, not a crossing, not a region', () {
      expect(tryResolvePoint(unplaced([]), newId), isNull);
      expect(tryResolvePoint(unplaced([ab]), newId), isNull);
      expect(tryResolvePoint(unplaced([ab, ad]), newId), isNull);
      expect(tryResolvePoint(unplaced([pyramid]), newId), isNull);
      // A line of space seen end-on names no point either.
      expect(tryResolvePoint(unplaced([oa]), newId), isNull);
    });
  });

  group('a tool of space still works on what is under the tap', () {
    test('a segment between two existing points', () {
      final tool = TwoPointTool(
        newId: newId,
        scope: ToolScope.space,
        build: (id, p, q) => Segment(id: id, point1: p, point2: q),
      );
      expect(tool.onInput(unplaced([o])), isA<ToolAccepted>());
      final result = tool.onInput(unplaced([b]));
      final segment =
          ((result as ToolCommitted).command as AddObjectCommand).object
              as Segment;
      expect(segment.point1, same(o));
      expect(segment.point2, same(b));
    });

    test('and makes no point where there is nowhere to put one', () {
      final tool = TwoPointTool(
        newId: newId,
        scope: ToolScope.space,
        build: (id, p, q) => Segment(id: id, point1: p, point2: q),
      );
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      expect(tool.onInput(unplaced([pyramid])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isFalse);
      // The first point is kept when the second tap finds nothing.
      tool.onInput(unplaced([o]));
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isTrue);
    });

    test('the volume of a solid', () {
      final result = VolumeTool(newId: newId).onInput(unplaced([pyramid]));
      expect(
        ((result as ToolCommitted).command as AddObjectCommand).object,
        isA<VolumeMeasurement>(),
      );
    });

    test('the Point tool glues to an edge of space and places nothing '
        'else', () {
      final tool = PointTool(newId: newId);
      expect(
        tool.onInput(unplaced([oa], spaceParameter: 1)),
        isA<ToolCommitted>(),
      );
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      expect(tool.onInput(unplaced([ab])), isA<ToolIgnored>());
    });

    test('the Distance tool between two points, and no stray point', () {
      final tool = DistanceTool(newId: newId);
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      tool.onInput(unplaced([o]));
      expect(tool.onInput(unplaced([a])), isA<ToolCommitted>());
    });

    test('the Angle tool on three points, and no stray point', () {
      final tool = AngleTool(newId: newId);
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      expect(tool.hasPartialInput, isFalse);
      tool.onInput(unplaced([o]));
      tool.onInput(unplaced([a]));
      final result = tool.onInput(unplaced([b]));
      expect(
        ((result as ToolCommitted).command as AddObjectCommand).object,
        isA<VertexAngle>(),
      );
    });

    test('two lines of the plane tapped with no place in it are measured '
        'in space: a LineAngle\'s wedge is read from where it was tapped', () {
      final tool = AngleTool(newId: newId);
      tool.onInput(unplaced([ab]));
      final result = tool.onInput(unplaced([ad]));
      expect(
        ((result as ToolCommitted).command as AddObjectCommand).object,
        isA<SpaceLineAngle>(),
      );
      // Placed, the same two taps are the planar angle they always were.
      final placedTool = AngleTool(newId: newId);
      placedTool.onInput(
        ToolInput(const Vec2(1, 0), hit: ab, objects: c.objects),
      );
      final planar = placedTool.onInput(
        ToolInput(const Vec2(0, 1), hit: ad, objects: c.objects),
      );
      expect(
        ((planar as ToolCommitted).command as AddObjectCommand).object,
        isA<LineAngle>(),
      );
      // One unplaced tap of the two is enough to lose the wedge.
      final mixed = AngleTool(newId: newId);
      final l = added(LineThroughTwoPoints(id: 'bd', point1: b, point2: d));
      mixed.onInput(ToolInput(const Vec2(1, 0), hit: ab, objects: c.objects));
      final other = mixed.onInput(unplaced([l]));
      expect(
        ((other as ToolCommitted).command as AddObjectCommand).object,
        isA<SpaceLineAngle>(),
      );
    });

    test('the Plane tool through three existing points; an empty tap adds '
        'no corner', () {
      final tool = PlaneTool(newId: newId);
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      tool.onInput(unplaced([a]));
      tool.onInput(unplaced([b]));
      expect(tool.onInput(unplaced([o])), isA<ToolCommitted>());
    });

    test('a perpendicular from an existing point to a plane; an empty tap '
        'makes no point', () {
      final floor = added(
        ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
      );
      final tool = PointAndPlaneTool(
        newId: newId,
        build: buildPerpendicularToPlane,
      );
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      tool.onInput(unplaced([o]));
      expect(tool.onInput(unplaced([floor])), isA<ToolCommitted>());
    });

    test('a pyramid\'s base is not closed by a tap with no place', () {
      final tool = PyramidTool(newId: newId);
      for (final corner in [a, b, d]) {
        tool.onInput(ToolInput(Vec2.zero, hit: corner, objects: c.objects));
      }
      expect(tool.onInput(unplaced([])), isA<ToolIgnored>());
      // The first corner itself still closes it.
      expect(tool.onInput(unplaced([a])), isA<ToolAccepted>());
    });

    test('the Intersection tool takes a line and a plane', () {
      final floor = added(
        ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
      );
      final up = added(
        Segment(
          id: 'up',
          point1: o,
          point2: added(
            FreePoint(id: 'q', position: const Vec2(1, 1), height: -1),
          ),
        ),
      );
      final tool = IntersectionTool(newId: newId);
      tool.onInput(unplaced([up]));
      expect(tool.onInput(unplaced([floor])), isA<ToolCommitted>());
    });
  });
}
