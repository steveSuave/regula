// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'arriving_link_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The payload of a link that has reached the tab and is waiting for the
/// editor to open it, or null. A second link replaces a first that nobody
/// has taken yet.

@ProviderFor(ArrivingLinkNotifier)
final arrivingLinkProvider = ArrivingLinkNotifierProvider._();

/// The payload of a link that has reached the tab and is waiting for the
/// editor to open it, or null. A second link replaces a first that nobody
/// has taken yet.
final class ArrivingLinkNotifierProvider
    extends $NotifierProvider<ArrivingLinkNotifier, String?> {
  /// The payload of a link that has reached the tab and is waiting for the
  /// editor to open it, or null. A second link replaces a first that nobody
  /// has taken yet.
  ArrivingLinkNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'arrivingLinkProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$arrivingLinkNotifierHash();

  @$internal
  @override
  ArrivingLinkNotifier create() => ArrivingLinkNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$arrivingLinkNotifierHash() =>
    r'2a993f33502e0e8e098fede19f6eaa26f09a329a';

/// The payload of a link that has reached the tab and is waiting for the
/// editor to open it, or null. A second link replaces a first that nobody
/// has taken yet.

abstract class _$ArrivingLinkNotifier extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The address a link is made from. Null off the web, where there is no
/// File > Copy link.

@ProviderFor(pageAddressOf)
final pageAddressProvider = PageAddressOfProvider._();

/// The address a link is made from. Null off the web, where there is no
/// File > Copy link.

final class PageAddressOfProvider extends $FunctionalProvider<Uri?, Uri?, Uri?>
    with $Provider<Uri?> {
  /// The address a link is made from. Null off the web, where there is no
  /// File > Copy link.
  PageAddressOfProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pageAddressProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pageAddressOfHash();

  @$internal
  @override
  $ProviderElement<Uri?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Uri? create(Ref ref) {
    return pageAddressOf(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Uri? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Uri?>(value),
    );
  }
}

String _$pageAddressOfHash() => r'1126801e509768b49fe3b358b199eddb496f9579';
