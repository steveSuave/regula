import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';

import '../editor_container.dart';

/// Intent 018, outcomes 2 and 3, on the canvas: a box takes the objects
/// of space drawn inside it, and in the 3D view the Select button makes
/// the next drag a box. At a wide window and at a phone's.
void main() {
  late ProviderContainer container;

  Construction figure() => container.read(constructionProvider).construction;
  Set<String> selection() => container.read(selectionProvider);
  ViewportState camera() => container.read(viewportProvider);

  final corners = {
    'a': const Vec3(80, -480, 0),
    'b': const Vec3(300, -480, 0),
    'd': const Vec3(190, -400, 0),
    'o': const Vec3(190, -440, 90),
  };
  final pyramid = {...corners.keys, 'py', 'ab', 'oa'};

  Future<void> pumpEditor(
    WidgetTester tester,
    Size screen, {
    List<GeoObject> also = const [],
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
    final p = {
      for (final MapEntry(key: id, value: at) in corners.entries)
        id: FreePoint(id: id, position: Vec2(at.x, at.y), height: at.z),
    };
    for (final object in [
      ...p.values,
      Pyramid(id: 'py', base: [p['a']!, p['b']!, p['d']!], apex: p['o']!),
      Segment(id: 'ab', point1: p['a']!, point2: p['b']!),
      Segment(id: 'oa', point1: p['o']!, point2: p['a']!),
      ...also,
    ]) {
      figure().add(object);
    }
    await tester.pump();
  }

  Offset onScreen(WidgetTester tester, Vec3 place) =>
      tester.getTopLeft(find.byType(GeometryCanvas)) +
      CanvasViewport(camera()).spaceToScreen(place);

  /// The figure's box on the screen, with [margin] pixels round it.
  Rect figureBox(WidgetTester tester, [double margin = 15]) {
    final points = [for (final at in corners.values) onScreen(tester, at)];
    return Rect.fromPoints(
      points.reduce(
        (p, q) => Offset(p.dx < q.dx ? p.dx : q.dx, p.dy < q.dy ? p.dy : q.dy),
      ),
      points.reduce(
        (p, q) => Offset(p.dx > q.dx ? p.dx : q.dx, p.dy > q.dy ? p.dy : q.dy),
      ),
    ).inflate(margin);
  }

  Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
    final gesture = await tester.startGesture(from);
    await gesture.moveTo(Offset.lerp(from, to, 0.5)!);
    await tester.pump();
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  for (final (name, screen) in const [
    ('wide', Size(1280, 800)),
    ('phone', Size(400, 800)),
  ]) {
    group(name, () {
      testWidgets('with 3D off, a box round a pyramid takes all of it', (
        tester,
      ) async {
        await pumpEditor(tester, screen);
        final box = figureBox(tester);
        await drag(tester, box.topLeft, box.bottomRight);
        expect(selection(), pyramid);

        // Without the corner b: what reaches it is out, the rest is in.
        final b = onScreen(tester, corners['b']!);
        await drag(tester, box.topLeft, Offset(b.dx - 5, box.bottom));
        expect(selection(), {'a', 'd', 'o', 'oa'});
      });
    });
  }
}
