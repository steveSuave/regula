// Intent 021: the Cut tool, at tool, command and session level.

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/round_part.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/translated_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/cut_tool.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/solid_cut.dart';
import 'package:regula/domain/tools/space_slide_session.dart';
import 'package:regula/domain/tools/tool.dart';

void main() {
  late Construction c;
  late Prism cube;
  late List<GeoPoint> corners;
  late ThreePointPlane plane;
  late PointOnObject r;
  late CutTool tool;
  var ids = 0;
  String newId() => 'n${ids++}';

  Segment edge(int i, int j) => c.objects.whereType<Segment>().firstWhere(
    (s) => {s.point1, s.point2}.containsAll([corners[i], corners[j]]),
  );

  PointOnObject glue(String id, int i, int j, double fraction) {
    final host = edge(i, j);
    final at =
        corners[i].spacePosition! +
        (corners[j].spacePosition! - corners[i].spacePosition!) * fraction;
    final planar = host.line;
    final point = planar != null
        ? PointOnObject(
            id: id,
            curve: host,
            parameter: planar.parameterAt(Vec2(at.x, at.y)),
          )
        : PointOnObject.onSpaceLine(
            id: id,
            curve: host,
            parameter: host.spaceParameterOf(at)!,
          );
    c.add(point);
    return point;
  }

  /// A tap on [hits], the solid tapped at [at] and seen along [view].
  ToolInput tap(
    List<GeoObject> hits, {
    Vec3? at,
    Vec3? view = const Vec3(0, 0, -1),
  }) => ToolInput(
    Vec2.zero,
    hit: hits.firstOrNull,
    extraHits: hits.skip(1).toList(),
    objects: c.objects,
    surfacePointOn: (solid) => at,
    viewDirection: view,
  );

  Command committed(ToolResult result) => (result as ToolCommitted).command;

  List<PolyhedronPart> parts() =>
      c.objects.whereType<PolyhedronPart>().toList();

  /// The corner of the cube at corner 0, and far from it.
  late Vec3 nearCorner;
  late Vec3 farCorner;

  /// A cube of side 2, and the plane through the midpoints of the three
  /// edges at its corner 0.
  setUp(() {
    ids = 0;
    c = Construction();
    final cubes = CubeTool(newId: newId)
      ..onInput(ToolInput(Vec2.zero, objects: c.objects));
    (cubes.onInput(
      ToolInput(const Vec2(2, 0), objects: c.objects),
    ) as ToolCommitted).command.apply(c);
    cube = c.objects.whereType<Prism>().single;
    corners = [
      ...cube.base,
      cube.top,
      ...c.objects.whereType<TranslatedPoint>().where(
        (t) => identical(t.vectorTo, cube.top),
      ),
    ];
    final p = glue('p', 0, 1, 0.5);
    final q = glue('q', 0, 3, 0.5);
    r = glue('r', 0, 4, 0.5);
    plane = ThreePointPlane(id: 'w', point1: p, point2: q, point3: r);
    c.add(plane);
    tool = CutTool(newId: newId);
    nearCorner = cube.spaceVertices![0];
    farCorner = cube.spaceVertices![6];
  });

  test('a plane and then the solid, tapped by its far corner: the large '
      'part, the section, and the cube and its twelve edges hidden, in '
      'one command that undo takes back whole', () {
    expect(tool.onInput(tap([plane])), isA<ToolAccepted>());
    expect(tool.hasPartialInput, isTrue);
    expect(tool.previewObjectIds, [plane.id]);
    final command = committed(tool.onInput(tap([cube], at: farCorner)));
    expect(tool.hasPartialInput, isFalse);
    final before = c.objects.length;
    command.apply(c);
    final part = parts().single;
    expect(part.volume, closeTo(8 - 1 / 6, 1e-12));
    expect(c.objects.whereType<SectionPolygon>().single.sideCount, 3);
    expect(c.objects.length, before + 2);
    expect(cube.attributes.visible, isFalse);
    final edges = c.objects.whereType<Segment>().toList();
    expect(edges, hasLength(12));
    expect(edges.every((e) => !e.attributes.visible), isTrue);
    // Its corners stay.
    expect(corners.every((p) => p.attributes.visible), isTrue);
    expect(part.attributes.visible, isTrue);

    command.undo(c);
    expect(c.objects.length, before);
    expect(cube.attributes.visible, isTrue);
    expect(edges.every((e) => e.attributes.visible), isTrue);
  });

  test('the solid and then the plane, tapped by the corner the plane cuts '
      'off: the small part', () {
    expect(tool.onInput(tap([cube], at: nearCorner)), isA<ToolAccepted>());
    expect(tool.previewObjectIds, [cube.id]);
    committed(tool.onInput(tap([plane]))).apply(c);
    expect(parts().single.volume, closeTo(1 / 6, 1e-12));
  });

  test('the two taps give sides of opposite sign, whichever way the '
      'plane\'s normal looks', () {
    tool.onInput(tap([cube], at: nearCorner));
    committed(tool.onInput(tap([plane]))).apply(c);
    final small = parts().single;
    tool.onInput(tap([plane]));
    // The cube is hidden now and would not be under a tap; shown again,
    // it is cut on its other side.
    committed(tool.onInput(tap([cube], at: farCorner))).apply(c);
    final large = parts().last;
    expect(large.side, -small.side);
    expect(small.volume! + large.volume!, closeTo(8, 1e-12));
    // The section was made once.
    expect(c.objects.whereType<SectionPolygon>(), hasLength(1));
  });

  test('a section that is there already is not made again', () {
    c.add(SectionPolygon(id: 's', plane: plane, solid: cube));
    tool.onInput(tap([plane]));
    final command = committed(tool.onInput(tap([cube], at: farCorner)));
    final before = c.objects.length;
    command.apply(c);
    expect(c.objects.length, before + 1);
    expect(c.objects.whereType<SectionPolygon>(), hasLength(1));
  });

  test('with nothing held, a tap on a part gives its other part, once', () {
    tool.onInput(tap([plane]));
    committed(tool.onInput(tap([cube], at: farCorner))).apply(c);
    final large = parts().single;
    final command = committed(tool.onInput(tap([large])));
    expect(command, isA<AddObjectCommand>());
    command.apply(c);
    final small = parts().last;
    expect(small.side, -large.side);
    expect(small.volume, closeTo(1 / 6, 1e-12));
    expect(tool.hasPartialInput, isFalse);
    // With both there, a part is a solid to cut: the tap holds it. Its
    // own plane is the one that cannot cut it.
    for (final part in [large, small]) {
      expect(tool.onInput(tap([part])), isA<ToolAccepted>());
      expect(tool.previewObjectIds, [part.id]);
      final own = tool.onInput(tap([plane]));
      expect((own as ToolIgnored).why, ScopeRefusal.notUsable);
      expect(tool.hasPartialInput, isFalse);
    }
    expect(parts(), hasLength(2));
  });

  test('the same cut on the same side twice is refused', () {
    tool.onInput(tap([plane]));
    committed(tool.onInput(tap([cube], at: farCorner))).apply(c);
    tool.onInput(tap([plane]));
    final again = tool.onInput(tap([cube], at: farCorner));
    expect((again as ToolIgnored).why, ScopeRefusal.alreadyThere);
    expect(parts(), hasLength(1));
  });

  test('a tap that names no point of the solid, or one on the plane, '
      'takes the side the viewer is on', () {
    final normal = plane.frame!.normal;
    for (final at in [null, r.spacePosition]) {
      for (final sign in const [1.0, -1.0]) {
        final fresh = CutTool(newId: newId)..onInput(tap([plane]));
        final command = committed(
          fresh.onInput(tap([cube], at: at, view: normal * -sign)),
        )..apply(c);
        expect(parts().single.side, sign.toInt());
        command.undo(c);
      }
    }
    // With no view to go by, the side the normal points to.
    final fresh = CutTool(newId: newId)..onInput(tap([plane]));
    committed(fresh.onInput(tap([cube], view: null))).apply(c);
    expect(parts().single.side, 1);
  });

  test('each tap is read for the kind still missing: the solid behind the '
      'plane\'s patch, and the plane behind the solid', () {
    tool.onInput(tap([plane]));
    committed(tool.onInput(tap([plane, cube], at: farCorner))).apply(c);
    expect(parts(), hasLength(1));
    final other = CutTool(newId: newId)..onInput(tap([cube], at: nearCorner));
    committed(other.onInput(tap([cube, plane]))).apply(c);
    expect(parts(), hasLength(2));
  });

  test('what it cannot use it says: nothing under the tap that is a '
      'plane or a solid, a second plane, a second solid, a part of a '
      'sphere, a part by its own plane', () {
    expect(tool.onInput(tap([])), isA<ToolIgnored>());
    expect((tool.onInput(tap([])) as ToolIgnored).why, isNull);
    expect(
      (tool.onInput(tap([corners[0]])) as ToolIgnored).why,
      ScopeRefusal.wantsPlaneAndSolid,
    );
    tool.onInput(tap([plane]));
    expect(
      (tool.onInput(tap([plane])) as ToolIgnored).why,
      ScopeRefusal.wantsSolid,
    );
    tool.reset();
    expect(tool.hasPartialInput, isFalse);
    expect(tool.previewObjectIds, isEmpty);
    expect(tool.previewPositions, isEmpty);
    tool.onInput(tap([cube], at: farCorner));
    expect(
      (tool.onInput(tap([cube], at: farCorner)) as ToolIgnored).why,
      ScopeRefusal.wantsPlane,
    );
    tool.reset();
    final sphere = Sphere(id: 'ball', centre: corners[0], through: corners[1]);
    c.add(sphere);
    // A sphere is cut (stage C); the part of it is not cut again.
    tool.onInput(tap([plane]));
    final cap = committed(tool.onInput(tap([sphere])))..apply(c);
    final round = c.objects.whereType<RoundPart>().single;
    tool.onInput(tap([plane]));
    expect(
      (tool.onInput(tap([round])) as ToolIgnored).why,
      ScopeRefusal.notUsable,
    );
    expect(tool.hasPartialInput, isFalse);
    cap.undo(c);
    // A part is not cut by its own plane.
    tool.onInput(tap([plane]));
    committed(tool.onInput(tap([cube], at: farCorner))).apply(c);
    tool.onInput(tap([plane]));
    expect(
      (tool.onInput(tap([parts().single])) as ToolIgnored).why,
      ScopeRefusal.notUsable,
    );
    expect(tool.scope, ToolScope.space);
  });

  test('a point of the plane slid along its edge, as a gesture: the part '
      'follows every frame and the one command leaves it there', () {
    tool.onInput(tap([cube], at: nearCorner));
    committed(tool.onInput(tap([plane]))).apply(c);
    final small = parts().single;
    committed(tool.onInput(tap([small]))).apply(c);
    final large = parts().last;
    final from = r.parameter;
    final session = SpaceSlideSession.start(c, r)!;
    for (var k = 1; k <= 50; k++) {
      session.update(from + k * 0.01);
      // A corner cut off with legs 1, 1 and what r has slid to.
      final leg = (r.spacePosition! - nearCorner).norm;
      expect(small.volume, closeTo(leg / 6, 1e-12));
      expect(small.volume! + large.volume!, closeTo(8, 1e-12));
    }
    session.end()!.apply(c);
    expect((r.spacePosition! - nearCorner).norm, closeTo(1.5, 1e-12));
    expect(small.volume, closeTo(0.25, 1e-12));
  });

  group('solidEdgeSegments', () {
    test('a cube has its twelve, and loses those of a corner that is '
        'gone', () {
      expect(solidEdgeSegments(c.objects, cube), hasLength(12));
      final without = c.objects.where((o) => !identical(o, corners[6]));
      expect(solidEdgeSegments(without, cube), hasLength(9));
      final fewer = c.objects.where(
        (o) => !identical(o, edge(0, 1)) && !identical(o, edge(5, 6)),
      );
      expect(solidEdgeSegments(fewer, cube), hasLength(10));
    });

    test('a pyramid has those between its base and its apex, and a '
        'sphere none', () {
      final pyramid = Pyramid(
        id: 'pyr',
        base: cube.base.sublist(0, 3),
        apex: cube.top,
      );
      // Two sides of the cube's base and the upright edge at corner 0:
      // the others were never drawn.
      expect(solidEdgeSegments(c.objects, pyramid), hasLength(3));
      expect(
        solidEdgeSegments(
          c.objects,
          Sphere(id: 'ball', centre: corners[0], through: corners[1]),
        ),
        isEmpty,
      );
    });
  });
}
