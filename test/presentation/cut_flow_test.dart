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
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polyhedron_part.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/section_polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/cut_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/regular_solid_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/screen_figure.dart';
import 'package:regula/presentation/canvas/space_hit_tester.dart';

import '../editor_container.dart';

/// Intent 021 on the canvas: a cube and a level plane three quarters of
/// the way up it, cut by two taps, with a mouse at a wide window and by
/// touch at a phone's.
void main() {
  late ProviderContainer container;
  var ids = 0;
  String newId() => 'n${ids++}';

  Construction figure() => container.read(constructionProvider).construction;
  Prism cube() => figure().objects.whereType<Prism>().single;
  ThreePointPlane plane() =>
      figure().objects.whereType<ThreePointPlane>().single;
  List<PolyhedronPart> parts() =>
      figure().objects.whereType<PolyhedronPart>().toList();

  const side = 120.0;
  const cutAt = 90.0;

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
    final c = figure();
    final tool = CubeTool(newId: newId)
      ..onInput(ToolInput(const Vec2(130, -480), objects: c.objects));
    (tool.onInput(
      ToolInput(const Vec2(250, -480), objects: c.objects),
    ) as ToolCommitted).command.apply(c);
    final base = c.objects.whereType<Prism>().single.spaceVertices!;
    const hidden = ObjectAttributes(visible: false);
    final on = [
      for (final (k, at) in [base[0], base[1], base[3]].indexed)
        FreePoint(
          id: 'w$k',
          position: Vec2(at.x, at.y),
          height: cutAt,
          attributes: hidden,
        ),
    ];
    on.forEach(c.add);
    c.add(
      ThreePointPlane(id: 'pl', point1: on[0], point2: on[1], point3: on[2]),
    );
    await tester.pump();
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
  }

  for (final (name, screen, kind) in const [
    ('wide, mouse', Size(1280, 800), PointerDeviceKind.mouse),
    ('phone, touch', Size(400, 800), PointerDeviceKind.touch),
  ]) {
    group(name, () {
      CanvasViewport view() => CanvasViewport(container.read(viewportProvider));

      Offset onScreen(WidgetTester tester, Vec3 place) =>
          tester.getTopLeft(find.byType(GeometryCanvas)) +
          view().spaceToScreen(place);

      Future<void> tapAt(WidgetTester tester, Vec3 place) async {
        await tester.tapAt(onScreen(tester, place), kind: kind);
        await tester.pumpAndSettle();
      }

      GeoObject? topAt(WidgetTester tester, Vec3 place) =>
          const SpaceHitTester().hitTest(
            figure().objects,
            view(),
            tester.getSize(find.byType(GeometryCanvas)),
            view().spaceToScreen(place),
            GeometryCanvas.hitThresholdFor(kind),
          );

      /// A point of the cube's surface at [height] that is what a tap
      /// there is on: the middle of a side that faces the viewer.
      Vec3 onCubeAt(WidgetTester tester, double height) {
        final solid = cube();
        final canvas = tester.getSize(find.byType(GeometryCanvas));
        for (var face = 2; face < 6; face++) {
          final corners = solid.faceVertices(face)!;
          final middle = corners.reduce((a, b) => a + b) / 4.0;
          final at = Vec3(middle.x, middle.y, height);
          final under = surfacePointUnder(
            figure().objects,
            view(),
            canvas,
            solid,
            view().spaceToScreen(at),
          );
          if (under != null &&
              under.distanceTo(at) < 1e-6 &&
              identical(topAt(tester, at), solid)) {
            return at;
          }
        }
        fail('no side of the cube faces the viewer at height $height');
      }

      /// A point of the plane's patch that a tap takes the plane at.
      Vec3 onPlane(WidgetTester tester) {
        final frame = plane().frame!;
        for (final p in const [
          Vec2(-25, -25),
          Vec2(-25, 60),
          Vec2(60, -25),
          Vec2(145, 60),
          Vec2(60, 145),
          Vec2(145, 145),
        ]) {
          final at = frame.lift(p);
          if (identical(topAt(tester, at), plane())) {
            return at;
          }
        }
        fail('the plane is on top nowhere it was looked for');
      }

      Future<void> use(WidgetTester tester, Tool tool) async {
        container.read(toolProvider.notifier).activate(tool);
        await tester.pumpAndSettle();
      }

      testWidgets('the plane, then the cube low on a side: the slab under '
          'the plane, the cube and its edges hidden, the section made; '
          'then a tap on the part gives the other; each in one undo '
          'step', (tester) async {
        await pumpEditor(tester, screen);
        final before = figure().objects.length;
        final low = onCubeAt(tester, 20);
        final patch = onPlane(tester);
        await use(tester, CutTool(newId: newId));
        await tapAt(tester, patch);
        expect(parts(), isEmpty);
        await tapAt(tester, low);
        final lower = parts().single;
        expect(lower.volume, closeTo(side * side * cutAt, 1e-6));
        expect(figure().objects, hasLength(before + 2));
        expect(
          figure().objects.whereType<SectionPolygon>().single.sideCount,
          4,
        );
        expect(cube().attributes.visible, isFalse);
        expect(
          figure().objects.whereType<Segment>().every(
            (s) => !s.attributes.visible,
          ),
          isTrue,
        );

        // The part is what is under that tap now.
        expect(identical(topAt(tester, low), lower), isTrue);
        await tapAt(tester, low);
        expect(parts(), hasLength(2));
        final upper = parts().last;
        expect(upper.side, -lower.side);
        expect(upper.volume, closeTo(side * side * (side - cutAt), 1e-6));
        // A third tap makes no third part.
        await tapAt(tester, low);
        expect(parts(), hasLength(2));

        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(parts(), hasLength(1));
        container.read(commandStackProvider.notifier).undo();
        await tester.pumpAndSettle();
        expect(figure().objects, hasLength(before));
        expect(cube().attributes.visible, isTrue);
        expect(
          figure().objects.whereType<Segment>().every(
            (s) => s.attributes.visible,
          ),
          isTrue,
        );
      });

      testWidgets('a side of a part, tapped with no tool, is the plane to '
          'work in: a point placed there is in that face of the part, and '
          'stays put while the cutting plane is lowered', (tester) async {
        await pumpEditor(tester, screen);
        final low = onCubeAt(tester, 20);
        final patch = onPlane(tester);
        await use(tester, CutTool(newId: newId));
        await tapAt(tester, patch);
        await tapAt(tester, low);
        final lower = parts().single;
        container.read(toolProvider.notifier).deactivate();
        await tester.pumpAndSettle();

        await tapAt(tester, low);
        final held = container.read(activePlaneProvider.notifier).pending!;
        expect(container.read(activePlaneProvider), held.id);
        expect(identical(held.solid, lower), isTrue);
        expect(held.face, inInclusiveRange(2, 5));
        expect(figure().objects.whereType<FacePlane>(), isEmpty);

        await use(tester, PointTool(newId: newId));
        final before = figure().objects.length;
        await tapAt(tester, low);
        // The face's plane comes with the first thing built in it.
        expect(figure().objects, hasLength(before + 2));
        final face = figure().objects.whereType<FacePlane>().single;
        expect(identical(face, held), isTrue);
        final point = figure().objects.whereType<FreePoint>().last;
        expect(identical(point.sheet.plane, face), isTrue);
        final at = point.spacePosition!;
        expect(at.distanceTo(low), lessThan(1e-6));

        for (final id in const ['w0', 'w1', 'w2']) {
          figure().setFreePointHeight(id, 60);
        }
        await tester.pumpAndSettle();
        expect(lower.volume, closeTo(side * side * 60, 1e-6));
        expect(point.spacePosition!.distanceTo(at), 0);
        // Under the point: the face is cut away whole only when the
        // part is, and then the point has no place.
        for (final id in const ['w0', 'w1', 'w2']) {
          figure().setFreePointHeight(id, -10);
        }
        await tester.pumpAndSettle();
        expect(lower.isDefined, isFalse);
        expect(point.spacePosition, isNull);
        for (final id in const ['w0', 'w1', 'w2']) {
          figure().setFreePointHeight(id, cutAt);
        }
        await tester.pumpAndSettle();
        expect(point.spacePosition!.distanceTo(at), 0);
      });

      testWidgets('the cube on its top, then the plane: the slab over the '
          'plane', (tester) async {
        // By touch at this size the upper slab's sides are within a
        // finger's reach of the cube's top edges, which keep the tap;
        // its top face is what a finger finds.
        await pumpEditor(tester, screen);
        final corners = cube().faceVertices(1)!;
        final top = corners.reduce((a, b) => a + b) / 4.0;
        expect(identical(topAt(tester, top), cube()), isTrue);
        final patch = onPlane(tester);
        await use(tester, CutTool(newId: newId));
        await tapAt(tester, top);
        await tapAt(tester, patch);
        expect(
          parts().single.volume,
          closeTo(side * side * (side - cutAt), 1e-6),
        );
      });
    });
  }
}
