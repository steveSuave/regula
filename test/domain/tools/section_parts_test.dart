// Intent 020: a tap on a corner or a straight side of a section hands
// the tool a point or a segment, made by the tap and added by the
// command of what the tool builds.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/command.dart';
import 'package:regula/domain/commands/macro_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/midpoint.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/section_corner.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/midpoint_tool.dart';
import 'package:regula/domain/tools/plane_scope.dart';
import 'package:regula/domain/tools/point_and_line_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/section_parts.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';

import '../../kitchen_sink.dart';

void main() {
  var ids = 0;
  String newId() => 'n${ids++}';

  group('offeredSectionParts', () {
    test('a cone\'s triangle offers its two rim corners and its three '
        'sides, each where the section has it', () {
      final c = buildRoundSections();
      final triangle = c.byId('triangle')! as RoundSection;
      final offered = offeredSectionParts([triangle]);
      final corners = offered.whereType<SectionCorner>().toList();
      expect(
        [for (final k in corners) k.name],
        const [SectionCornerName.rim(0, 0), SectionCornerName.rim(0, 1)],
      );
      for (final corner in corners) {
        expect(corner.position, triangle.cornerAt(corner.name));
        expect(corner.id, offeredSectionPartId);
      }
      final sides = offered.whereType<Segment>().toList();
      expect(
        {for (final side in sides) sectionSideNamed(side)!.$2},
        {CutChord.baseChord, CutChord.sideLine0, CutChord.sideLine1},
      );
      for (final side in sides) {
        final (section, number) = sectionSideNamed(side)!;
        expect(section, same(triangle));
        final (_, from, to) = triangle.straightSides.firstWhere(
          (s) => s.$1 == number,
        );
        expect((side.start, side.end), (from, to));
      }
    });

    test('a part that is an object is not offered again, and a hidden '
        'section offers nothing', () {
      final c = buildRoundSections();
      final triangle = c.byId('triangle')! as RoundSection;
      final first = offeredSectionParts(c.objects);
      final offer = first.whereType<SectionCorner>().firstWhere(
        (k) => identical(k.section, triangle),
      );
      final corner = SectionCorner(
        id: 'k',
        section: triangle,
        name: offer.name,
      );
      final side = newSectionSide(triangle, CutChord.sideLine0, newId);
      c
        ..add(corner)
        ..add(side.point1)
        ..add(side.point2)
        ..add(side);
      final second = offeredSectionParts(c.objects);
      expect(second.length, first.length - 2);
      expect(
        second.whereType<SectionCorner>().any(
          (k) => identical(k.section, triangle) && k.name == corner.name,
        ),
        isFalse,
      );
      c.setAttributes('triangle', triangle.attributes.copyWith(visible: false));
      expect(
        offeredSectionParts(c.objects).any(
          (o) =>
              (o is SectionCorner && identical(o.section, triangle)) ||
              identical(sectionSideNamed(o)?.$1, triangle),
        ),
        isFalse,
      );
    });

    test('a segment between any two points is no side of a section', () {
      final c = buildRoundSections();
      final a = c.byId('ko')! as GeoPoint;
      final b = c.byId('kr')! as GeoPoint;
      expect(sectionSideNamed(Segment(id: 'x', point1: a, point2: b)), isNull);
    });
  });

  group('a tool on a cube cut to a hexagon', () {
    late Construction c;
    late Prism cube;
    late ThreePointPlane plane;
    late SectionPolygon section;
    late PlaneScope scope;

    /// The corner [k] of the section as the hit test would give it:
    /// the point that is there, or the offered one.
    GeoObject corner(int k) {
      final name = section.corners[k].$1;
      return sectionCornerOf(section, name, c.objects) ??
          offeredSectionParts(c.objects)
              .whereType<SectionCorner>()
              .firstWhere((o) => o.name == name);
    }

    /// The side [side] of the section likewise.
    GeoObject sideOf(int side) =>
        sectionSideOf(section, side, c.objects) ??
        offeredSectionParts(c.objects)
            .firstWhere((o) => sectionSideNamed(o)?.$2 == side);

    /// A tap on [part] of the section, or on the section alone, with
    /// [above] ranked over them.
    ToolInput tap(
      GeoObject? part, {
      List<GeoObject> above = const [],
      Vec2 at = Vec2.zero,
      GeoPlane? active,
      double snapThreshold = 0,
    }) {
      final hits = [...above, ?part, section];
      return ToolInput(
        at,
        hit: hits.first,
        extraHits: hits.sublist(1),
        objects: c.objects,
        plane: active,
        snapThreshold: snapThreshold,
      );
    }

    /// One tap through the scope: what the tool made of it.
    ToolResult through(Tool tool, ToolInput input) {
      final scoped = scope.adapt(input, tool, newId);
      expect(scoped.refusal, isNull);
      return tool.onInput(scoped.input!);
    }

    Command commit(ToolResult result) {
      final command = scope.commit((result as ToolCommitted).command);
      command.apply(c);
      return command;
    }

    TwoPointTool segmentTool() => TwoPointTool(
      newId: newId,
      build: (id, p, q) => Segment(id: id, point1: p, point2: q),
      scope: ToolScope.space,
    );

    setUp(() {
      ids = 0;
      c = Construction();
      scope = PlaneScope();
      final tool = CubeTool(newId: newId)
        ..onInput(ToolInput(Vec2.zero, objects: c.objects));
      (tool.onInput(
        ToolInput(const Vec2(2, 0), objects: c.objects),
      ) as ToolCommitted).command.apply(c);
      cube = c.objects.whereType<Prism>().single;
      final vertices = cube.spaceVertices!;
      final origin = vertices[0];
      final axes = [
        for (final (i, j) in cube.edges)
          if (i == 0)
            vertices[j] - origin
          else if (j == 0)
            vertices[i] - origin,
      ];
      // x + y + z = 3 in the cube's own coordinates: the hexagon.
      final on = [
        for (var k = 0; k < 3; k++)
          () {
            final at = origin + axes[k] * 1.5;
            return FreePoint(
              id: 'w$k',
              position: Vec2(at.x, at.y),
              height: at.z,
            );
          }(),
      ];
      plane = ThreePointPlane(
        id: 'w',
        point1: on[0],
        point2: on[1],
        point3: on[2],
      );
      section = SectionPolygon(id: 's', plane: plane, solid: cube);
      on.forEach(c.add);
      c
        ..add(plane)
        ..add(section);
      expect(section.sideCount, 6);
    });

    test('Segment on two corners: the two corners and the segment in one '
        'command, undone whole', () {
      final tool = segmentTool();
      final before = c.objects.length;
      expect(through(tool, tap(corner(0))), isA<ToolAccepted>());
      final command = commit(through(tool, tap(corner(1))));
      final corners = c.objects.whereType<SectionCorner>().toList();
      expect(corners, hasLength(2));
      expect(corners.every((k) => !k.isInternal), isTrue);
      final side = c.objects.whereType<Segment>().last;
      expect({side.point1, side.point2}, corners.toSet());
      expect(
        corners[0].spacePosition!.distanceTo(corners[1].spacePosition!),
        closeTo(math.sqrt(2), 1e-12),
      );
      expect(c.objects.length, before + 3);
      command.undo(c);
      expect(c.objects.length, before);
      command.apply(c);
      expect(c.objects.length, before + 3);
    });

    test('a second tap on a corner takes the point that is there', () {
      final tool = segmentTool();
      through(tool, tap(corner(0)));
      commit(through(tool, tap(corner(1))));
      final made = c.objects.whereType<SectionCorner>().toList();
      final midpoint = MidpointTool(newId: newId);
      through(midpoint, tap(corner(0)));
      final command = commit(through(midpoint, tap(corner(1))));
      expect(c.objects.whereType<SectionCorner>(), hasLength(2));
      final middle = c.objects.whereType<Midpoint>().single;
      expect({middle.point1, middle.point2}, made.toSet());
      expect(command, isA<AddObjectCommand>());
    });

    test('a point already on top keeps the tap', () {
      final there = FreePoint(id: 'p', position: const Vec2(9, 9));
      c.add(there);
      final tool = segmentTool();
      // Whichever is nearer the pointer, the point of the figure it is.
      through(tool, tap(there, above: [corner(0)]));
      commit(through(tool, tap(corner(1))));
      final side = c.objects.whereType<Segment>().last;
      expect(side.point1, same(there));
      expect(c.objects.whereType<SectionCorner>(), hasLength(1));
    });

    test('the Point tool on a corner makes the corner, once', () {
      final command = commit(through(PointTool(newId: newId), tap(corner(2))));
      expect(command, isA<AddObjectCommand>());
      final made = c.objects.whereType<SectionCorner>().single;
      expect(made.name, section.corners[2].$1);
      expect(made.position, section.corners[2].$2);
      // And on the same corner again, nothing: it is there.
      expect(corner(2), same(made));
      expect(
        through(PointTool(newId: newId), tap(corner(2))),
        isNot(isA<ToolCommitted>()),
      );
    });

    test('Perpendicular to a side: the side as a segment over two hidden '
        'ends, with the line, in one command', () {
      final (side, from, to) = section.straightSides.first;
      final through0 = FreePoint(
        id: 'p',
        position: (from + to) / 2 + const Vec2(0.1, 0.2),
        plane: plane,
      );
      c.add(through0);
      final tool = PointAndLineTool(newId: newId, build: PerpendicularLine.new);
      final before = c.objects.length;
      through(tool, tap(null, above: [through0], active: plane));
      final command = commit(through(tool, tap(sideOf(side), active: plane)));
      expect(command, isA<MacroCommand>());
      expect(c.objects.length, before + 4);
      final ends = c.objects.whereType<SectionCorner>().toList();
      expect(ends, hasLength(2));
      expect(ends.every((e) => e.isInternal), isTrue);
      final segment = sectionSideOf(section, side, c.objects)!;
      expect(segment.attributes.visible, isTrue);
      expect((segment.start!, segment.end!), (from, to));
      final line = c.objects.whereType<PerpendicularLine>().single;
      expect(line.reference, same(segment));
      expect(line.isDefined, isTrue);
      command.undo(c);
      expect(c.objects.length, before);
      // A second line on the same side reuses the segment.
      command.apply(c);
      through(tool, tap(null, above: [through0], active: plane));
      expect(sideOf(side), same(segment));
      final again = commit(through(tool, tap(sideOf(side), active: plane)));
      expect(again, isA<AddObjectCommand>());
      expect(c.objects.whereType<SectionCorner>(), hasLength(2));
    });

    test('the Point tool on a side glues a point to it', () {
      final (side, from, to) = section.straightSides[1];
      final at = from + (to - from) * 0.3;
      commit(
        through(
          PointTool(newId: newId),
          tap(sideOf(side), at: at, active: plane, snapThreshold: 0.05),
        ),
      );
      final glued = c.objects.whereType<PointOnObject>().last;
      expect(glued.curve, same(sectionSideOf(section, side, c.objects)));
      expect(glued.position!.distanceTo(at), lessThan(1e-12));
    });

    test('what a tool did not build on is not added, and a reset drops '
        'what was held', () {
      final (side, _, _) = section.straightSides.first;
      final before = c.objects.length;
      // Area takes the section from under its own side.
      commit(through(AreaTool(newId: newId), tap(sideOf(side))));
      expect(c.objects.length, before + 1);
      expect(c.objects.last, isA<AreaMeasurement>());
      expect((c.objects.last as AreaMeasurement).subject, same(section));
      // A first corner taken, then the tool is put down.
      final tool = segmentTool();
      through(tool, tap(corner(0)));
      tool.reset();
      scope.reset();
      commit(
        through(
          PointTool(newId: newId),
          ToolInput(const Vec2(7, 7), objects: c.objects),
        ),
      );
      expect(c.objects.length, before + 2);
      expect(c.objects.whereType<SectionCorner>(), isEmpty);
    });

    test('a planar tool reaches a corner through the face it is in, and '
        'not from the base plane', () {
      TwoPointTool circleTool() => TwoPointTool(
        newId: newId,
        build: (id, p, q) => FixedRadiusCircle(id: id, center: p, radius: 1),
      );
      // From the base plane the corner is a point elsewhere.
      expect(
        scope.adapt(tap(corner(0)), circleTool(), newId).refusal,
        ScopeRefusal.notInPlane,
      );
      scope.reset();
      final (i, j) = (section.corners[0].$1.a, section.corners[0].$1.b);
      final face = [
        for (var f = 0; f < cube.faces.length; f++)
          if (cube.faces[f].contains(i) && cube.faces[f].contains(j)) f,
      ].first;
      final facePlane = FacePlane(id: 'face', solid: cube, face: face);
      final tool = circleTool();
      through(tool, tap(corner(0), active: facePlane));
      commit(
        through(
          tool,
          ToolInput(const Vec2(0.5, 0.5), objects: c.objects, plane: facePlane),
        ),
      );
      final circle = c.objects.whereType<FixedRadiusCircle>().single;
      final adapter = circle.center as ChartPoint;
      expect(adapter.source, isA<SectionCorner>());
      expect(c.contains(adapter.source.id), isTrue);
      expect(c.contains('face'), isTrue);
      expect(circle.isDefined, isTrue);
    });
  });
}
