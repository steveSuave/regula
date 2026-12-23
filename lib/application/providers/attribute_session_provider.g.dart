// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attribute_session_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The one style gesture in progress (intent 008). The state is the
/// control that owns it, or null when there is none, so the phone's panel
/// can fade everything else while that control is dragged.
///
/// A live session means the figure shows attributes no command holds, so
/// anything that would build on the figure cancels it first: the command
/// stack does so before execute, undo and redo, and this notifier does
/// when the selection changes or the document is replaced.

@ProviderFor(AttributeSessionNotifier)
final attributeSessionProvider = AttributeSessionNotifierProvider._();

/// The one style gesture in progress (intent 008). The state is the
/// control that owns it, or null when there is none, so the phone's panel
/// can fade everything else while that control is dragged.
///
/// A live session means the figure shows attributes no command holds, so
/// anything that would build on the figure cancels it first: the command
/// stack does so before execute, undo and redo, and this notifier does
/// when the selection changes or the document is replaced.
final class AttributeSessionNotifierProvider
    extends $NotifierProvider<AttributeSessionNotifier, Object?> {
  /// The one style gesture in progress (intent 008). The state is the
  /// control that owns it, or null when there is none, so the phone's panel
  /// can fade everything else while that control is dragged.
  ///
  /// A live session means the figure shows attributes no command holds, so
  /// anything that would build on the figure cancels it first: the command
  /// stack does so before execute, undo and redo, and this notifier does
  /// when the selection changes or the document is replaced.
  AttributeSessionNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'attributeSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$attributeSessionNotifierHash();

  @$internal
  @override
  AttributeSessionNotifier create() => AttributeSessionNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Object? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Object?>(value),
    );
  }
}

String _$attributeSessionNotifierHash() =>
    r'ab23cfed3454043234af1fc12a316a49af0610dc';

/// The one style gesture in progress (intent 008). The state is the
/// control that owns it, or null when there is none, so the phone's panel
/// can fade everything else while that control is dragged.
///
/// A live session means the figure shows attributes no command holds, so
/// anything that would build on the figure cancels it first: the command
/// stack does so before execute, undo and redo, and this notifier does
/// when the selection changes or the document is replaced.

abstract class _$AttributeSessionNotifier extends $Notifier<Object?> {
  Object? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Object?, Object?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Object?, Object?>,
              Object?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
