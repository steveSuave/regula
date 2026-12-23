// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recent_colors_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The last few custom colours the user picked, newest first, as opaque
/// ARGB ints (intent 008). A device preference like the theme: writes are
/// fire-and-forget, and anything unreadable in the store is dropped.

@ProviderFor(RecentColorsNotifier)
final recentColorsProvider = RecentColorsNotifierProvider._();

/// The last few custom colours the user picked, newest first, as opaque
/// ARGB ints (intent 008). A device preference like the theme: writes are
/// fire-and-forget, and anything unreadable in the store is dropped.
final class RecentColorsNotifierProvider
    extends $NotifierProvider<RecentColorsNotifier, List<int>> {
  /// The last few custom colours the user picked, newest first, as opaque
  /// ARGB ints (intent 008). A device preference like the theme: writes are
  /// fire-and-forget, and anything unreadable in the store is dropped.
  RecentColorsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentColorsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentColorsNotifierHash();

  @$internal
  @override
  RecentColorsNotifier create() => RecentColorsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<int>>(value),
    );
  }
}

String _$recentColorsNotifierHash() =>
    r'e0ae8a854980694ee8e49730013ce946dfb0760f';

/// The last few custom colours the user picked, newest first, as opaque
/// ARGB ints (intent 008). A device preference like the theme: writes are
/// fire-and-forget, and anything unreadable in the store is dropped.

abstract class _$RecentColorsNotifier extends $Notifier<List<int>> {
  List<int> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<int>, List<int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<int>, List<int>>,
              List<int>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
