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
import 'package:regula/domain/construction/objects/diameter_sphere.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/sphere_center.dart';
import 'package:regula/domain/construction/objects/sphere_meet_circle.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/midpoint_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/tangent_plane_tool.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/active_plane_chip.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';

import '../editor_container.dart';

/// Intent 019, stage A, on the canvas: two spheres and the circle they
/// meet in, whose plane a plain tap makes the one to work in; a tangent
/// plane; and a centre.
void main() {
  for (final (name, screen, kind) in const [
    ('wide', Size(1280, 800), PointerDeviceKind.mouse),
    ('phone', Size(400, 800), PointerDeviceKind.touch),
  ]) {
    late ProviderContainer container;
    Construction figure() => container.read(constructionProvider).construction;

    Future<void> open(WidgetTester tester) async {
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
    }

    FreePoint point(String id, double x, double y) {
      final p = FreePoint(id: id, position: Vec2(x, y));
      figure().add(p);
      return p;
    }

    Future<void> inSpace(WidgetTester tester) async {
      await tester.pump();
      await tester.tap(find.text('3D'));
      await tester.pumpAndSettle();
    }

    Future<void> use(WidgetTester tester, Tool? tool) async {
      container.read(toolProvider.notifier).activate(tool);
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Vec3 place) async {
      final origin = tester.getTopLeft(find.byType(GeometryCanvas));
      final view = CanvasViewport(container.read(viewportProvider));
      await tester.tapAt(origin + view.spaceToScreen(place), kind: kind);
      await tester.pumpAndSettle();
    }

    testWidgets('two spheres, their circle, and a point in its plane '
        '($name)', (tester) async {
      await open(tester);
      // Radius 40 about two points 72 apart, one behind the other and to
      // the side: the circle faces the viewer.
      figure()
        ..add(
          FixedRadiusSphere(
            id: 'one',
            centre: point('p', 80, -450),
            radius: 40,
          ),
        )
        ..add(
          FixedRadiusSphere(
            id: 'two',
            centre: point('q', 120, -510),
            radius: 40,
          ),
        );
      await inSpace(tester);
      await use(tester, IntersectionTool(newId: newObjectId));
      await tap(tester, const Vec3(55, -450, 10));
      await tap(tester, const Vec3(145, -510, 0));
      final circle = figure().objects.whereType<SphereMeetCircle>().single;
      expect(circle.plane.attributes.visible, isFalse);
      expect(circle.plane.attributes.name, isEmpty);
      expect(container.read(activePlaneProvider), isNull);

      // Its top, with a tool active: no change of plane.
      final top = Vec3(100, -480, circle.circle!.radius);
      await tap(tester, top);
      expect(container.read(activePlaneProvider), isNull);
      // And with none.
      await use(tester, null);
      await tap(tester, top);
      expect(container.read(activePlaneProvider), circle.plane.id);
      expect(
        find.descendant(
          of: find.byType(ActivePlaneChip),
          matching: find.text('In a plane'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // The next point is in it.
      await use(tester, PointTool(newId: newObjectId));
      final before = figure().length;
      final place = circle.plane.frame!.lift(const Vec2(45, 30));
      await tap(tester, place);
      expect(figure().length, before + 1);
      final made = figure().objects.last as FreePoint;
      expect(identical(made.plane, circle.plane), isTrue);
      expect(made.spacePosition!.distanceTo(place), lessThan(2));

      // One undo each: the point, then the circle and its plane.
      final stack = container.read(commandStackProvider.notifier)..undo();
      await tester.pump();
      expect(figure().length, before);
      stack.undo();
      await tester.pump();
      expect(figure().objects.whereType<SphereMeetCircle>(), isEmpty);
      expect(figure().length, 4);
    });

    testWidgets('a tangent plane, the reason when there is none, and a '
        'centre ($name)', (tester) async {
      await open(tester);
      final a = point('a', 60, -450);
      final b = point('b', 140, -450);
      point('t', 100, -540);
      figure().add(DiameterSphere(id: 's', point1: a, point2: b));
      await inSpace(tester);
      await use(tester, TangentPlaneTool(newId: newObjectId));
      await tap(tester, const Vec3(100, -450, 25));
      await tap(tester, const Vec3(100, -540, 0));
      final reason = find.textContaining('on the sphere by construction');
      expect(reason, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tap(tester, const Vec3(140, -450, 0));
      expect(reason, findsNothing);
      final plane = figure().objects.whereType<SphereTangentPlane>().single;
      expect(plane.frame!.normal.x.abs(), closeTo(1, 1e-12));

      await use(tester, MidpointTool(newId: newObjectId));
      await tap(tester, const Vec3(100, -450, 25));
      expect(
        figure().objects
            .whereType<SphereCenter>()
            .single
            .spacePosition!
            .distanceTo(const Vec3(100, -450, 0)),
        lessThan(1e-9),
      );
    });
  }
}
