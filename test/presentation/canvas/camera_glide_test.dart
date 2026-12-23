import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/geometry_painter.dart';
import 'package:regula/presentation/canvas/space_view.dart';

import '../../editor_container.dart';

/// Intent 009: the change of view is shown as a movement, and only shown.
void main() {
  late ProviderContainer container;

  Future<void> pumpEditor(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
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
    final stack = container.read(commandStackProvider.notifier);
    for (final (id, position) in const [
      ('a', Vec2(200, -200)),
      ('b', Vec2(500, -200)),
      ('c', Vec2(500, -450)),
    ]) {
      stack.execute(AddObjectCommand(FreePoint(id: id, position: position)));
    }
    await tester.pump();
  }

  ViewportState camera() => container.read(viewportProvider);
  ViewportState drawn(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<GeometryPainter>()
      .single
      .viewport
      .state;

  /// Presses [label] and lets [elapsed] of the glide go by.
  Future<void> press(
    WidgetTester tester,
    String label, {
    Duration elapsed = const Duration(milliseconds: 100),
  }) async {
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump(elapsed);
  }

  testWidgets('the camera is at its destination from the first frame, and '
      'the picture gets there in 250 ms', (tester) async {
    await pumpEditor(tester);
    await tester.tap(find.text('3D'));
    await tester.pump();
    final to = camera();
    expect(to.tilt, obliqueTilt);
    expect(drawn(tester).tilt, 0);

    var tilt = 0.0;
    for (var ms = 50; ms < 250; ms += 50) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(camera(), to);
      expect(drawn(tester).tilt, greaterThan(tilt));
      tilt = drawn(tester).tilt;
      expect(tilt, lessThan(obliqueTilt));
    }
    await tester.pump(const Duration(milliseconds: 60));
    expect(drawn(tester), to);
    // Times out if the clock were still running.
    await tester.pumpAndSettle();
    expect(drawn(tester), to);
  });

  testWidgets('pressed again in mid-glide, it goes on from the picture; '
      'back in 2D the camera is level', (tester) async {
    await pumpEditor(tester);
    final planar = camera();
    await press(tester, '3D');
    final midway = drawn(tester).tilt;
    await tester.tap(find.text('2D'));
    await tester.pump();
    expect(drawn(tester).tilt, closeTo(midway, 1e-9));
    expect(container.read(spaceViewProvider), isFalse);
    expect(camera().tilt, 0);
    await tester.pumpAndSettle();
    expect(drawn(tester), camera());
    expect(camera().pan.x, closeTo(planar.pan.x, 1e-9));
    expect(camera().pan.y, closeTo(planar.pan.y, 1e-9));
  });

  testWidgets('a press on the canvas ends it at the destination, and an '
      'orbit starts from there', (tester) async {
    await pumpEditor(tester);
    await press(tester, '3D');
    final to = camera();
    final gesture = await tester.startGesture(
      const Offset(300, 700),
      kind: PointerDeviceKind.touch,
    );
    await tester.pump();
    expect(drawn(tester), to);
    // One step past the slop, so that the turn is the whole travel.
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(camera().tilt, closeTo(to.tilt, 1e-9));
    expect(
      camera().rotation - to.rotation,
      closeTo(40 * GeometryCanvas.orbitRadiansPerPixel, 1e-9),
    );
    expect(drawn(tester), camera());
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a scroll, Fit and a new camera each leave what they would '
      'have left with no glide', (tester) async {
    Future<ViewportState> after(
      Future<void> Function() act, {
      required bool midGlide,
    }) async {
      await pumpEditor(tester);
      await press(
        tester,
        '3D',
        elapsed: Duration(milliseconds: midGlide ? 100 : 400),
      );
      await act();
      await tester.pump();
      expect(drawn(tester), camera(), reason: 'nothing is left gliding');
      await tester.pumpAndSettle();
      return camera();
    }

    for (final act in [
      () async {
        final mouse = TestPointer(1, PointerDeviceKind.mouse)
          ..hover(const Offset(400, 500));
        await tester.sendEventToBinding(mouse.scroll(const Offset(0, 50)));
      },
      () => tester.tap(find.byIcon(Icons.fit_screen)),
    ]) {
      expect(
        await after(act, midGlide: true),
        await after(act, midGlide: false),
      );
    }

    await pumpEditor(tester);
    await press(tester, '3D');
    container.read(spaceViewProvider.notifier).set(false);
    container.read(viewportProvider.notifier).set(const ViewportState());
    await tester.pump();
    expect(drawn(tester), const ViewportState());
  });

  testWidgets('undo in mid-glide undoes the last command and the camera '
      'still arrives', (tester) async {
    await pumpEditor(tester);
    await press(tester, '3D');
    final to = camera();
    container.read(commandStackProvider.notifier).undo();
    await tester.pumpAndSettle();
    expect(container.read(constructionProvider).construction.byId('c'), isNull);
    expect(camera(), to, reason: 'a change of view is not a command');
    expect(drawn(tester), to);
  });

  for (final (name, features) in const [
    ('animations off', FakeAccessibilityFeatures(disableAnimations: true)),
    ('reduced motion', FakeAccessibilityFeatures(reduceMotion: true)),
  ]) {
    testWidgets('with $name it is there at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpEditor(tester);
      await tester.tap(find.text('3D'));
      await tester.pump();
      expect(drawn(tester).tilt, obliqueTilt);
      expect(drawn(tester), camera());
    });
  }
}
