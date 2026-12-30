// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'proof_highlight_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The statement being read in the proof panel, or null (DECISIONS
/// §M-P4, and §"A statement being read is drawn on the figure").
///
/// A provider rather than widget state because it crosses two widgets
/// that share no ancestor worth threading it through: the proof panel
/// says which statement is being read, the canvas draws it. That is
/// [selectionProvider]'s shape, and for the same reason.
///
/// It carries the statement as spelled and the statements it cites, not
/// a set of ids (intent 014): "angles ABC and DEF are equal" cannot be
/// drawn from six dots, which do not say which make which angle.
///
/// **Not the selection, and deliberately separate.** The user may have a
/// selection while reading a proof, and the two mean different things —
/// one is what a command would act on, the other is what a sentence is
/// about. Folding them together would make a proof step silently
/// retarget the next tool.
///
/// View state: never persisted, never undoable, and cleared whenever the
/// reader stops looking at a statement.

@ProviderFor(ProofHighlightNotifier)
final proofHighlightProvider = ProofHighlightNotifierProvider._();

/// The statement being read in the proof panel, or null (DECISIONS
/// §M-P4, and §"A statement being read is drawn on the figure").
///
/// A provider rather than widget state because it crosses two widgets
/// that share no ancestor worth threading it through: the proof panel
/// says which statement is being read, the canvas draws it. That is
/// [selectionProvider]'s shape, and for the same reason.
///
/// It carries the statement as spelled and the statements it cites, not
/// a set of ids (intent 014): "angles ABC and DEF are equal" cannot be
/// drawn from six dots, which do not say which make which angle.
///
/// **Not the selection, and deliberately separate.** The user may have a
/// selection while reading a proof, and the two mean different things —
/// one is what a command would act on, the other is what a sentence is
/// about. Folding them together would make a proof step silently
/// retarget the next tool.
///
/// View state: never persisted, never undoable, and cleared whenever the
/// reader stops looking at a statement.
final class ProofHighlightNotifierProvider
    extends $NotifierProvider<ProofHighlightNotifier, ProofReading?> {
  /// The statement being read in the proof panel, or null (DECISIONS
  /// §M-P4, and §"A statement being read is drawn on the figure").
  ///
  /// A provider rather than widget state because it crosses two widgets
  /// that share no ancestor worth threading it through: the proof panel
  /// says which statement is being read, the canvas draws it. That is
  /// [selectionProvider]'s shape, and for the same reason.
  ///
  /// It carries the statement as spelled and the statements it cites, not
  /// a set of ids (intent 014): "angles ABC and DEF are equal" cannot be
  /// drawn from six dots, which do not say which make which angle.
  ///
  /// **Not the selection, and deliberately separate.** The user may have a
  /// selection while reading a proof, and the two mean different things —
  /// one is what a command would act on, the other is what a sentence is
  /// about. Folding them together would make a proof step silently
  /// retarget the next tool.
  ///
  /// View state: never persisted, never undoable, and cleared whenever the
  /// reader stops looking at a statement.
  ProofHighlightNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'proofHighlightProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$proofHighlightNotifierHash();

  @$internal
  @override
  ProofHighlightNotifier create() => ProofHighlightNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProofReading? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProofReading?>(value),
    );
  }
}

String _$proofHighlightNotifierHash() =>
    r'bd7c312768a31f1a485c8ad6af1296480388b023';

/// The statement being read in the proof panel, or null (DECISIONS
/// §M-P4, and §"A statement being read is drawn on the figure").
///
/// A provider rather than widget state because it crosses two widgets
/// that share no ancestor worth threading it through: the proof panel
/// says which statement is being read, the canvas draws it. That is
/// [selectionProvider]'s shape, and for the same reason.
///
/// It carries the statement as spelled and the statements it cites, not
/// a set of ids (intent 014): "angles ABC and DEF are equal" cannot be
/// drawn from six dots, which do not say which make which angle.
///
/// **Not the selection, and deliberately separate.** The user may have a
/// selection while reading a proof, and the two mean different things —
/// one is what a command would act on, the other is what a sentence is
/// about. Folding them together would make a proof step silently
/// retarget the next tool.
///
/// View state: never persisted, never undoable, and cleared whenever the
/// reader stops looking at a statement.

abstract class _$ProofHighlightNotifier extends $Notifier<ProofReading?> {
  ProofReading? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ProofReading?, ProofReading?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProofReading?, ProofReading?>,
              ProofReading?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
