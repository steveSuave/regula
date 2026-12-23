import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'preferences_provider.dart';

part 'orbit_hint_provider.g.dart';

/// Whether the 3D view still says how to turn the figure (intent 009):
/// true until the user has turned one by hand, once, on this device.
///
/// Nothing else ends it. Time or a press would hide it from someone who
/// has not read it, and a figure that has been turned needs no hint. A
/// device preference like the theme, with the same fire-and-forget write.
@Riverpod(keepAlive: true, name: 'orbitHintProvider')
class OrbitHintNotifier extends _$OrbitHintNotifier {
  static const String _prefsKey = 'orbitLearned';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).get(_prefsKey) != true;

  /// The user has turned the figure.
  void learned() {
    if (!state) {
      return;
    }
    state = false;
    unawaited(ref.read(sharedPreferencesProvider).setBool(_prefsKey, true));
  }
}
