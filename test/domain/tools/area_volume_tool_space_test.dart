// Intent 004, milestone 4: the Area tool on regions of space, and the
// Volume tool.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/commands/set_surface_part_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/surface_area_measurement.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/construction/objects/volume_measurement.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/projective/absolute.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/surface_area_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/volume_tool.dart';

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

  T added<T extends GeoObject>(T object) {
    c.add(object);
    return object;
  }

  ToolInput tap(List<GeoObject> hits, {int? face, GeoPlane? plane}) =>
      ToolInput(
        Vec2.zero,
        hit: hits.firstOrNull,
        extraHits: hits.skip(1).toList(),
        objects: c.objects,
        plane: plane,
        faceUnder: (_) => face,
      );

  T commit<T extends GeoObject>(ToolResult result) {
    expect(result, isA<ToolCommitted>());
    final command = (result as ToolCommitted).command;
    expect(command, isA<AddObjectCommand>(), reason: 'one object, one command');
    command.apply(c);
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
  });

  group('AreaTool', () {
    late AreaTool tool;

    setUp(() => tool = AreaTool(newId: newId));

    test('is a tool of space, and holds nothing between taps', () {
      expect(tool.scope, ToolScope.space);
      expect(tool.hasPartialInput, isFalse);
    });

    test('a polygon of the sheet is the area it always was', () {
      final square = added(Polygon(id: 'p', vertices: [a, b, cc, d]));
      final area = commit<AreaMeasurement>(tool.onInput(tap([square])));
      expect(area.value, 4);
      expect(area.anchor, const Vec2(1, 1));
    });

    test('a polygon over points of space', () {
      final diagonal = added(Polygon(id: 'p', vertices: [o, a, cc]));
      final area = commit<AreaMeasurement>(
        tool.onInput(tap([diagonal, pyramid], face: 1)),
      );
      expect(area.subject, diagonal);
      expect(area.anchor, isNull);
      expect(area.value, closeTo(2, 1e-12));
    });

    test('a tap inside a face of a solid, with no polygon there, measures '
        'that face', () {
      final area = commit<FaceAreaMeasurement>(
        tool.onInput(tap([pyramid], face: 2)),
      );
      expect(area.solid, pyramid);
      expect(area.face, 2);
      expect(area.value, closeTo(math.sqrt(3), 1e-12));
    });

    test('an edge over the face does not hide it, and a polygon drawn on '
        'the face wins', () {
      final ab = added(Segment(id: 'ab', point1: a, point2: b));
      final face = commit<FaceAreaMeasurement>(
        tool.onInput(tap([ab, pyramid], face: 0)),
      );
      expect(face.face, 0);
      final drawn = added(Polygon(id: 'p', vertices: [a, b, o]));
      final area = commit<AreaMeasurement>(
        tool.onInput(tap([ab, drawn, pyramid], face: 1)),
      );
      expect(area.subject, drawn);
    });

    test('the same face twice is one measurement; another face is '
        'another', () {
      commit<FaceAreaMeasurement>(tool.onInput(tap([pyramid], face: 2)));
      expect(tool.onInput(tap([pyramid], face: 2)), isA<ToolIgnored>());
      commit<FaceAreaMeasurement>(tool.onInput(tap([pyramid], face: 3)));
      expect(c.objects.whereType<FaceAreaMeasurement>(), hasLength(2));
    });

    test('a tap on a solid where no face is under the pointer, on a plane, '
        'or on nothing is ignored', () {
      final floor = added(
        ThreePointPlane(id: 'f', point1: a, point2: b, point3: d),
      );
      expect(tool.onInput(tap([pyramid])), isA<ToolIgnored>());
      expect(tool.onInput(tap([floor])), isA<ToolIgnored>());
      expect(tool.onInput(tap([])), isA<ToolIgnored>());
      expect(tool.onInput(tap([a])), isA<ToolIgnored>());
    });

    test('a region of another plane is measured from here', () {
      final wall = added(
        ThreePointPlane(id: 'w', point1: a, point2: b, point3: o),
      );
      final corners = [
        for (final (i, at) in const [
          Vec2(0, 0),
          Vec2(1, 0),
          Vec2(0, 1),
        ].indexed)
          added(FreePoint(id: 'w$i', position: at, plane: wall)),
      ];
      final triangle = added(Polygon(id: 'p', vertices: corners));
      // The base plane is active; the triangle lives in the wall.
      final area = commit<AreaMeasurement>(tool.onInput(tap([triangle])));
      expect(area.value, closeTo(0.5, 1e-12));
      expect(area.sheet, Sheet.of(wall));
    });
  });

  group('VolumeTool', () {
    late VolumeTool tool;

    setUp(() => tool = VolumeTool(newId: newId));

    test('one tap on a solid: its volume, in one command', () {
      expect(tool.scope, ToolScope.space);
      final volume = commit<VolumeMeasurement>(tool.onInput(tap([pyramid])));
      expect(volume.solid, pyramid);
      expect(volume.value, closeTo(8 / (3 * math.sqrt2), 1e-12));
      expect(tool.hasPartialInput, isFalse);
      // Its text starts under the anchor it shares with the solid's
      // name, which the default offset puts over it.
      expect(volume.attributes.labelDy, VolumeTool.belowTheName);
      expect(pyramid.attributes.labelDy, lessThan(0));
    });

    test('a tap on an edge or a region over the solid still finds it', () {
      final ab = added(Segment(id: 'ab', point1: a, point2: b));
      final drawn = added(Polygon(id: 'p', vertices: [a, b, o]));
      commit<VolumeMeasurement>(tool.onInput(tap([ab, drawn, pyramid])));
    });

    test('a second volume of the same solid is refused', () {
      commit<VolumeMeasurement>(tool.onInput(tap([pyramid])));
      expect(tool.onInput(tap([pyramid])), isA<ToolIgnored>());
    });

    test('a tap on no solid is ignored', () {
      expect(tool.onInput(tap([a])), isA<ToolIgnored>());
      expect(tool.onInput(tap([])), isA<ToolIgnored>());
    });

    test('does nothing in another geometry', () {
      expect(
        tool.onInput(
          ToolInput(Vec2.zero, hit: pyramid, absolute: Absolute.hyperbolic),
        ),
        isA<ToolIgnored>(),
      );
    });
  });

  // Intent 017.
  group('SurfaceAreaTool', () {
    late SurfaceAreaTool tool;

    setUp(() => tool = SurfaceAreaTool(newId: newId));

    test('one tap on a solid: its whole surface, in one command, a line '
        'under where its volume goes', () {
      expect(tool.scope, ToolScope.space);
      final surface = commit<SurfaceAreaMeasurement>(
        tool.onInput(tap([pyramid])),
      );
      expect(surface.solid, pyramid);
      expect(surface.lateral, isFalse);
      expect(surface.value, closeTo(4 + 4 * math.sqrt(3), 1e-12));
      expect(tool.hasPartialInput, isFalse);
      expect(
        surface.attributes.labelDy,
        greaterThan(VolumeTool.belowTheName + 16),
        reason: 'a line of text under the volume',
      );
    });

    test('a tap on an edge or a region over the solid still finds it', () {
      final ab = added(Segment(id: 'ab', point1: a, point2: b));
      final drawn = added(Polygon(id: 'p', vertices: [a, b, o]));
      commit<SurfaceAreaMeasurement>(tool.onInput(tap([ab, drawn, pyramid])));
    });

    test('a second whole surface is refused; once the first reads the '
        'side alone, the solid takes another', () {
      final first = commit<SurfaceAreaMeasurement>(
        tool.onInput(tap([pyramid])),
      );
      expect(tool.onInput(tap([pyramid])), isA<ToolIgnored>());
      SetSurfacePartCommand(
        measurementId: first.id,
        from: false,
        to: true,
      ).apply(c);
      final second = commit<SurfaceAreaMeasurement>(
        tool.onInput(tap([pyramid])),
      );
      expect(first.value, closeTo(4 * math.sqrt(3), 1e-12));
      expect(second.value, closeTo(4 + 4 * math.sqrt(3), 1e-12));
      expect(tool.onInput(tap([pyramid])), isA<ToolIgnored>());
    });

    test('the Area tool on the same solid still reads one face', () {
      final face = commit<FaceAreaMeasurement>(
        AreaTool(newId: newId).onInput(tap([pyramid], face: 1)),
      );
      expect(face.value, closeTo(math.sqrt(3), 1e-12));
    });

    test('a tap on no solid is ignored, and so is every tap in another '
        'geometry', () {
      expect(tool.onInput(tap([a])), isA<ToolIgnored>());
      expect(tool.onInput(tap([])), isA<ToolIgnored>());
      expect(
        tool.onInput(
          ToolInput(Vec2.zero, hit: pyramid, absolute: Absolute.hyperbolic),
        ),
        isA<ToolIgnored>(),
      );
    });
  });
}
