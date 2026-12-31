import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/object_ids.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cone.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/line_sphere_intersection_point.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/sphere.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/intersection_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';

import '../editor_container.dart';

/// Intent 018, outcome 4, on the canvas: the message shows in the 3D view,
/// is gone after the next tap that does something, and is not in the way
/// of that tap.
void main() {
  for (final (name, screen, kind) in const [
    ('wide', Size(1280, 800), PointerDeviceKind.mouse),
    ('phone', Size(400, 800), PointerDeviceKind.touch),
  ]) {
    testWidgets('a sphere, a cone and Intersection ($name)', (tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = await editorContainer();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EditorScreen()),
        ),
      );
      Construction figure() =>
          container.read(constructionProvider).construction;
      FreePoint point(String id, double x, double y) {
        final p = FreePoint(id: id, position: Vec2(x, y));
        figure().add(p);
        return p;
      }

      final p = point('p', 80, -450);
      final q = point('q', 300, -450);
      final base = CircleCenterPoint(
        id: 'rim',
        center: q,
        onCircle: point('s', 230, -450),
      );
      final apex = RaisedPoint(id: 'apex', foot: q, height: 140);
      figure()
        ..add(Sphere(id: 'one', centre: p, through: point('r', 120, -450)))
        ..add(base)
        ..add(apex)
        ..add(Cone(id: 'two', base: base, apex: apex))
        ..add(Segment(id: 'pq', point1: p, point2: q));
      await tester.pump();
      await tester.tap(find.text('3D'));
      await tester.pumpAndSettle();
      container
          .read(toolProvider.notifier)
          .activate(IntersectionTool(newId: newObjectId));
      await tester.pumpAndSettle();

      Future<void> tap(Vec3 place) async {
        final origin = tester.getTopLeft(find.byType(GeometryCanvas));
        final view = CanvasViewport(container.read(viewportProvider));
        await tester.tapAt(origin + view.spaceToScreen(place), kind: kind);
        await tester.pumpAndSettle();
      }

      final message = find.text('Intersection cannot combine those two');
      await tap(const Vec3(80, -450, 25));
      expect(message, findsNothing);
      // The side of the cone, clear of its rim: that is a circle, and has
      // a meet with the sphere.
      await tap(const Vec3(300, -450, 70));
      expect(message, findsOneWidget);
      expect(tester.takeException(), isNull);

      // The first sphere is still held: the segment between them meets it.
      await tap(const Vec3(175, -450, 0));
      expect(message, findsNothing);
      expect(
        figure().objects.whereType<LineSphereIntersectionPoint>(),
        hasLength(1),
      );
    });
  }
}
