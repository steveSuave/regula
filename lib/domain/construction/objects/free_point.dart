import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../../projective/absolute.dart';
import '../../projective/kernel_origin.dart';
import '../../projective/proj_point.dart';
import '../../projective/space/plane_frame.dart';
import '../../projective/space/point3.dart';
import '../geo_object.dart';
import '../kernel_frame.dart';
import '../liftable.dart';

/// A user-placed point — the only directly mutable object in the graph.
///
/// Everything else derives from free points; dragging one and recomputing
/// its transitive dependents is the app's core interaction.
///
/// Migrated (Phase 107): stores a [ProjPoint]. Ordinary mutation stores
/// real finite lifts (`[x, y, 1]` with `w` exactly one), so
/// [chartPosition] reads the chart coordinates back exactly — total at
/// any magnitude — and a free point is always defined. The one exception
/// is a tracing pass's complex detour (Phase 115, [tracedPosition]),
/// which holds a complex position strictly *inside* one
/// `recomputeAlongPath` call: every pass ends back on a real parameter
/// (bitwise-real coordinates), so nothing outside the pass ever observes
/// a complex free point.
///
/// **A free point can be lifted off its sheet** (intent 004): it has a
/// [height] along the sheet's normal, 0 by default. While the height is
/// not exactly 0 the point has no value in its sheet — [projPoint] and
/// [position] are null, so every plane-bound construction on it is
/// undefined rather than drawn at its foot — and it has a
/// [spacePosition]. This is the fourth sanctioned exception on
/// `GeoObject`: the test is exact, so only a height of exactly 0 is in
/// the plane, and it is the lift gesture's snap that returns a point
/// there.
class FreePoint extends Liftable {
  FreePoint({
    required super.id,
    required Vec2 position,
    this.height = 0,
    this.plane,
    KernelFrame? frame,
    super.attributes,
  }) : _chart = position,
       _beside = plane == null && frame != null
           ? frame.origin
           : KernelOrigin.zero,
       _projPoint = ProjPoint.lift(
         position,
         plane == null && frame != null ? frame.origin : KernelOrigin.zero,
       ) {
    if (frame != null) super.attachTo(frame);
  }

  /// The plane the point was placed in, or null for the base plane. Its
  /// coordinates are that plane's, so it moves with the plane; it is the
  /// point's only parent, and nothing about it makes the point less
  /// free: within its plane, and above it, it goes where it is put.
  final GeoPlane? plane;

  @override
  Sheet get sheet => switch (plane) {
    null => Sheet.base,
    final plane => Sheet.of(plane),
  };

  /// The kernel value: [_chart] written relative to [kernelOrigin], derived
  /// from it and never the other way round outside a tracing pass.
  ProjPoint _projPoint;

  /// The origin [_projPoint] was last written beside. A point a tool is
  /// still holding is in no construction, so nothing tells it when the
  /// origin moves; it finds out here, the next time it is read.
  KernelOrigin _beside;

  ProjPoint get _current {
    if (!identical(_beside, kernelOrigin) && _beside != kernelOrigin) {
      reanchor();
    }
    return _projPoint;
  }

  /// The stored coordinates, in the sheet's own: the world's on the base
  /// plane. Kept beside the kernel value because subtracting an origin
  /// and adding it back is not exact, and a number that was not edited is
  /// saved as it was read (intent 025).
  Vec2 _chart;

  /// The stored coordinates in the sheet: where the point is when
  /// [height] is 0, and its foot on the sheet otherwise. What a drag
  /// sets and the save format stores.
  Vec2 get chartPosition => _chart;

  /// Mutated only by `Construction.moveFreePoint` (via commands) so every
  /// move goes through dependent recomputation.
  set chartPosition(Vec2 value) {
    _chart = value;
    reanchor();
  }

  /// Entering a construction, or its origin moving, writes the kernel
  /// value again from the stored coordinates.
  @override
  void attachTo(KernelFrame frame) {
    super.attachTo(frame);
    reanchor();
  }

  /// Writes the kernel value again relative to [kernelOrigin], which has moved.
  /// The stored coordinates do not change.
  void reanchor() {
    _beside = kernelOrigin;
    _projPoint = ProjPoint.lift(_chart, _beside);
  }

  /// The height above the sheet along its normal. Mutated only by
  /// `Construction.setFreePointHeight`.
  @override
  double height;

  /// The plane the height is measured over: the point's own sheet.
  @override
  PlaneFrame? get liftFrame => sheetFrame;

  /// Whether the point is off its sheet. Exact.
  bool get isLifted => height != 0;

  @override
  ProjPoint? get projPoint => isLifted ? null : _current;

  @override
  Vec2? get position => isLifted ? null : chartPosition;

  @override
  Point3? get spacePoint {
    if (!isLifted) {
      return super.spacePoint;
    }
    final p = spacePosition;
    return p == null ? null : Point3.lift(p);
  }

  @override
  Vec3? get spacePosition {
    // A complex detour leaves the chart; there is no real position then.
    final stored = _current;
    if (stored.x.im != 0 || stored.y.im != 0) {
      return null;
    }
    return sheetFrame?.lift(chartPosition, height);
  }

  /// The complex-detour mutation (Phase 115): stores a generally complex
  /// homogeneous position while a tracing pass walks the drag parameter
  /// off the real axis. Only `Construction.recomputeAlongPath` may call
  /// this, with `DragPath.evaluate`'s shape (`w` exactly one, so
  /// [chartPosition]'s real-part read stays chart-consistent), and it
  /// must leave the point real before the pass returns or throws.
  set tracedPosition(ProjPoint value) {
    _projPoint = value;
    _chart = kernelOrigin.toWorld(Vec2(value.x.re, value.y.re));
  }

  /// The stored homogeneous value whatever the height: what a tracing
  /// pass saves and restores.
  ProjPoint get storedPoint => _current;

  @override
  List<GeoObject> get parents => switch (plane) {
    null => const [],
    final plane => [plane],
  };

  @override
  void recompute([Absolute absolute = Absolute.euclidean]) {
    // Free points are roots: nothing to derive.
  }
}
