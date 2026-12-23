// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'orbit_hint_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the 3D view still says how to turn the figure (intent 009):
/// true until the user has turned one by hand, once, on this device.
///
/// Nothing else ends it. Time or a press would hide it from someone who
/// has not read it, and a figure that has been turned needs no hint. A
/// device preference like the theme, with the same fire-and-forget write.

@ProviderFor(OrbitHintNotifier)
final orbitHintProvider = OrbitHintNotifierProvider._();

/// Whether the 3D view still says how to turn the figure (intent 009):
/// true until the user has turned one by hand, once, on this device.
///
/// Nothing else ends it. Time or a press would hide it from someone who
/// has not read it, and a figure that has been turned needs no hint. A
/// device preference like the theme, with the same fire-and-forget write.
final class OrbitHintNotifierProvider
    extends $NotifierProvider<OrbitHintNotifier, bool> {
  /// Whether the 3D view still says how to turn the figure (intent 009):
  /// true until the user has turned one by hand, once, on this device.
  ///
  /// Nothing else ends it. Time or a press would hide it from someone who
  /// has not read it, and a figure that has been turned needs no hint. A
  /// device preference like the theme, with the same fire-and-forget write.
  OrbitHintNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'orbitHintProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$orbitHintNotifierHash();

  @$internal
  @override
  OrbitHintNotifier create() => OrbitHintNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$orbitHintNotifierHash() => r'ee33b0d9360f13a5c32129c011d1445e6206c89d';

/// Whether the 3D view still says how to turn the figure (intent 009):
/// true until the user has turned one by hand, once, on this device.
///
/// Nothing else ends it. Time or a press would hide it from someone who
/// has not read it, and a figure that has been turned needs no hint. A
/// device preference like the theme, with the same fire-and-forget write.

abstract class _$OrbitHintNotifier extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
