import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/math/vec3.dart';
import 'viewport_provider.dart';

part 'camera_glide_provider.g.dart';

/// A change of camera to be shown as one movement (intent 009): from
/// [from] to [to], both of which hold [pivot] at the same place on screen.
///
/// Compared by identity, so asking for the same glide twice is two glides.
class CameraGlide {
  const CameraGlide({
    required this.from,
    required this.to,
    required this.pivot,
  });

  final ViewportState from;
  final ViewportState to;
  final Vec3 pivot;
}

/// The last glide asked for. **A glide is a picture and not a state**:
/// `viewportProvider` holds [CameraGlide.to] from the start, and the
/// canvas alone draws the cameras in between. So nothing that reads the
/// camera can catch it half way, and a return to the planar view that is
/// interrupted is still at tilt 0. DECISIONS §"The space view is a
/// camera over one document".
@Riverpod(keepAlive: true, name: 'cameraGlideProvider')
class CameraGlideNotifier extends _$CameraGlideNotifier {
  @override
  CameraGlide? build() => null;

  /// Moves the camera to [to] now, and asks the canvas to show it moving.
  void glideTo(ViewportState to, {required Vec3 pivot}) {
    final from = ref.read(viewportProvider);
    if (to == from) {
      return;
    }
    state = CameraGlide(from: from, to: to, pivot: pivot);
    ref.read(viewportProvider.notifier).set(to);
  }
}
