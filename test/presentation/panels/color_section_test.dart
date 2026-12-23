import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/recent_colors_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/panels/attributes_inspector.dart';
import 'package:regula/presentation/panels/color_picker.dart';
import 'package:regula/presentation/panels/color_section.dart';

import '../../editor_container.dart';
import '../../wide_window.dart';

void main() {
  test('the palette: six hues in five distinct shades, light to dark, with '
      'the six old colours unchanged', () {
    expect(palette, hasLength(30));
    expect({for (final (_, argb) in palette) argb}, hasLength(30));
    expect({for (final (name, _) in palette) name}, hasLength(30));
    expect(palette.sublist(12, 18), const [
      ('Red', 0xFFE53935),
      ('Orange', 0xFFFB8C00),
      ('Green', 0xFF43A047),
      ('Blue', 0xFF1E88E5),
      ('Purple', 0xFF8E24AA),
      ('Gray', 0xFF616161),
    ]);
    for (var hue = 0; hue < 6; hue++) {
      final lightness = [
        for (var row = 0; row < 5; row++)
          HSLColor.fromColor(Color(palette[row * 6 + hue].$2)).lightness,
      ];
      for (var row = 1; row < 5; row++) {
        expect(lightness[row], lessThan(lightness[row - 1]));
      }
    }
  });

  group('conversions', () {
    test('a colour survives the trip through the picker exactly', () {
      const start = HSVColor.fromAHSV(1, 0, 1, 1);
      for (var r = 0; r < 256; r += 15) {
        for (var g = 0; g < 256; g += 15) {
          for (var b = 0; b < 256; b += 15) {
            final argb = 0xFF000000 | r << 16 | g << 8 | b;
            expect(hsvKeeping(argb, start).toColor().toARGB32(), argb);
          }
        }
      }
    });

    test('a grey keeps the hue, black the saturation too', () {
      const before = HSVColor.fromAHSV(1, 210, 0.8, 0.5);
      final grey = hsvKeeping(0xFF808080, before);
      expect((grey.hue, grey.saturation), (210, 0));
      final black = hsvKeeping(0xFF000000, before);
      expect((black.hue, black.saturation, black.value), (210, 0.8, 0));
    });

    test('hex: six digits, with or without #, and nothing else', () {
      expect(parseHex('1e88E5'), 0xFF1E88E5);
      expect(parseHex(' #1E88E5 '), 0xFF1E88E5);
      for (final bad in ['', 'fff', '#fff', '1E88E', '1E88E5FF', 'GG0000']) {
        expect(parseHex(bad), isNull, reason: bad);
      }
      expect(hexOf(0xFF00AB0C), '00AB0C');
    });
  });

  group('in the inspector', () {
    late ProviderContainer container;
    late FreePoint a;
    late FreePoint b;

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
      container.read(constructionProvider).construction
        ..add(a)
        ..add(b);
      container.read(selectionProvider.notifier).select('a');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EditorScreen()),
        ),
      );
      final button = find.byTooltip('Style & properties');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Custom color'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('color-hex')));
      await tester.pumpAndSettle();
    }

    final square = find.byKey(const ValueKey('color-square'));
    final hue = find.byKey(const ValueKey('color-hue'));
    final hex = find.byKey(const ValueKey('color-hex'));
    bool canUndo() => container.read(commandStackProvider).canUndo;
    Future<void> undo(WidgetTester tester) async {
      container.read(commandStackProvider.notifier).undo();
      await tester.pump();
    }

    Future<void> drag(WidgetTester tester, Finder area, Offset by) async {
      final gesture = await tester.startGesture(tester.getCenter(area));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(by / 6);
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
    }

    testWidgets('a drag in the square previews and is one undo step', (
      tester,
    ) async {
      await pumpEditor(tester);
      final gesture = await tester.startGesture(tester.getCenter(square));
      final seen = <int?>{};
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(9, 5));
        await tester.pump();
        seen.add(a.attributes.colorArgb);
        expect(canUndo(), isFalse);
      }
      expect(seen, hasLength(6));
      await gesture.up();
      await tester.pump();
      expect(a.attributes.colorArgb, seen.last);
      expect(tester.widget<TextField>(hex).controller!.text, hexOf(seen.last!));
      await undo(tester);
      expect(a.attributes.colorArgb, isNull);
      expect(canUndo(), isFalse);
    });

    testWidgets('the hue survives a visit to black and to white', (
      tester,
    ) async {
      await pumpEditor(tester);
      await tester.enterText(hex, '1E88E5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      final blue = HSVColor.fromColor(Color(a.attributes.colorArgb!)).hue;
      await drag(tester, square, const Offset(0, 400));
      expect(a.attributes.colorArgb, 0xFF000000);
      await drag(tester, square, const Offset(-400, -400));
      expect(a.attributes.colorArgb, 0xFFFFFFFF);
      await drag(tester, square, const Offset(400, -400));
      expect(
        HSVColor.fromColor(Color(a.attributes.colorArgb!)).hue,
        closeTo(blue, 1),
      );
    });

    testWidgets('a good hex is one command; a bad one says so and changes '
        'nothing; leaving the field on Auto keeps Auto', (tester) async {
      await pumpEditor(tester);
      await tester.tap(hex);
      await tester.pump();
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      expect(a.attributes.colorArgb, isNull);

      await tester.enterText(hex, 'fff');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('Six hex digits, like 1E88E5'), findsOneWidget);
      expect(a.attributes.colorArgb, isNull);
      expect(canUndo(), isFalse);

      await tester.enterText(hex, '#12ab34');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('Six hex digits, like 1E88E5'), findsNothing);
      expect(a.attributes.colorArgb, 0xFF12AB34);
      await undo(tester);
      expect(a.attributes.colorArgb, isNull);
      expect(canUndo(), isFalse);
    });

    testWidgets('one opening leaves one recent colour, which the next '
        'object can be given', (tester) async {
      await pumpEditor(tester);
      await drag(tester, hue, const Offset(40, 0));
      await drag(tester, square, const Offset(20, 20));
      await drag(tester, square, const Offset(-30, 5));
      final chosen = a.attributes.colorArgb!;
      expect(container.read(recentColorsProvider), [chosen]);

      container.read(selectionProvider.notifier).select('b');
      await tester.pumpAndSettle();
      final recent = find.byTooltip('#${hexOf(chosen)}');
      await tester.ensureVisible(recent);
      await tester.tap(recent);
      await tester.pump();
      expect(b.attributes.colorArgb, chosen);

      await tester.ensureVisible(square);
      await tester.pump();
      await drag(tester, square, const Offset(10, 30));
      expect(container.read(recentColorsProvider), hasLength(2));
      expect(container.read(recentColorsProvider).last, chosen);
    });

    testWidgets('an open picker survives being scrolled out of view', (
      tester,
    ) async {
      await pumpEditor(tester);
      final list = find.descendant(
        of: find.byType(AttributesInspector),
        matching: find.byType(ListView),
      );
      // The picker keeps a drag that starts on it; the margin does not.
      final clear = tester.getTopLeft(list) + const Offset(6, 300);
      // A long selection, so the list has somewhere to scroll to.
      final construction = container.read(constructionProvider).construction;
      for (var i = 0; i < 60; i++) {
        construction.add(FreePoint(id: 'm$i', position: Vec2(i / 9, 1)));
      }
      container.read(selectionProvider.notifier).selectAll();
      await tester.pumpAndSettle();
      await tester.dragFrom(clear, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(square.hitTestable(), findsNothing);
      await tester.dragFrom(clear, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('color-square')), findsOneWidget);
    });

    testWidgets('a palette colour typed as hex is not a recent one', (
      tester,
    ) async {
      await pumpEditor(tester);
      await tester.enterText(hex, 'E53935');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(a.attributes.colorArgb, 0xFFE53935);
      expect(container.read(recentColorsProvider), isEmpty);
    });

    testWidgets('undo with a finger down leaves the figure undone', (
      tester,
    ) async {
      await pumpEditor(tester);
      await drag(tester, square, const Offset(20, 20));
      final gesture = await tester.startGesture(tester.getCenter(square));
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump();
      await undo(tester);
      expect(a.attributes.colorArgb, isNull);
      await gesture.moveBy(const Offset(-10, 0));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(a.attributes.colorArgb, isNull);
      expect(canUndo(), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a phone, dragging the square neither scrolls the panel '
        'nor closes the drawer', (tester) async {
      await pumpEditor(tester, phone: true);
      final before = tester.getTopLeft(square);
      await drag(tester, square, const Offset(60, 60));
      await tester.pumpAndSettle();
      expect(find.byType(AttributesInspector), findsOneWidget);
      expect(tester.getTopLeft(square).dx, before.dx);
      expect(tester.getTopLeft(hue).dy - tester.getTopLeft(square).dy, 148);
      expect(a.attributes.colorArgb, isNotNull);
      expect(canUndo(), isTrue);
    });
  });
}
