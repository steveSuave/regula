import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/box_select_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/math/vec3.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/lift_handle.dart';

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
    bool withPlane = false,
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
      if (withPlane)
        ThreePointPlane(
          id: 'wall',
          point1: p['a']!,
          point2: p['b']!,
          point3: p['o']!,
        ),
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

  bool armed() => container.read(boxSelectProvider);

  final button = find.byKey(const ValueKey('box-select'));

  /// Whether the Select button shows itself as on.
  bool selected(WidgetTester tester) => tester
      .widgetList<Semantics>(
        find.descendant(of: button, matching: find.byType(Semantics)),
      )
      .any((w) => w.properties.selected ?? false);

  Future<void> pressSelect(WidgetTester tester) async {
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> enter3D(WidgetTester tester) async {
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
  }

  Future<void> drag(
    WidgetTester tester,
    Offset from,
    Offset to, {
    PointerDeviceKind kind = PointerDeviceKind.touch,
  }) async {
    final gesture = await tester.startGesture(from, kind: kind);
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

      for (final kind in const [
        PointerDeviceKind.mouse,
        PointerDeviceKind.touch,
      ]) {
        testWidgets('in 3D, Select makes one drag a box, and the next turns '
            'the figure again (${kind.name})', (tester) async {
          await pumpEditor(tester, screen);
          await enter3D(tester);
          final before = camera();
          final box = figureBox(tester);

          await pressSelect(tester);
          expect(armed(), isTrue);
          expect(selected(tester), isTrue, reason: 'the button is tinted');
          await drag(tester, box.bottomLeft, box.topRight, kind: kind);
          expect(selection(), pyramid);
          expect(camera(), before, reason: 'a box does not turn the figure');
          expect(armed(), isFalse);
          expect(selected(tester), isFalse);

          await drag(tester, box.bottomLeft, box.topRight, kind: kind);
          expect(camera(), isNot(before));
          expect(selection(), pyramid);
          expect(container.read(commandStackProvider).canUndo, isFalse);
        });
      }

      testWidgets('the box starts on a solid, a patch or a handle as well', (
        tester,
      ) async {
        await pumpEditor(tester, screen, withPlane: true);
        await enter3D(tester);
        final before = camera();
        final o = onScreen(tester, corners['o']!);
        final heights = [
          for (final id in corners.keys)
            (figure().byId(id)! as FreePoint).height,
        ];
        // From inside a face, over the patch behind it, to past the apex.
        final inside = onScreen(tester, const Vec3(190, -466, 30));
        await pressSelect(tester);
        await drag(tester, inside, o + const Offset(40, -15));
        // d is behind them, and is drawn in the box too.
        expect(selection(), {'d', 'o'});
        expect(camera(), before);

        // From the grip that the apex has once it is selected.
        container.read(selectionProvider.notifier).select('o');
        await tester.pump();
        final grip = LiftHandle.forSelection(
          figure(),
          selection(),
          CanvasViewport(camera()),
        )!.grip;
        final from = tester.getTopLeft(find.byType(GeometryCanvas)) + grip;
        await pressSelect(tester);
        await drag(tester, from, from + const Offset(30, -30));
        expect(selection(), isEmpty);
        expect([
          for (final id in corners.keys)
            (figure().byId(id)! as FreePoint).height,
        ], heights);
        expect(camera(), before);
      });

      testWidgets('each way out switches it off, and a tap leaves it on', (
        tester,
      ) async {
        await pumpEditor(tester, screen);
        await enter3D(tester);

        await pressSelect(tester);
        await pressSelect(tester);
        expect(armed(), isFalse, reason: 'pressed again');

        for (final key in [
          LogicalKeyboardKey.escape,
          LogicalKeyboardKey.keyV,
        ]) {
          await pressSelect(tester);
          await tester.sendKeyEvent(key);
          await tester.pump();
          expect(armed(), isFalse, reason: key.keyLabel);
        }

        await pressSelect(tester);
        container
            .read(toolProvider.notifier)
            .activate(PointTool(newId: () => 'new'));
        await tester.pump();
        expect(armed(), isFalse, reason: 'a tool chosen');
        await pressSelect(tester);
        expect(armed(), isTrue);
        expect(container.read(toolProvider).tool, isNull);

        await tester.tapAt(onScreen(tester, corners['a']!));
        await tester.pumpAndSettle();
        expect(selection(), {'a'});
        expect(armed(), isTrue, reason: 'a tap only selects');

        await tester.tap(find.text('2D'));
        await tester.pumpAndSettle();
        expect(armed(), isFalse, reason: '2D');
        expect(find.byKey(const ValueKey('box-select')), findsNothing);

        await enter3D(tester);
        await pressSelect(tester);
        container.read(constructionProvider.notifier).replace(Construction());
        await tester.pumpAndSettle();
        expect(armed(), isFalse, reason: 'another document');
      });

      testWidgets('two fingers move the view and leave it on, also when the '
          'second one breaks off a box', (tester) async {
        await pumpEditor(tester, screen);
        await enter3D(tester);
        await pressSelect(tester);
        final box = figureBox(tester);
        final before = camera();

        final one = await tester.startGesture(
          box.bottomLeft,
          kind: PointerDeviceKind.touch,
        );
        await one.moveTo(box.center);
        await one.moveTo(box.topRight);
        await tester.pump();
        final two = await tester.startGesture(
          box.bottomCenter,
          kind: PointerDeviceKind.touch,
          pointer: 7,
        );
        await tester.pump();
        await two.moveBy(const Offset(0, 40));
        await one.moveBy(const Offset(0, 40));
        await tester.pump();
        await two.moveBy(const Offset(0, 40));
        await one.moveBy(const Offset(0, 40));
        await tester.pump();
        await one.up();
        await two.up();
        await tester.pumpAndSettle();
        expect(selection(), isEmpty);
        expect(camera(), isNot(before));
        expect(camera().tilt, before.tilt, reason: 'moved, not turned');
        expect(armed(), isTrue);

        final now = figureBox(tester);
        await drag(tester, now.bottomLeft, now.topRight);
        expect(selection(), pyramid);
      });

      testWidgets('a finger that rests before it moves still draws the box', (
        tester,
      ) async {
        await pumpEditor(tester, screen);
        await enter3D(tester);
        await pressSelect(tester);
        // On the solid, where a long-press would select it.
        final inside = onScreen(tester, const Vec3(190, -466, 30));
        final o = onScreen(tester, corners['o']!);
        final finger = await tester.startGesture(
          inside,
          kind: PointerDeviceKind.touch,
        );
        await tester.pump(const Duration(seconds: 1));
        await finger.moveTo(o);
        await finger.moveTo(o + const Offset(40, -15));
        await tester.pump();
        await finger.up();
        await tester.pumpAndSettle();
        expect(selection(), {'d', 'o'});
      });
    });
  }
}
