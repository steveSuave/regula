import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/preferences_provider.dart';
import 'package:regula/application/providers/recent_colors_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('newest first, no repeats, eight at most, and kept', () async {
    final container = await containerWith({});
    final notifier = container.read(recentColorsProvider.notifier);
    for (var i = 1; i <= 10; i++) {
      notifier.record(
        0xFF000000 | i,
        base: container.read(recentColorsProvider),
      );
    }
    notifier.record(0xFF000005, base: container.read(recentColorsProvider));
    final colors = container.read(recentColorsProvider);
    expect(
      [for (final color in colors) color & 0xFFFFFF],
      [5, 10, 9, 8, 7, 6, 4, 3],
    );

    // A restart: a new container over the same store.
    final again = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          container.read(sharedPreferencesProvider),
        ),
      ],
    );
    addTearDown(again.dispose);
    expect(again.read(recentColorsProvider), colors);
  });

  test('over one base, only the last colour is added', () async {
    final container = await containerWith({
      'recentColors': ['0000aa'],
    });
    final notifier = container.read(recentColorsProvider.notifier);
    final base = container.read(recentColorsProvider);
    notifier
      ..record(0xFF111111, base: base)
      ..record(0xFF0000AA, base: base)
      ..record(0xFF222222, base: base);
    expect(container.read(recentColorsProvider), [0xFF222222, 0xFF0000AA]);
  });

  test('garbage in the store is dropped', () async {
    final wrongType = await containerWith({'recentColors': 'plaid'});
    expect(wrongType.read(recentColorsProvider), isEmpty);
    final wrongEntries = await containerWith({
      'recentColors': ['plaid', '1234567', '-1', '00ff00', '00ff00'],
    });
    expect(wrongEntries.read(recentColorsProvider), [0xFF00FF00]);
  });
}
