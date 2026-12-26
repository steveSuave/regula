// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'box_select_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the next one-pointer drag in the space view draws a selection
/// box instead of turning the figure (intent 018).
///
/// For one box: the canvas switches it off when the box is finished. A
/// lasting mode would leave the user with a figure that no longer turns.
/// It also goes off with the space view, with a tool, and with the
/// document, because in none of those does the button that shows it mean
/// anything any more.
///
/// Session state, never saved.

@ProviderFor(BoxSelectNotifier)
final boxSelectProvider = BoxSelectNotifierProvider._();

/// Whether the next one-pointer drag in the space view draws a selection
/// box instead of turning the figure (intent 018).
///
/// For one box: the canvas switches it off when the box is finished. A
/// lasting mode would leave the user with a figure that no longer turns.
/// It also goes off with the space view, with a tool, and with the
/// document, because in none of those does the button that shows it mean
/// anything any more.
///
/// Session state, never saved.
final class BoxSelectNotifierProvider
    extends $NotifierProvider<BoxSelectNotifier, bool> {
  /// Whether the next one-pointer drag in the space view draws a selection
  /// box instead of turning the figure (intent 018).
  ///
  /// For one box: the canvas switches it off when the box is finished. A
  /// lasting mode would leave the user with a figure that no longer turns.
  /// It also goes off with the space view, with a tool, and with the
  /// document, because in none of those does the button that shows it mean
  /// anything any more.
  ///
  /// Session state, never saved.
  BoxSelectNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'boxSelectProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$boxSelectNotifierHash();

  @$internal
  @override
  BoxSelectNotifier create() => BoxSelectNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$boxSelectNotifierHash() => r'a3ef1eafbbfdbd47893ef814702343a590965876';

/// Whether the next one-pointer drag in the space view draws a selection
/// box instead of turning the figure (intent 018).
///
/// For one box: the canvas switches it off when the box is finished. A
/// lasting mode would leave the user with a figure that no longer turns.
/// It also goes off with the space view, with a tool, and with the
/// document, because in none of those does the button that shows it mean
/// anything any more.
///
/// Session state, never saved.

abstract class _$BoxSelectNotifier extends $Notifier<bool> {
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
