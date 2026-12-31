import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/preferences_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/objects/distance_measurement.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/tool.dart';
import 'package:regula/domain/tools/transform_object_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/figure_chip.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The chip that says what a transform is about to act on (intent 027),
/// in the editor, at a desktop's width and a phone's.
void main() {
  late ProviderContainer container;

  Future<void> pumpEditor(WidgetTester tester, Size screen) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(const {});
    final preferences = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
  }

  /// A side, its ends and its length, all selected; then Reflect.
  Future<void> pickReflectWithSelection(WidgetTester tester) async {
    final stack = container.read(commandStackProvider.notifier);
    final a = FreePoint(id: 'a', position: const Vec2(0, 0));
    final b = FreePoint(id: 'b', position: const Vec2(4, 2));
    final ab = Segment(id: 'ab', point1: a, point2: b);
    final length = DistanceMeasurement(id: 'd', point1: a, point2: b);
    for (final object in [a, b, ab, length]) {
      stack.execute(AddObjectCommand(object));
    }
    container.read(selectionProvider.notifier).selectMany([
      'a',
      'b',
      'ab',
      'd',
    ]);
    var next = 0;
    container
        .read(toolProvider.notifier)
        .activate(
          TransformObjectTool.reflectAboutLine(newId: () => 'n${next++}'),
        );
    await tester.pump();
  }

  TakesSelection active() =>
      container.read(toolProvider).tool! as TakesSelection;

  for (final (name, screen, kind) in const [
    ('desktop, mouse', Size(1280, 800), PointerDeviceKind.mouse),
    ('phone, touch', Size(400, 800), PointerDeviceKind.touch),
  ]) {
    testWidgets('$name: the chip counts the figure and what is left out, '
        'and its ✕ drops both figure and selection', (tester) async {
      await pumpEditor(tester, screen);
      expect(find.byType(FigureChip), findsOneWidget);
      expect(find.textContaining('Reflecting'), findsNothing);

      await pickReflectWithSelection(tester);

      final label = find.text('Reflecting 3 objects · 1 has no image');
      expect(label, findsOneWidget);
      // Whole on the screen, and a finger's target.
      final chip = tester.getRect(
        find.ancestor(of: label, matching: find.byType(InkWell)).first,
      );
      expect(chip.left, greaterThanOrEqualTo(0));
      // Clear of the 2D/3D switch in the top right corner.
      expect(chip.right, lessThanOrEqualTo(screen.width - 120));
      expect(chip.height, greaterThanOrEqualTo(48));

      await tester.tap(label, kind: kind);
      await tester.pump();

      expect(find.textContaining('Reflecting'), findsNothing);
      expect(active().figureSize, 0);
      expect(container.read(selectionProvider), isEmpty);
      expect(container.read(toolProvider).tool, isA<TransformObjectTool>());
    });
  }

  testWidgets('Esc drops the figure first, and leaves the tool second', (
    tester,
  ) async {
    await pumpEditor(tester, const Size(1280, 800));
    await pickReflectWithSelection(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.textContaining('Reflecting'), findsNothing);
    expect(container.read(toolProvider).tool, isA<TransformObjectTool>());
    expect(container.read(selectionProvider), isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(container.read(toolProvider).tool, isNull);
  });

  testWidgets('with nothing selected there is no chip', (tester) async {
    await pumpEditor(tester, const Size(1280, 800));
    container
        .read(toolProvider.notifier)
        .activate(TransformObjectTool.reflectAboutLine(newId: () => 'n'));
    await tester.pump();

    expect(find.textContaining('Reflecting'), findsNothing);
  });

  test('the label, one object and several', () {
    final tool = TransformObjectTool.rotate(newId: () => 'n', angle: 1);
    final a = FreePoint(id: 'a', position: const Vec2(0, 0));
    final b = FreePoint(id: 'b', position: const Vec2(4, 2));
    tool.offerSelection([a]);
    expect(FigureChip.label(tool), 'Rotating 1 object');
    tool.offerSelection([a, b], elsewhere: 2);
    expect(FigureChip.label(tool), 'Rotating 2 objects · 2 have no image');
  });
}
