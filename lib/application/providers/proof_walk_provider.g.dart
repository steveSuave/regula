// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'proof_walk_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The walk through the open proof, or null while no proof is open.
///
/// A provider and not the panel's own state because the keys `.` and
/// `,` are the editor's (`AppAction.nextProofStep`), and the editor and
/// the panel share no ancestor worth threading a callback through. It
/// is `proofHighlightProvider`'s shape for the same reason, and the
/// panel derives that one from this: the step being read is what is
/// drawn.
///
/// Null is how the keys know to do nothing: they are live only while a
/// proof is open. View state: never saved, never undoable.

@ProviderFor(ProofWalkNotifier)
final proofWalkProvider = ProofWalkNotifierProvider._();

/// The walk through the open proof, or null while no proof is open.
///
/// A provider and not the panel's own state because the keys `.` and
/// `,` are the editor's (`AppAction.nextProofStep`), and the editor and
/// the panel share no ancestor worth threading a callback through. It
/// is `proofHighlightProvider`'s shape for the same reason, and the
/// panel derives that one from this: the step being read is what is
/// drawn.
///
/// Null is how the keys know to do nothing: they are live only while a
/// proof is open. View state: never saved, never undoable.
final class ProofWalkNotifierProvider
    extends $NotifierProvider<ProofWalkNotifier, ProofWalk?> {
  /// The walk through the open proof, or null while no proof is open.
  ///
  /// A provider and not the panel's own state because the keys `.` and
  /// `,` are the editor's (`AppAction.nextProofStep`), and the editor and
  /// the panel share no ancestor worth threading a callback through. It
  /// is `proofHighlightProvider`'s shape for the same reason, and the
  /// panel derives that one from this: the step being read is what is
  /// drawn.
  ///
  /// Null is how the keys know to do nothing: they are live only while a
  /// proof is open. View state: never saved, never undoable.
  ProofWalkNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'proofWalkProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$proofWalkNotifierHash();

  @$internal
  @override
  ProofWalkNotifier create() => ProofWalkNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProofWalk? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProofWalk?>(value),
    );
  }
}

String _$proofWalkNotifierHash() => r'b533157c9f442dfddef1e4f7d85e2d93d75dbaa7';

/// The walk through the open proof, or null while no proof is open.
///
/// A provider and not the panel's own state because the keys `.` and
/// `,` are the editor's (`AppAction.nextProofStep`), and the editor and
/// the panel share no ancestor worth threading a callback through. It
/// is `proofHighlightProvider`'s shape for the same reason, and the
/// panel derives that one from this: the step being read is what is
/// drawn.
///
/// Null is how the keys know to do nothing: they are live only while a
/// proof is open. View state: never saved, never undoable.

abstract class _$ProofWalkNotifier extends $Notifier<ProofWalk?> {
  ProofWalk? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ProofWalk?, ProofWalk?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProofWalk?, ProofWalk?>,
              ProofWalk?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
