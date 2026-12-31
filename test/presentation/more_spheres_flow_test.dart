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
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/circumscribed_sphere.dart';
import 'package:regula/domain/construction/objects/diameter_sphere.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/inscribed_sphere.dart';
import 'package:regula/domain/construction/objects/intersection_point.dart';
import 'package:regula/domain/construction/objects/prism.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/sphere_center.dart';
import 'package:regula/domain/construction/objects/sphere_meet_circle.dart';
import 'package:regula/domain/construction/objects/sphere_section_circle.dart';
import 'package:regula/domain/construction/objects/sphere_tangent_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/domain/tools/midpoint_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/section_tool.dart';
import 'package:regula/domain/tools/solid_sphere_tool.dart';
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

    testWidgets('a circle meets a sphere twice, the nearer first, and '
        'Section shows the cut it was found on ($name)', (tester) async {
      await open(tester);
      final o = point('o', 200, -450);
      final ring = CircleCenterPoint(
        id: 'ring',
        center: o,
        onCircle: point('a', 260, -450),
      );
      final ball = FixedRadiusSphere(
        id: 'ball',
        centre: point('m', 270, -530),
        radius: 70,
      );
      figure()
        ..add(ring)
        ..add(ball);
      await inSpace(tester);
      final cut = SphereSectionCircle(id: 'probe', sphere: ball);
      final wanted = [
        for (final i in [0, 1])
          IntersectionPoint(
            id: 'probe$i',
            curve1: ring,
            curve2: cut,
            branchIndex: i,
          ).spacePosition!,
      ];
      await use(tester, IntersectionTool(newId: newObjectId));
      // The sphere on the side of a meet, clear of the ring and of its
      // own centre.
      final across = wanted[1] - wanted[0];
      Vec3 beside(int side) =>
          ball.spaceCentre! + across * ((side == 1 ? 45 : -45) / across.norm);
      // The rim away from the sphere, then the sphere, both times on the
      // side of the second meet.
      for (var i = 0; i < 2; i++) {
        await tap(tester, const Vec3(140, -450, 0));
        await tap(tester, beside(1));
      }
      final made = figure().objects.whereType<IntersectionPoint>().toList();
      expect(made, hasLength(2));
      expect(made[0].spacePosition!.distanceTo(wanted[1]), lessThan(1e-6));
      expect(made[1].spacePosition!.distanceTo(wanted[0]), lessThan(1e-6));
      expect(made.map((p) => p.attributes.name), everyElement(isNotEmpty));
      final hidden = figure().objects.whereType<SphereSectionCircle>().single;
      expect(hidden.attributes.visible, isFalse);
      expect(hidden.attributes.name, isEmpty);

      // A third use says so.
      await tap(tester, const Vec3(140, -450, 0));
      await tap(tester, beside(0));
      expect(find.text('That is already in the figure'), findsOneWidget);

      await use(tester, SectionTool(newId: newObjectId));
      await tap(tester, beside(0));
      await tap(tester, const Vec3(330, -380, 0));
      expect(hidden.attributes.visible, isTrue);
      expect(tester.takeException(), isNull);

      final stack = container.read(commandStackProvider.notifier)..undo();
      await tester.pump();
      expect(hidden.attributes.visible, isFalse);
      stack
        ..undo()
        ..undo();
      await tester.pump();
      expect(figure().length, 5);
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

    testWidgets('both spheres of a cube, one after the other through the '
        'first, and a box that has none inside ($name)', (tester) async {
      await open(tester);
      Prism box(String id, double x, double height) {
        final base = [
          point('$id 0', x, -480),
          point('$id 1', x + 40, -480),
          point('$id 2', x + 40, -440),
          point('$id 3', x, -440),
        ];
        final top = RaisedPoint(
          id: '$id top',
          foot: base.first,
          height: height,
        );
        final solid = Prism(id: id, base: base, top: top);
        figure()
          ..add(top)
          ..add(solid);
        return solid;
      }

      final cube = box('cube', 60, 40);
      final long = box('long', 160, 60);
      await inSpace(tester);
      await use(
        tester,
        SolidSphereTool(newId: newObjectId, kind: SolidSphereKind.around),
      );
      await tap(tester, const Vec3(75, -480, 15));
      final around = figure().objects.whereType<CircumscribedSphere>().single;
      expect(identical(around.solid, cube), isTrue);
      await use(
        tester,
        SolidSphereTool(newId: newObjectId, kind: SolidSphereKind.inside),
      );
      await tap(tester, const Vec3(75, -480, 15));
      final inside = figure().objects.whereType<InscribedSphere>().single;
      expect(identical(inside.solid, cube), isTrue);
      expect(inside.sphere3!.radius, closeTo(20, 1e-9));

      final count = figure().length;
      await tap(tester, const Vec3(175, -480, 15));
      expect(long.isDefined, isTrue);
      expect(find.textContaining('No sphere touches every face'), findsOne);
      expect(figure().length, count);
      expect(tester.takeException(), isNull);

      container.read(commandStackProvider.notifier).undo();
      await tester.pumpAndSettle();
      expect(figure().objects.whereType<InscribedSphere>(), isEmpty);
      expect(figure().objects.whereType<CircumscribedSphere>(), hasLength(1));
    });
  }
}
