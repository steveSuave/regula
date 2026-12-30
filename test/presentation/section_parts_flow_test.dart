import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/active_plane_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/length_measurement.dart';
import 'package:regula/domain/construction/objects/perpendicular_line.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/section_corner.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/distance_tool.dart';
import 'package:regula/domain/tools/point_and_line_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/section_parts.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

import '../editor_container.dart';

/// Intent 020 on the canvas: the corners and the sides of a cube's
/// hexagon, tapped with a tool, are a point and a segment; with a mouse
/// at a wide window and by touch at a phone's, turned and in plan.
void main() {
  late ProviderContainer container;
  var ids = 0;
  String newId() => 'n${ids++}';

  Construction figure() => container.read(constructionProvider).construction;
  SectionPolygon section() =>
      figure().objects.whereType<SectionPolygon>().single;
  Iterable<SectionCorner> corners() =>
      figure().objects.whereType<SectionCorner>();

  /// The point of the section's plane at [p], in space.
  Vec3 lift(Vec2 p) => section().sheet.frame!.lift(p);

  /// A cube of side 120 cut through the midpoints of six edges.
  Future<void> pumpEditor(
    WidgetTester tester,
    Size screen, {
    bool turned = true,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    container = await editorContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
    final c = figure();
    final tool = CubeTool(newId: newId)
      ..onInput(ToolInput(const Vec2(130, -480), objects: c.objects));
    (tool.onInput(
      ToolInput(const Vec2(250, -480), objects: c.objects),
    ) as ToolCommitted).command.apply(c);
    final cube = c.objects.whereType<Prism>().single;
    final vertices = cube.spaceVertices!;
    final origin = vertices[0];
    final axes = [
      for (final (i, j) in cube.edges)
        if (i == 0) vertices[j] - origin else if (j == 0) vertices[i] - origin,
    ];
    const hidden = ObjectAttributes(visible: false);
    final on = [
      for (var k = 0; k < 3; k++)
        () {
          final at = origin + axes[k] * 1.5;
          return FreePoint(
            id: 'w$k',
            position: Vec2(at.x, at.y),
            height: at.z,
            attributes: hidden,
          );
        }(),
    ];
    final plane = ThreePointPlane(
      id: 'pl',
      point1: on[0],
      point2: on[1],
      point3: on[2],
    );
    on.forEach(c.add);
    c
      ..add(plane)
      ..add(
        SectionPolygon(
          id: 'cut',
          plane: plane,
          solid: cube,
          attributes: const ObjectAttributes(fillAlpha: 0.35),
        ),
      );
    await tester.pump();
    if (turned) {
      await tester.tap(find.text('3D'));
      await tester.pumpAndSettle();
    }
    expect(section().sideCount, 6);
  }

  for (final (name, screen, kind) in const [
    ('wide, mouse', Size(1280, 800), PointerDeviceKind.mouse),
    ('phone, touch', Size(400, 800), PointerDeviceKind.touch),
  ]) {
    group(name, () {
      Future<void> use(WidgetTester tester, Tool? tool) async {
        final notifier = container.read(toolProvider.notifier);
        tool == null ? notifier.deactivate() : notifier.activate(tool);
        await tester.pumpAndSettle();
      }

      Offset onScreen(WidgetTester tester, Vec3 place) =>
          tester.getTopLeft(find.byType(GeometryCanvas)) +
          CanvasViewport(container.read(viewportProvider)).spaceToScreen(place);

      Future<void> tapAt(WidgetTester tester, Vec3 place) async {
        await tester.tapAt(onScreen(tester, place), kind: kind);
        await tester.pumpAndSettle();
      }

      /// The section's corners with no point of the figure within a
      /// finger of them on screen: such a point would keep the tap, as
      /// it should. Seen from above, the corners on the cube's upright
      /// edges are under the cube's own.
      List<(SectionCornerName, Vec2)> clearCorners(WidgetTester tester) => [
        for (final corner in section().corners)
          if (figure().objects.whereType<GeoPoint>().every(
            (point) =>
                !point.attributes.visible ||
                (onScreen(tester, point.spacePosition!) -
                            onScreen(tester, lift(corner.$2)))
                        .distance >
                    30,
          ))
            corner,
      ];

      /// The sides whose middle, tapped, has the side itself on top:
      /// seen from here an edge of the cube can lie over a side, nearer
      /// the viewer, and then the edge is what a tap takes.
      List<(int, Vec2, Vec2)> sidesOnTop(WidgetTester tester) {
        final view = CanvasViewport(container.read(viewportProvider));
        final canvas = tester.getSize(find.byType(GeometryCanvas));
        final tested = [
          ...figure().objects,
          ...offeredSectionParts(figure().objects),
        ];
        return [
          for (final side in section().straightSides)
            if (sectionSideNamed(
                  const SpaceHitTester().hitTest(
                    tested,
                    view,
                    canvas,
                    view.spaceToScreen(lift(side.$2.lerp(side.$3, 0.5))),
                    GeometryCanvas.hitThresholdFor(kind),
                  )!,
                )?.$2 ==
                side.$1)
              side,
        ];
      }

      TwoPointTool segmentTool() => TwoPointTool(
        newId: newId,
        build: (id, p, q) => Segment(id: id, point1: p, point2: q),
        scope: ToolScope.space,
      );

      for (final turned in [true, false]) {
        testWidgets('Segment on two corners of the hexagon, '
            '${turned ? 'turned' : 'in plan'}: the two corners and '
            'their segment, in one undo step', (tester) async {
          await pumpEditor(tester, screen, turned: turned);
          final before = figure().objects.length;
          final named = clearCorners(tester);
          expect(named.length, greaterThanOrEqualTo(2));
          await use(tester, segmentTool());
          // A few pixels off the first, as a finger is.
          await tester.tapAt(
            onScreen(tester, lift(named[0].$2)) + const Offset(3, -2),
            kind: kind,
          );
          await tester.pumpAndSettle();
          await tapAt(tester, lift(named[1].$2));
          expect(figure().objects, hasLength(before + 3));
          final made = corners().toList();
          expect([for (final k in made) k.name], [named[0].$1, named[1].$1]);
          expect(made.every((k) => k.attributes.name.isNotEmpty), isTrue);
          final joined = figure().objects.last as Segment;
          // Two corners of a regular hexagon of side 60√2: one side,
          // one short diagonal or one long diagonal apart.
          final apart =
              joined.point1.spacePosition!.distanceTo(
                joined.point2.spacePosition!,
              ) /
              (60 * math.sqrt(2));
          expect(
            [1.0, math.sqrt(3), 2.0].any((d) => (apart - d).abs() < 1e-9),
            isTrue,
          );
          expect(
            apart,
            closeTo(
              named[0].$2.distanceTo(named[1].$2) / (60 * math.sqrt(2)),
              1e-12,
            ),
          );
          container.read(commandStackProvider.notifier).undo();
          await tester.pumpAndSettle();
          expect(figure().objects, hasLength(before));
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('with the section\'s plane active, a perpendicular '
          'from a corner to a side, and a point on another side', (
        tester,
      ) async {
        await pumpEditor(tester, screen);
        container.read(activePlaneProvider.notifier).set('pl');
        await tester.pumpAndSettle();
        final named = clearCorners(tester);
        final sides = sidesOnTop(tester);
        expect(sides.length, greaterThanOrEqualTo(2));
        // A side that does not end at the corner.
        final (side, from, to) = sides.firstWhere(
          (s) =>
              s.$2.distanceTo(named[0].$2) > 1 &&
              s.$3.distanceTo(named[0].$2) > 1,
        );
        await use(
          tester,
          PointAndLineTool(newId: newId, build: PerpendicularLine.new),
        );
        await tapAt(tester, lift(named[0].$2));
        await tapAt(tester, lift(from.lerp(to, 0.5)));
        final line = figure().objects.whereType<PerpendicularLine>().single;
        expect(line.through, isA<SectionCorner>());
        expect(
          line.reference,
          same(sectionSideOf(section(), side, figure().objects)),
        );
        expect(line.isDefined, isTrue);
        expect(corners().where((k) => k.isInternal), hasLength(2));

        final (other, a, b) = sides.firstWhere((s) => s.$1 != side);
        await use(tester, PointTool(newId: newId));
        final on = a.lerp(b, 0.5);
        await tapAt(tester, lift(on));
        final glued = figure().objects.last as PointOnObject;
        expect(
          glued.curve,
          same(sectionSideOf(section(), other, figure().objects)),
        );
        expect(glued.position!.distanceTo(on), lessThan(3));
        expect(tester.takeException(), isNull);
      });

      for (final turned in [true, false]) {
        testWidgets('Distance, first tap inside the hexagon, '
            '${turned ? 'turned' : 'in plan'}: its perimeter, in one undo '
            'step; on a corner it is a point as before', (tester) async {
          await pumpEditor(tester, screen, turned: turned);
          final before = figure().objects.length;
          final vertices = section().polygonVertices!;
          final middle =
              vertices.reduce((a, b) => a + b) / vertices.length.toDouble();
          await use(tester, DistanceTool(newId: newId));
          await tapAt(tester, lift(middle));
          expect(figure().objects, hasLength(before + 1));
          final around = figure().objects.last as LengthMeasurement;
          expect(around.subject, same(section()));
          expect(around.value, closeTo(6 * 60 * math.sqrt(2), 1e-9));
          container.read(commandStackProvider.notifier).undo();
          await tester.pumpAndSettle();
          expect(figure().objects, hasLength(before));

          // Two corners: the distance between them, and no perimeter.
          final named = clearCorners(tester);
          await tapAt(tester, lift(named[0].$2));
          await tapAt(tester, lift(named[1].$2));
          expect(figure().objects.whereType<LengthMeasurement>(), isEmpty);
          final between = figure().objects
              .whereType<DistanceMeasurement>()
              .single;
          expect(
            between.value,
            closeTo(named[0].$2.distanceTo(named[1].$2), 1e-9),
          );
          expect(corners(), hasLength(2));
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('from the base plane, the Point tool on a side glues a '
          'point to it where the tap is, in one undo step', (tester) async {
        await pumpEditor(tester, screen);
        expect(container.read(activePlaneProvider), isNull);
        final before = figure().objects.length;
        final (side, a, b) = sidesOnTop(tester).first;
        await use(tester, PointTool(newId: newId));
        // Off the middle, so that a point at the middle would be wrong.
        final on = a.lerp(b, 0.3);
        await tapAt(tester, lift(on));
        // The side's two ends, the side and the point on it.
        expect(figure().objects, hasLength(before + 4));
        final glued = figure().objects.last as PointOnObject;
        expect(
          glued.curve,
          same(sectionSideOf(section(), side, figure().objects)),
        );
        expect(glued.sheet, section().sheet);
        expect(glued.position!.distanceTo(on), lessThan(1));
        expect(glued.spacePosition!.distanceTo(lift(on)), lessThan(1));
        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(figure().objects, hasLength(before));
        expect(tester.takeException(), isNull);
      });

      testWidgets('with no tool a tap on a corner makes nothing, and the '
          'Point tool on it makes the corner', (tester) async {
        await pumpEditor(tester, screen);
        final before = figure().objects.length;
        final (name, at) = clearCorners(tester).first;
        await tapAt(tester, lift(at));
        expect(figure().objects, hasLength(before));
        expect(container.read(selectionProvider), isNotEmpty);
        await use(tester, PointTool(newId: newId));
        await tapAt(tester, lift(at));
        expect(figure().objects, hasLength(before + 1));
        expect(corners().single.name, name);
        // Again, and there is still one: the point that is there is hit.
        await tapAt(tester, lift(at));
        expect(corners(), hasLength(1));
        expect(tester.takeException(), isNull);
      });
    });
  }
}
