import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/active_plane_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/area_measurement.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_solid_intersection_point.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/round_section.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/projective/space/round_section.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/plane_patch.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

import '../editor_container.dart';

/// Intent 015 on the canvas: a plane and a cone, tapped, give their
/// section, and points, areas and drags find it; with a mouse at a wide
/// window and by touch at a phone's.
void main() {
  late ProviderContainer container;
  var ids = 0;
  String newId() => 'n${ids++}';

  Construction figure() => container.read(constructionProvider).construction;
  RoundSection section() => figure().objects.whereType<RoundSection>().single;

  /// The point of the section's plane at [p], in space.
  Vec3 lift(Vec2 p) => section().sheet.frame!.lift(p);

  /// A cone of radius 110 and height 150, and the plane parallel to a
  /// line of its side that cuts it in a parabola closed by the base.
  Future<void> pumpEditor(WidgetTester tester, Size screen) async {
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
    const hidden = ObjectAttributes(visible: false);
    FreePoint at(String id, double x, double y, double h) =>
        FreePoint(id: id, position: Vec2(x, y), height: h, attributes: hidden);
    final o = at('o', 190, -420, 0);
    final r = at('r', 300, -420, 0);
    final a = at('a', 190, -420, 150);
    final base = CircleCenterPoint(id: 'base', center: o, onCircle: r);
    final p1 = at('p1', 150, -420, 0);
    final p2 = at('p2', 150, -400, 0);
    final p3 = at('p3', 260, -420, 150);
    for (final object in <GeoObject>[
      o,
      r,
      a,
      base,
      Cone(id: 'cone', base: base, apex: a),
      p1,
      p2,
      p3,
      ThreePointPlane(id: 'pl', point1: p1, point2: p2, point3: p3),
    ]) {
      figure().add(object);
    }
    await tester.pump();
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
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

      /// The cone, by its side, and then the plane, where its patch
      /// shows past the cone.
      Future<void> cut(WidgetTester tester, Tool tool) async {
        await use(tester, tool);
        await tapAt(tester, const Vec3(190, -500, 20));
        expect((tool as ToolInputPreview).previewObjectIds, ['cone']);
        final view = CanvasViewport(container.read(viewportProvider));
        final canvas = tester.getSize(find.byType(GeometryCanvas));
        final patch = planePatch(
          figure().byId('pl')! as GeoPlane,
          figure().objects,
          minHalfExtent: view.screenToWorldLength(patchMinHalfExtentPx),
        )!;
        final middle = (patch[0] + patch[2]) * 0.5;
        final clear = [for (final corner in patch) corner * 0.8 + middle * 0.2]
            .firstWhere(
              (p) =>
                  const SpaceHitTester()
                      .hitTest(
                        figure().objects,
                        view,
                        canvas,
                        view.spaceToScreen(p),
                        8,
                      )
                      ?.id ==
                  'pl',
            );
        await tapAt(tester, clear);
      }

      for (final (toolName, build) in <(String, Tool Function())>[
        ('Section', () => SectionTool(newId: newId)),
        ('Intersection', () => IntersectionTool(newId: newId)),
      ]) {
        testWidgets('two taps with $toolName cut the cone in a filled '
            'region, in one undo step', (tester) async {
          await pumpEditor(tester, screen);
          await cut(tester, build());
          expect(section().cut!.kind, RoundCutKind.parabola);
          expect(section().cut!.cutsBase, isTrue);
          expect(section().attributes.fillAlpha, SectionTool.defaultFillAlpha);
          container.read(commandStackProvider.notifier).undo();
          await tester.pumpAndSettle();
          expect(figure().objects.whereType<RoundSection>(), isEmpty);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('a point put on the curved edge slides along it and '
          'stops at its end; on the straight edge a point is on that edge', (
        tester,
      ) async {
        await pumpEditor(tester, screen);
        await cut(tester, SectionTool(newId: newId));
        final plane = figure().byId('pl')! as GeoPlane;
        container.read(activePlaneProvider.notifier).set(plane.id);
        await use(tester, PointTool(newId: newId));
        final arc = section().cut!.arcs.single;
        final top = arc.pieces.first.end;
        await tapAt(tester, lift(top));
        final glued = figure().objects.whereType<PointOnObject>().single;
        expect(glued.curve, same(section()));
        expect(glued.position!.distanceTo(top), lessThan(3));

        final chord = section().cut!.edges.whereType<CutChord>().single;
        // On the straight edge it is on that edge (intent 020): the side
        // as a segment over its two hidden ends, and the point, in one
        // step. Intent 015 left a free point of the plane here.
        final before = figure().objects.length;
        final middle = chord.start.lerp(chord.end, 0.5);
        await tapAt(tester, lift(middle));
        expect(figure().objects, hasLength(before + 4));
        final onSide = figure().objects.last as PointOnObject;
        final side = onSide.curve as Segment;
        expect({side.start, side.end}, {chord.start, chord.end});
        expect(side.point1.isInternal && side.point2.isInternal, isTrue);
        expect(onSide.position!.distanceTo(middle), lessThan(3));
        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(figure().objects, hasLength(before));
        container.read(commandStackProvider.notifier).redo();
        await tester.pumpAndSettle();
        expect(figure().objects, hasLength(before + 4));

        // Down the curve and on past its end.
        await use(tester, null);
        final start = glued.parameter;
        final way = arc.polyline(0.5);
        final gesture = await tester.startGesture(
          onScreen(tester, glued.spacePosition!),
          kind: kind,
        );
        for (final p in way.skip(way.length ~/ 2)) {
          await gesture.moveTo(onScreen(tester, lift(p)));
          await tester.pump();
        }
        await gesture.moveTo(
          onScreen(tester, lift(arc.end + (arc.end - arc.start) * 0.3)),
        );
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
        expect(glued.position!.distanceTo(arc.end), lessThan(1e-6));
        expect(glued.spacePosition!.z, closeTo(0, 1e-6));

        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(glued.parameter, start);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Intersection, a line and the cone: the meet by the tap, '
          'then the other, then nothing', (tester) async {
        await pumpEditor(tester, screen);
        // Level, 60 up, where the cone's radius is 66.
        const hidden = ObjectAttributes(visible: false);
        final ends = [
          for (final (id, x) in const [('la', 60.0), ('lb', 320.0)])
            FreePoint(
              id: id,
              position: Vec2(x, -420),
              height: 60,
              attributes: hidden,
            ),
        ];
        final line = Segment(id: 'line', point1: ends[0], point2: ends[1]);
        for (final object in <GeoObject>[...ends, line]) {
          figure().add(object);
        }
        await tester.pump();
        Iterable<LineSolidIntersectionPoint> meets() =>
            figure().objects.whereType<LineSolidIntersectionPoint>();

        final tool = IntersectionTool(newId: newId);
        await use(tester, tool);
        for (final x in [256.0, 124.0]) {
          await tapAt(tester, const Vec3(80, -420, 60));
          expect(tool.previewObjectIds, ['line']);
          // On the cone's side, below the line and to its right.
          await tapAt(tester, const Vec3(225, -495, 15));
          final made = meets().last;
          expect(made.solid.id, 'cone');
          expect(
            made.spacePosition!.distanceTo(Vec3(x, -420, 60)),
            lessThan(1e-9),
          );
        }
        await tapAt(tester, const Vec3(80, -420, 60));
        await tapAt(tester, const Vec3(225, -495, 15));
        expect(meets(), hasLength(2));

        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(meets(), hasLength(1));
        expect(tester.takeException(), isNull);
      });

      testWidgets('its area, from a tap on its edge, follows the plane', (
        tester,
      ) async {
        await pumpEditor(tester, screen);
        await cut(tester, SectionTool(newId: newId));
        await use(tester, AreaTool(newId: newId));
        await tapAt(tester, lift(section().cut!.arcs.single.pieces.first.end));
        final area = figure().objects.whereType<AreaMeasurement>().single;
        expect(area.subject, same(section()));
        final before = area.value!;
        for (final id in const ['p1', 'p2', 'p3']) {
          final p = figure().byId(id)! as FreePoint;
          figure().moveFreePoint(id, p.chartPosition + const Vec2(20, 0));
        }
        await tester.pump();
        expect((area.value! - before).abs(), greaterThan(100));
        expect(area.value, closeTo(section().cut!.area, 1e-9));
        expect(area.value, lessThan(math.pi * 110 * 110));
        expect(tester.takeException(), isNull);
      });
    });
  }
}
