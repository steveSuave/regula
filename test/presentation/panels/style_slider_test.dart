import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/attribute_session_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/polygon.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/three_point_plane.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/panels/attributes_inspector.dart';
import 'package:regula/presentation/panels/style_slider.dart';

import '../../editor_container.dart';
import '../../slide.dart';
import '../../wide_window.dart';

void main() {
  group('StyleRange', () {
    const plain = StyleRange(min: 0.5, max: 8, step: 0.1);
    const dash = StyleRange(min: 4, max: 64, step: 0.5, offLabel: 'Solid');

    test('values are clean multiples of the step', () {
      expect(plain.valueAt(2.3049), 2.3);
      expect(plain.valueAt(0.5), 0.5);
      expect(plain.valueAt(8), 8);
      expect(dash.valueAt(7.8), 8);
    });

    test('off is a stretch at the far left, and only with a label', () {
      expect(dash.valueAt(dash.trackMin), isNull);
      expect(dash.valueAt(3.9), 4);
      expect(dash.positionOf(null), dash.trackMin);
      expect(plain.trackMin, plain.min);
    });

    test('steps go one at a time, through off and back', () {
      expect(dash.stepFrom(4, up: false), isNull);
      expect(dash.stepFrom(null, up: true), 4);
      expect(dash.stepFrom(null, up: false), isNull);
      expect(dash.stepFrom(8, up: true), 8.5);
      expect(plain.stepFrom(0.5, up: false), 0.5);
      expect(plain.stepFrom(8, up: true), 8);
    });

    test('numbers read without trailing zeros', () {
      expect(plain.format(2), '2 px');
      expect(plain.format(10), '10 px');
      expect(plain.format(2.5), '2.5 px');
      expect(dash.format(null), 'Solid');
    });

    test('a count stops at every whole number, off being one of them', () {
      const marks = StyleRange.count(min: 1, max: 4, offLabel: 'None');
      const digits = StyleRange.count(min: 0, max: 10);
      expect(marks.divisions, 4);
      expect(marks.trackMin, 0);
      expect(
        [for (var i = 0.0; i <= 4; i++) marks.valueAt(i)],
        [null, 1, 2, 3, 4],
      );
      expect(marks.stepFrom(1, up: false), isNull);
      expect(digits.divisions, 10);
      expect(digits.valueAt(0), 0);
      expect(digits.format(0), '0');
      expect(digits.format(10), '10');
      expect(plain.divisions, isNull);
    });
  });

  group('in the inspector', () {
    late ProviderContainer container;
    late FreePoint a;
    late FreePoint b;
    late Segment s;

    Future<void> pumpEditor(WidgetTester tester, {bool phone = false}) async {
      if (phone) {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      } else {
        useWideTestWindow(tester);
      }
      container = await editorContainer();
      a = FreePoint(id: 'a', position: Vec2.zero);
      b = FreePoint(id: 'b', position: const Vec2(4, 0));
      s = Segment(id: 's', point1: a, point2: b);
      container.read(constructionProvider).construction
        ..add(a)
        ..add(b)
        ..add(s);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EditorScreen()),
        ),
      );
    }

    Future<void> openPanel(WidgetTester tester) async {
      final button = find.byTooltip('Style & properties');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    Finder numberIn(Finder row, String text) =>
        find.descendant(of: row, matching: find.text(text));

    testWidgets('the figure follows the slide, and it is one undo step', (
      tester,
    ) async {
      await pumpEditor(tester);
      container.read(selectionProvider.notifier).select('s');
      await openPanel(tester);
      final row = await styleRow(tester, 'stroke-width');
      expect(numberIn(row, '2 px'), findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(
          find.descendant(of: row, matching: find.byType(Slider)),
        ),
      );
      final seen = <double>{};
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(6, 0));
        await tester.pump();
        seen.add(s.attributes.strokeWidth);
        expect(container.read(commandStackProvider).canUndo, isFalse);
      }
      expect(seen.length, greaterThan(5), reason: 'continuous, not presets');
      await gesture.up();
      await tester.pump();
      expect(s.attributes.strokeWidth, greaterThan(3));

      container.read(commandStackProvider.notifier).undo();
      await tester.pump();
      expect(s.attributes.strokeWidth, 2);
      expect(container.read(commandStackProvider).canUndo, isFalse);
    });

    testWidgets('mixed values say so, a tap leaves them, a slide sets all', (
      tester,
    ) async {
      await pumpEditor(tester);
      final construction = container.read(constructionProvider).construction
        ..setAttributes('b', const ObjectAttributes(pointSize: 7));
      container.read(selectionProvider.notifier).selectMany(['a', 'b']);
      await openPanel(tester);
      final row = await styleRow(tester, 'point-size');
      expect(numberIn(row, 'Mixed'), findsOneWidget);

      await tester.tap(find.descendant(of: row, matching: find.byType(Slider)));
      await tester.pump(const Duration(seconds: 1));
      expect(construction.byId('b')!.attributes.pointSize, 7);
      expect(container.read(commandStackProvider).canUndo, isFalse);

      await slideStyle(tester, 'point-size', toTheEnd);
      expect(a.attributes.pointSize, 16);
      expect(b.attributes.pointSize, 16);
      expect(numberIn(row, '16 px'), findsOneWidget);
    });

    testWidgets('a stored value off the range is shown and not rewritten', (
      tester,
    ) async {
      await pumpEditor(tester);
      container
          .read(constructionProvider)
          .construction
          .setAttributes('s', const ObjectAttributes(strokeWidth: 33.25));
      container.read(selectionProvider.notifier).select('s');
      await openPanel(tester);
      final row = await styleRow(tester, 'stroke-width');
      expect(numberIn(row, '33.25 px'), findsOneWidget);
      await tester.tap(find.descendant(of: row, matching: find.byType(Slider)));
      await tester.pump(const Duration(seconds: 1));
      expect(s.attributes.strokeWidth, 33.25);
    });

    testWidgets('far left is Solid, and the way back starts at the finest '
        'dash', (tester) async {
      await pumpEditor(tester);
      container
          .read(constructionProvider)
          .construction
          .setAttributes('s', const ObjectAttributes(dashPeriod: 10));
      container.read(selectionProvider.notifier).select('s');
      await openPanel(tester);
      await slideStyle(tester, 'dash-style', -toTheEnd);
      expect(s.attributes.dashPeriod, 0);
      expect(
        numberIn(find.byKey(const ValueKey('dash-style')), 'Solid'),
        findsOneWidget,
      );
      await slideStyle(tester, 'dash-style', toTheEnd);
      expect(s.attributes.dashPeriod, 64);
    });

    testWidgets('a plane shows its own tint, and None is stored as 0; a '
        'polygon\'s 35 % survives a slide undone', (tester) async {
      await pumpEditor(tester);
      final c = FreePoint(id: 'c', position: const Vec2(1, 3));
      final plane = ThreePointPlane(id: 'e', point1: a, point2: b, point3: c);
      final polygon = Polygon(
        id: 'p',
        vertices: [a, b, c],
        attributes: const ObjectAttributes(fillAlpha: 0.35),
      );
      container.read(constructionProvider).construction
        ..add(c)
        ..add(plane)
        ..add(polygon);
      container.read(selectionProvider.notifier).select('e');
      await openPanel(tester);
      expect(numberIn(await styleRow(tester, 'fill'), '12 %'), findsOneWidget);
      await slideStyle(tester, 'fill', -toTheEnd);
      expect(plane.attributes.fillAlpha, 0);

      container.read(selectionProvider.notifier).select('p');
      await tester.pump();
      expect(numberIn(await styleRow(tester, 'fill'), '35 %'), findsOneWidget);
      await slideStyle(tester, 'fill', -toTheEnd);
      expect(polygon.attributes.fillAlpha, isNull);
      container.read(commandStackProvider.notifier).undo();
      expect(polygon.attributes.fillAlpha, 0.35);
    });

    testWidgets('equal marks go through every count and back to None', (
      tester,
    ) async {
      await pumpEditor(tester);
      container.read(selectionProvider.notifier).select('s');
      await openPanel(tester);
      final row = await styleRow(tester, 'tick-marks');
      expect(numberIn(row, 'None'), findsOneWidget);
      final slider = find.descendant(of: row, matching: find.byType(Slider));
      final gesture = await tester.startGesture(tester.getCenter(slider));
      final seen = <int>{};
      for (var i = 0; i < 60; i++) {
        await gesture.moveBy(const Offset(6, 0));
        await tester.pump();
        seen.add(s.attributes.tickMarks);
      }
      await gesture.up();
      await tester.pump();
      expect(seen, {0, 1, 2, 3, 4});
      expect(numberIn(row, '4'), findsOneWidget);
      await slideStyle(tester, 'tick-marks', -toTheEnd);
      expect(s.attributes.tickMarks, 0);
      container.read(commandStackProvider.notifier).undo();
      expect(s.attributes.tickMarks, 4);
    });

    testWidgets('decimals start at the kind\'s own count, and a text follows '
        'the slide', (tester) async {
      await pumpEditor(tester);
      final text = ExpressionText(
        id: 't',
        content: '{1/3}',
        anchor: Vec2.zero,
        references: const [],
      );
      container.read(constructionProvider).construction.add(text);
      container.read(selectionProvider.notifier).selectMany(['s', 't']);
      await openPanel(tester);
      final row = await styleRow(tester, 'value-decimals');
      expect(numberIn(row, '2'), findsOneWidget);
      expect(text.renderedText, '0.33');

      await slideStyle(tester, 'value-decimals', toTheEnd);
      expect(s.attributes.valueDecimals, 10);
      expect(text.renderedText, '0.3333333333');
      await slideStyle(tester, 'value-decimals', -toTheEnd);
      expect(s.attributes.valueDecimals, 0);
      expect(text.renderedText, '0');

      container.read(commandStackProvider.notifier)
        ..undo()
        ..undo();
      expect(s.attributes.valueDecimals, isNull);
      expect(text.renderedText, '0.33');
    });

    testWidgets('an arrow key is one step and one command', (tester) async {
      await pumpEditor(tester);
      container.read(selectionProvider.notifier).select('s');
      await openPanel(tester);
      final row = await styleRow(tester, 'stroke-width');
      Focus.of(
        tester.element(
          find
              .descendant(
                of: find.descendant(of: row, matching: find.byType(Slider)),
                matching: find.byType(CompositedTransformTarget),
              )
              .first,
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(s.attributes.strokeWidth, 2.1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(s.attributes.strokeWidth, 1.9);
      container.read(commandStackProvider.notifier).undo();
      expect(s.attributes.strokeWidth, 2);
    });

    testWidgets('deselecting under the finger takes the preview off', (
      tester,
    ) async {
      await pumpEditor(tester);
      container.read(selectionProvider.notifier).select('s');
      await openPanel(tester);
      final row = await styleRow(tester, 'stroke-width');
      final gesture = await tester.startGesture(
        tester.getCenter(
          find.descendant(of: row, matching: find.byType(Slider)),
        ),
      );
      await gesture.moveBy(const Offset(40, 0));
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(s.attributes.strokeWidth, isNot(2));
      container.read(selectionProvider.notifier).clear();
      await tester.pump();
      await tester.pump();
      expect(s.attributes.strokeWidth, 2);
      await gesture.up();
      await tester.pump();
      expect(container.read(commandStackProvider).canUndo, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('closing the panel under the finger takes the preview off', (
      tester,
    ) async {
      await pumpEditor(tester);
      container.read(selectionProvider.notifier).select('s');
      await openPanel(tester);
      final row = await styleRow(tester, 'stroke-width');
      final gesture = await tester.startGesture(
        tester.getCenter(
          find.descendant(of: row, matching: find.byType(Slider)),
        ),
      );
      await gesture.moveBy(const Offset(40, 0));
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(s.attributes.strokeWidth, isNot(2));
      await tester.tap(find.byTooltip('Hide style & properties'), pointer: 9);
      await tester.pump();
      await tester.pump();
      expect(find.byType(AttributesInspector), findsNothing);
      expect(s.attributes.strokeWidth, 2);
      expect(container.read(attributeSessionProvider), isNull);
      await gesture.up();
      expect(container.read(commandStackProvider).canUndo, isFalse);
      expect(tester.takeException(), isNull);
    });

    group('on a phone', () {
      testWidgets('a scroll that starts on a slider scrolls and changes '
          'nothing', (tester) async {
        await pumpEditor(tester, phone: true);
        tester.view.physicalSize = const Size(390, 420);
        container.read(selectionProvider.notifier).select('s');
        await tester.pump();
        await openPanel(tester);
        final before = s.attributes;
        final slider = find.descendant(
          of: find.byKey(const ValueKey('stroke-width')),
          matching: find.byType(Slider),
        );
        await styleRow(tester, 'stroke-width');
        final top = tester.getCenter(slider).dy;
        final gesture = await tester.startGesture(tester.getCenter(slider));
        // Long enough for touch-down to be reported to the slider.
        await tester.pump(const Duration(milliseconds: 200));
        for (var i = 0; i < 8; i++) {
          await gesture.moveBy(const Offset(1, 12));
          await tester.pump();
          expect(s.attributes, before);
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.getCenter(slider).dy, greaterThan(top));
        expect(container.read(commandStackProvider).canUndo, isFalse);
      });

      testWidgets('a slide keeps the drawer open and clears it off the '
          'figure until release', (tester) async {
        await pumpEditor(tester, phone: true);
        container.read(selectionProvider.notifier).select('s');
        await tester.pump();
        await openPanel(tester);
        double opacityOf(String key) => tester
            .widget<AnimatedOpacity>(
              find
                  .ancestor(
                    of: find.byKey(ValueKey(key)),
                    matching: find.byType(AnimatedOpacity),
                  )
                  .first,
            )
            .opacity;
        Color? scrim() =>
            tester.widget<Scaffold>(find.byType(Scaffold)).drawerScrimColor;

        final slider = find.descendant(
          of: find.byKey(const ValueKey('stroke-width')),
          matching: find.byType(Slider),
        );
        final gesture = await tester.startGesture(tester.getCenter(slider));
        await tester.pump(const Duration(milliseconds: 200));
        expect(opacityOf('dash-style'), 1, reason: 'touching is not sliding');
        for (var i = 0; i < 8; i++) {
          await gesture.moveBy(const Offset(12, 0));
          await tester.pump();
        }
        expect(s.attributes.strokeWidth, greaterThan(2));
        expect(opacityOf('stroke-width'), 1);
        expect(opacityOf('dash-style'), 0);
        expect(scrim(), Colors.transparent);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(AttributesInspector), findsOneWidget);
        expect(opacityOf('dash-style'), 1);
        expect(scrim(), isNull);
        expect(container.read(commandStackProvider).canUndo, isTrue);
      });
    });
  });
}
