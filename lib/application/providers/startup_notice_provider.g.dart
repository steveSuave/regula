// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'startup_notice_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What restoring the tab's document has to tell the user, waiting for a
/// screen to say it on: a copy that could not be read, or one whose
/// intersections had to be repaired. Null when there is nothing to say,
/// which is nearly always.

@ProviderFor(StartupNoticeNotifier)
final startupNoticeProvider = StartupNoticeNotifierProvider._();

/// What restoring the tab's document has to tell the user, waiting for a
/// screen to say it on: a copy that could not be read, or one whose
/// intersections had to be repaired. Null when there is nothing to say,
/// which is nearly always.
final class StartupNoticeNotifierProvider
    extends $NotifierProvider<StartupNoticeNotifier, StoredDocumentRead?> {
  /// What restoring the tab's document has to tell the user, waiting for a
  /// screen to say it on: a copy that could not be read, or one whose
  /// intersections had to be repaired. Null when there is nothing to say,
  /// which is nearly always.
  StartupNoticeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'startupNoticeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startupNoticeNotifierHash();

  @$internal
  @override
  StartupNoticeNotifier create() => StartupNoticeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoredDocumentRead? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoredDocumentRead?>(value),
    );
  }
}

String _$startupNoticeNotifierHash() =>
    r'723d5813ad951ce6c21349e2f70a9edc52af59bf';

/// What restoring the tab's document has to tell the user, waiting for a
/// screen to say it on: a copy that could not be read, or one whose
/// intersections had to be repaired. Null when there is nothing to say,
/// which is nearly always.

abstract class _$StartupNoticeNotifier extends $Notifier<StoredDocumentRead?> {
  StoredDocumentRead? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<StoredDocumentRead?, StoredDocumentRead?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StoredDocumentRead?, StoredDocumentRead?>,
              StoredDocumentRead?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
