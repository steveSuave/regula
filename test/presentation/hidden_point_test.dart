import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/object_ids.dart';
import 'package:regula/application/providers/active_plane_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/face_area_measurement.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/area_tool.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/two_point_tool.dart';
import 'package:regula/domain/tools/visibility_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';

import '../editor_container.dart';

/// Intent 018, outcome 5, on the canvas: a tool that takes a point from
/// behind a solid says so and rings the point until the next tap.
///
/// The figure is a cube seen from above and turned, so that exactly one
/// corner is hidden: the bottom one farthest from the viewer.
void main() {
  late ProviderContainer container;

  Construction figure() => container.read(constructionProvider).construction;
  CanvasViewport view() => CanvasViewport(container.read(viewportProvider));
  ToolNotifier tools() => container.read(toolProvider.notifier);

  /// The cube's corners, nearest the viewer first.
  List<GeoPoint> corners() =>
      figure().objects
          .whereType<GeoPoint>()
          .where((p) => p.attributes.visible)
          .toList()
        ..sort(
          (p, q) => view()
              .depthOf(q.spacePosition!)
              .compareTo(view().depthOf(p.spacePosition!)),
        );

  const above = ViewportState(rotation: 0.4, tilt: 1);

  Future<void> pumpCube(WidgetTester tester, Size screen) async {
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
    tools().activate(CubeTool(newId: newObjectId));
    for (final at in const [Vec2(0, 0), Vec2(120, 0)]) {
      tools().handleInput(ToolInput(at, objects: figure().objects));
    }
    tools().deactivate();
    expect(corners(), hasLength(8));
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
  }

  /// Looks from [camera], with the cube in the middle of the canvas.
  Future<void> look(WidgetTester tester, ViewportState camera) async {
    container
        .read(viewportProvider.notifier)
        .set(
          fittedViewport(
            figure().objects,
            tester.getSize(find.byType(GeometryCanvas)),
            tilt: camera.tilt,
            rotation: camera.rotation,
          )!,
        );
    await tester.pumpAndSettle();
  }

  Future<void> tap(
    WidgetTester tester,
    GeoPoint point,
    PointerDeviceKind kind,
  ) async {
    await tester.tapAt(
      tester.getTopLeft(find.byType(GeometryCanvas)) +
          view().spaceToScreen(point.spacePosition!),
      kind: kind,
    );
    await tester.pumpAndSettle();
  }

  Set<String> ringed(WidgetTester tester) => tester
      .widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(GeometryCanvas),
          matching: find.byType(CustomPaint),
        ),
      )
      .map((w) => w.painter)
      .whereType<GeometryPainter>()
      .single
      .previewObjectIds;

  Tool segment() => TwoPointTool(
    newId: newObjectId,
    build: (id, p, q) => Segment(id: id, point1: p, point2: q),
    scope: ToolScope.space,
  );

  final took = find.textContaining('hidden behind a solid');

  for (final (name, screen, kind) in const [
    ('wide', Size(1280, 800), PointerDeviceKind.mouse),
    ('phone', Size(400, 800), PointerDeviceKind.touch),
  ]) {
    group(name, () {
      testWidgets('a segment from the hidden corner, and one to it', (
        tester,
      ) async {
        await pumpCube(tester, screen);
        await look(tester, above);
        final near = corners().first;
        final hidden = corners().last;
        tools().activate(segment());

        await tap(tester, hidden, kind);
        expect(
          find.text(
            'Took ${hidden.attributes.name}, which is hidden behind a solid',
          ),
          findsOneWidget,
        );
        expect(ringed(tester), {hidden.id});
        await tap(tester, near, kind);
        expect(took, findsNothing);
        expect(ringed(tester), isEmpty);
        final first = figure().objects.whereType<Segment>().last;
        expect([first.point1, first.point2], [hidden, near]);

        // The other way round the tap that takes it is the last one, after
        // which a tool holds nothing: the ring is the message's own.
        await tap(tester, near, kind);
        expect(took, findsNothing);
        await tap(tester, hidden, kind);
        expect(took, findsOneWidget);
        expect(ringed(tester), {hidden.id});
        await tap(tester, near, kind);
        expect(took, findsNothing);
        expect(ringed(tester), {near.id});
        expect(tester.takeException(), isNull);
      });

      testWidgets('a planar tool that takes it through an adapter, a new '
          'one and one that is there', (tester) async {
        await pumpCube(tester, screen);
        await look(tester, above);
        final near = corners().first;
        final hidden = corners().last;
        // A plane through the hidden corner, standing on the base plane.
        final others = corners()
            .where((p) => p != hidden && p != near)
            .where((p) => p.spacePosition!.z > 1)
            .toList();
        final wall = ThreePointPlane(
          id: 'wall',
          point1: hidden,
          point2: others.first,
          point3: others.last,
        );
        figure().add(wall);
        container.read(activePlaneProvider.notifier).set(wall.id);
        tools().activate(
          TwoPointTool(
            newId: newObjectId,
            build: (id, p, q) =>
                CircleCenterPoint(id: id, center: p, onCircle: q),
          ),
        );
        await tester.pumpAndSettle();
        for (var round = 0; round < 2; round++) {
          await tap(tester, hidden, kind);
          expect(took, findsOneWidget, reason: 'round $round');
          expect(ringed(tester), {hidden.id}, reason: 'round $round');
          await tap(tester, others.first, kind);
          expect(took, findsNothing);
        }
        expect(figure().objects.whereType<CircleCenterPoint>(), hasLength(2));
        expect(
          figure().objects.whereType<ChartPoint>().where(
            (a) => a.source == hidden,
          ),
          hasLength(1),
        );
        // Taken last, by the command and not by the tool's previews.
        await tap(tester, others.first, kind);
        await tap(tester, hidden, kind);
        expect(took, findsOneWidget);
        expect(ringed(tester), {hidden.id});
      });

      testWidgets('nothing is said of a corner that is seen, of a tap that '
          'did not use the point, or looking straight down', (tester) async {
        await pumpCube(tester, screen);
        await look(tester, above);
        final hidden = corners().last;
        final seen = corners().take(7).toList();

        for (final corner in seen) {
          tools().activate(segment());
          await tap(tester, corner, kind);
          expect(ringed(tester), {corner.id});
          expect(took, findsNothing, reason: corner.attributes.name);
        }

        // Area measures the face in front of it.
        tools().activate(AreaTool(newId: newObjectId));
        await tap(tester, hidden, kind);
        expect(figure().objects.whereType<FaceAreaMeasurement>(), hasLength(1));
        expect(took, findsNothing);
        expect(ringed(tester), isEmpty);

        // With no tool the tap selects it, as it always did.
        tools().deactivate();
        await tap(tester, hidden, kind);
        expect(took, findsNothing);

        // From the other side it is the nearest corner.
        await look(
          tester,
          const ViewportState(rotation: 0.4 + 3.141592653589793, tilt: 1),
        );
        tools().activate(segment());
        await tap(tester, hidden, kind);
        expect(ringed(tester), {hidden.id});
        expect(took, findsNothing);

        // Straight down nothing counts as hidden.
        tools().activate(segment());
        await look(tester, const ViewportState(rotation: 0.4));
        final bottom = corners().last;
        await tap(tester, bottom, kind);
        expect(took, findsNothing);
      });

      testWidgets('another tool, undo and Hide leave nothing said', (
        tester,
      ) async {
        await pumpCube(tester, screen);
        await look(tester, above);
        final near = corners().first;
        final hidden = corners().last;
        tools().activate(segment());
        await tap(tester, near, kind);
        await tap(tester, hidden, kind);
        expect(took, findsOneWidget);
        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(took, findsNothing);
        expect(ringed(tester), isEmpty);

        await tap(tester, hidden, kind);
        expect(took, findsOneWidget);
        tools().activate(VisibilityTool.hide());
        await tester.pumpAndSettle();
        expect(took, findsNothing);
        await tap(tester, hidden, kind);
        expect(hidden.attributes.visible, isFalse);
        expect(took, findsNothing);
      });
    });
  }
}
