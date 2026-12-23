// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'camera_glide_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The last glide asked for. **A glide is a picture and not a state**:
/// `viewportProvider` holds [CameraGlide.to] from the start, and the
/// canvas alone draws the cameras in between. So nothing that reads the
/// camera can catch it half way, and a return to the planar view that is
/// interrupted is still at tilt 0. DECISIONS §"The space view is a
/// camera over one document".

@ProviderFor(CameraGlideNotifier)
final cameraGlideProvider = CameraGlideNotifierProvider._();

/// The last glide asked for. **A glide is a picture and not a state**:
/// `viewportProvider` holds [CameraGlide.to] from the start, and the
/// canvas alone draws the cameras in between. So nothing that reads the
/// camera can catch it half way, and a return to the planar view that is
/// interrupted is still at tilt 0. DECISIONS §"The space view is a
/// camera over one document".
final class CameraGlideNotifierProvider
    extends $NotifierProvider<CameraGlideNotifier, CameraGlide?> {
  /// The last glide asked for. **A glide is a picture and not a state**:
  /// `viewportProvider` holds [CameraGlide.to] from the start, and the
  /// canvas alone draws the cameras in between. So nothing that reads the
  /// camera can catch it half way, and a return to the planar view that is
  /// interrupted is still at tilt 0. DECISIONS §"The space view is a
  /// camera over one document".
  CameraGlideNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cameraGlideProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cameraGlideNotifierHash();

  @$internal
  @override
  CameraGlideNotifier create() => CameraGlideNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CameraGlide? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CameraGlide?>(value),
    );
  }
}

String _$cameraGlideNotifierHash() =>
    r'95983b7c7940a6898fddec78ea2e703f3acfc025';

/// The last glide asked for. **A glide is a picture and not a state**:
/// `viewportProvider` holds [CameraGlide.to] from the start, and the
/// canvas alone draws the cameras in between. So nothing that reads the
/// camera can catch it half way, and a return to the planar view that is
/// interrupted is still at tilt 0. DECISIONS §"The space view is a
/// camera over one document".

abstract class _$CameraGlideNotifier extends $Notifier<CameraGlide?> {
  CameraGlide? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CameraGlide?, CameraGlide?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CameraGlide?, CameraGlide?>,
              CameraGlide?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
