import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'preferences_provider.dart';

part 'recent_colors_provider.g.dart';

/// The last few custom colours the user picked, newest first, as opaque
/// ARGB ints (intent 008). A device preference like the theme: writes are
/// fire-and-forget, and anything unreadable in the store is dropped.
@Riverpod(keepAlive: true, name: 'recentColorsProvider')
class RecentColorsNotifier extends _$RecentColorsNotifier {
  static const String _prefsKey = 'recentColors';

  /// How many are kept: one row and a bit of the panel's swatches.
  static const int limit = 8;

  @override
  List<int> build() {
    final stored = ref.watch(sharedPreferencesProvider).get(_prefsKey);
    if (stored is! List) {
      return const [];
    }
    return {
      for (final entry in stored)
        if (int.tryParse('$entry', radix: 16) case final int rgb
            when rgb >= 0 && rgb <= 0xFFFFFF)
          0xFF000000 | rgb,
    }.take(limit).toList();
  }

  /// Puts [argb] in front of [base], the list as it was when the picker
  /// was opened: one opening adds one colour, its last, however many were
  /// tried on the way.
  void record(int argb, {required List<int> base}) {
    state = [
      argb,
      for (final other in base)
        if (other != argb) other,
    ].take(limit).toList();
    unawaited(
      ref.read(sharedPreferencesProvider).setStringList(_prefsKey, [
        for (final color in state)
          (color & 0xFFFFFF).toRadixString(16).padLeft(6, '0'),
      ]),
    );
  }
}
