import '../projective/kernel_origin.dart';

/// Where one construction's kernel values are measured from: the
/// [KernelOrigin] every object of its base plane is written relative to
/// (intent 025).
///
/// One frame belongs to one `Construction`, which hands it to each object
/// it takes, so an origin is carried by the objects and is nothing global:
/// two constructions side by side, a document and a probe of it, each
/// have their own. Only the construction moves it, between gestures, and
/// it recomputes everything when it does.
class KernelFrame {
  /// The origin now. Zero until the construction chooses another.
  ///
  /// Only `Construction` may set it, and it owes every object a recompute
  /// afterwards: each stored kernel value was written relative to the old
  /// one.
  KernelOrigin origin = KernelOrigin.zero;
}
