// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'opens_empty_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the tab started on an empty sheet, and so is owed the opening
/// view. The view is centred on the canvas, which has no size until the
/// first frame, so `restoreDocument` leaves this for the screen to take.
/// False where nothing restored anything: a container made by a test opens
/// at the bare default, one pixel per unit from the corner.
/// DECISIONS §"An empty sheet opens on the origin, in ones".

@ProviderFor(OpensEmptyNotifier)
final opensEmptyProvider = OpensEmptyNotifierProvider._();

/// Whether the tab started on an empty sheet, and so is owed the opening
/// view. The view is centred on the canvas, which has no size until the
/// first frame, so `restoreDocument` leaves this for the screen to take.
/// False where nothing restored anything: a container made by a test opens
/// at the bare default, one pixel per unit from the corner.
/// DECISIONS §"An empty sheet opens on the origin, in ones".
final class OpensEmptyNotifierProvider
    extends $NotifierProvider<OpensEmptyNotifier, bool> {
  /// Whether the tab started on an empty sheet, and so is owed the opening
  /// view. The view is centred on the canvas, which has no size until the
  /// first frame, so `restoreDocument` leaves this for the screen to take.
  /// False where nothing restored anything: a container made by a test opens
  /// at the bare default, one pixel per unit from the corner.
  /// DECISIONS §"An empty sheet opens on the origin, in ones".
  OpensEmptyNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'opensEmptyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$opensEmptyNotifierHash();

  @$internal
  @override
  OpensEmptyNotifier create() => OpensEmptyNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$opensEmptyNotifierHash() =>
    r'f0fdc6636ab35df5852470033f3993fbe38efd1c';

/// Whether the tab started on an empty sheet, and so is owed the opening
/// view. The view is centred on the canvas, which has no size until the
/// first frame, so `restoreDocument` leaves this for the screen to take.
/// False where nothing restored anything: a container made by a test opens
/// at the bare default, one pixel per unit from the corner.
/// DECISIONS §"An empty sheet opens on the origin, in ones".

abstract class _$OpensEmptyNotifier extends $Notifier<bool> {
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
