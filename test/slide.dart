import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/presentation/panels/attributes_inspector.dart';

/// The inspector's slider row keyed [key], scrolled into view.
Future<Finder> styleRow(WidgetTester tester, String key) async {
  final row = find.byKey(ValueKey(key));
  await tester.scrollUntilVisible(
    row,
    100,
    scrollable: find
        .descendant(
          of: find.byType(AttributesInspector),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(row);
  await tester.pump();
  return row;
}

/// Slides the inspector's row [key] by [dx] pixels with a finger, in many
/// small frames, and lets go.
Future<void> slideStyle(WidgetTester tester, String key, double dx) async {
  final slider = find.descendant(
    of: await styleRow(tester, key),
    matching: find.byType(Slider),
  );
  final gesture = await tester.startGesture(tester.getCenter(slider));
  for (var i = 0; i < 10; i++) {
    await gesture.moveBy(Offset(dx / 10, 0));
    await tester.pump();
  }
  await gesture.up();
  await tester.pump();
}

/// Far enough to reach either end of any row from anywhere on it.
const double toTheEnd = 1000;
