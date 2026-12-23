import 'dart:ui' show PointerDeviceKind, Size;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/copy_style_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/panels/attributes_inspector.dart';

import '../editor_container.dart';
import '../wide_window.dart';

void main() {
  late ProviderContainer container;
  late List<Segment> segments;

  /// Three segments one above another, the first in a style of its own;
  /// [height] lifts the right-hand ends off the base plane.
  Future<void> pumpEditor(
    WidgetTester tester, {
    bool phone = false,
    double height = 0,
  }) async {
    if (phone) {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    } else {
      useWideTestWindow(tester);
    }
    container = await editorContainer();
    final construction = container.read(constructionProvider).construction;
    segments = [];
    for (var i = 0; i < 3; i++) {
      final p = FreePoint(id: 'p$i', position: Vec2(60, -150.0 - 120 * i));
      final q = FreePoint(
        id: 'q$i',
        position: Vec2(320, -150.0 - 120 * i),
        height: height,
      );
      final segment = Segment(id: 's$i', point1: p, point2: q);
      construction
        ..add(p)
        ..add(q)
        ..add(segment);
      segments.add(segment);
    }
    segments[0].attributes = const ObjectAttributes(
      colorArgb: 0xFFE53935,
      strokeWidth: 6.5,
      tickMarks: 2,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
    container.read(selectionProvider.notifier).select('s0');
    await tester.pump();
    final button = find.byTooltip('Style & properties');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> tapSegment(WidgetTester tester, int i) async {
    final camera = CanvasViewport(container.read(viewportProvider));
    final s = segments[i];
    final middle =
        (camera.spaceToScreen(s.point1.spacePosition!) +
            camera.spaceToScreen(s.point2.spacePosition!)) /
        2;
    final tap = await tester.startGesture(
      tester.getTopLeft(find.byType(GeometryCanvas)) + middle,
      kind: PointerDeviceKind.touch,
    );
    await tap.up();
    await tester.pump(const Duration(milliseconds: 400));
  }

  void expectStyled(int i, {required bool yes}) {
    final attributes = segments[i].attributes;
    expect(attributes.colorArgb, yes ? 0xFFE53935 : null);
    expect(attributes.strokeWidth, yes ? 6.5 : 2);
    expect(attributes.tickMarks, 0);
  }

  testWidgets('on a phone: copy, the drawer gets out of the way, two taps '
      'are two undo steps, Done ends it', (tester) async {
    await pumpEditor(tester, phone: true);
    await tester.tap(find.text('Copy style'));
    await tester.pumpAndSettle();
    expect(find.byType(AttributesInspector), findsNothing);
    expect(find.text('Tap objects to style them'), findsOneWidget);

    await tapSegment(tester, 1);
    await tapSegment(tester, 2);
    expectStyled(1, yes: true);
    expectStyled(2, yes: true);
    expect(container.read(selectionProvider), {'s0'});

    container.read(commandStackProvider.notifier).undo();
    expectStyled(1, yes: true);
    expectStyled(2, yes: false);
    container.read(commandStackProvider.notifier).undo();
    expectStyled(1, yes: false);
    expect(container.read(commandStackProvider).canUndo, isFalse);
    expect(container.read(toolProvider).tool, isA<CopyStyleTool>());

    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(container.read(toolProvider).tool, isNull);
    expect(find.text('Tap objects to style them'), findsNothing);
    await tapSegment(tester, 1);
    expectStyled(1, yes: false);
  });

  testWidgets('docked: the panel stays, and Esc ends it', (tester) async {
    await pumpEditor(tester);
    await tester.tap(find.text('Copy style'));
    await tester.pumpAndSettle();
    expect(find.byType(AttributesInspector), findsOneWidget);
    await tapSegment(tester, 1);
    expectStyled(1, yes: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(container.read(toolProvider).tool, isNull);
  });

  testWidgets('it reaches an edge that is off the base plane', (tester) async {
    await pumpEditor(tester, height: 60);
    container.read(spaceViewProvider.notifier).set(true);
    container
        .read(viewportProvider.notifier)
        .set(const ViewportState(tilt: 0.8, pan: Vec2(0, 100)));
    await tester.pump();
    await tester.tap(find.text('Copy style'));
    await tester.pumpAndSettle();
    await tapSegment(tester, 1);
    expectStyled(1, yes: true);
  });

  testWidgets('the button is for a single object', (tester) async {
    await pumpEditor(tester);
    container.read(selectionProvider.notifier).selectMany(['s0', 's1']);
    await tester.pumpAndSettle();
    expect(find.text('Copy style'), findsNothing);
  });
}
