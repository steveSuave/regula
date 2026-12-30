import '../math/circle_eq.dart';
import '../math/line_eq.dart';
import '../math/vec2.dart';
import 'conic_matrix.dart';
import 'proj_line.dart';
import 'proj_point.dart';

/// The point of the world that kernel values are written relative to
/// (intent 025, DECISIONS §"Kernel values are relative to an origin near
/// the figure").
///
/// A homogeneous value far from where it is measured loses digits: a
/// circle keeps centre² − radius², and a line its offset. So `projPoint`,
/// `projLine` and `conic` are written relative to an origin near the
/// figure, and the origin is added back where a value leaves the kernel
/// for the world: a position, a drawn line, a saved number.
///
/// **At [zero] every conversion is the identity and returns its argument**,
/// not a sum with zero: adding 0.0 turns −0.0 into 0.0, and a figure near
/// the world origin must come out bit for bit as it did before there was
/// an origin.
class KernelOrigin {
  const KernelOrigin(this.x, this.y);

  /// The world origin: kernel values are world values.
  static const KernelOrigin zero = KernelOrigin(0, 0);

  final double x;
  final double y;

  bool get isZero => x == 0 && y == 0;

  /// The world point [world] as the kernel writes it.
  Vec2 toKernel(Vec2 world) => isZero ? world : Vec2(world.x - x, world.y - y);

  /// The kernel's point [kernel] in the world.
  Vec2 toWorld(Vec2 kernel) =>
      isZero ? kernel : Vec2(kernel.x + x, kernel.y + y);

  /// The world line [world] as the kernel writes it, its orientation kept.
  LineEq lineToKernel(LineEq world) =>
      isZero ? world : world.translated(Vec2(-x, -y));

  /// The kernel's line [kernel] in the world, its orientation kept.
  LineEq lineToWorld(LineEq kernel) =>
      isZero ? kernel : kernel.translated(Vec2(x, y));

  /// The world circle [world] as the kernel writes it.
  CircleEq circleToKernel(CircleEq world) =>
      isZero ? world : CircleEq(toKernel(world.center), world.radius);

  /// The kernel's circle [kernel] in the world.
  CircleEq circleToWorld(CircleEq kernel) =>
      isZero ? kernel : CircleEq(toWorld(kernel.center), kernel.radius);

  /// The kernel's homogeneous point [kernel] in the world's coordinates:
  /// what a plane's frame lifts into space. Total, like the value: a point
  /// at infinity is its own image.
  ProjPoint projPointToWorld(ProjPoint kernel) => isZero
      ? kernel
      : ProjPoint(
          kernel.x + kernel.w.scale(x),
          kernel.y + kernel.w.scale(y),
          kernel.w,
        );

  /// The world's homogeneous point [world] as the kernel writes it.
  ProjPoint projPointToKernel(ProjPoint world) => isZero
      ? world
      : ProjPoint(
          world.x - world.w.scale(x),
          world.y - world.w.scale(y),
          world.w,
        );

  /// The kernel's homogeneous line [kernel] in the world's coordinates.
  ProjLine projLineToWorld(ProjLine kernel) => isZero
      ? kernel
      : ProjLine(
          kernel.a,
          kernel.b,
          kernel.c - kernel.a.scale(x) - kernel.b.scale(y),
        );

  /// The world's homogeneous line [world] as the kernel writes it.
  ProjLine projLineToKernel(ProjLine world) => isZero
      ? world
      : ProjLine(
          world.a,
          world.b,
          world.c + world.a.scale(x) + world.b.scale(y),
        );

  /// The kernel's conic [kernel] in the world's coordinates: the same
  /// curve, its matrix written for points measured from the world's
  /// origin.
  ConicMatrix conicToWorld(ConicMatrix kernel) =>
      isZero ? kernel : _conicMovedBy(kernel, x, y);

  /// The world's conic [world] as the kernel writes it.
  ConicMatrix conicToKernel(ConicMatrix world) =>
      isZero ? world : _conicMovedBy(world, -x, -y);

  /// `T⁻ᵀ·A·T⁻¹` for the translation `T` by `(tx, ty)`: the quadratic
  /// part is kept and the rest takes up the move.
  static ConicMatrix _conicMovedBy(ConicMatrix a, double tx, double ty) {
    final xw = a.xw - a.xx.scale(tx) - a.xy.scale(ty);
    final yw = a.yw - a.xy.scale(tx) - a.yy.scale(ty);
    final ww =
        a.ww -
        (a.xw.scale(tx) + a.yw.scale(ty)).scale(2) +
        a.xx.scale(tx * tx) +
        a.xy.scale(2 * tx * ty) +
        a.yy.scale(ty * ty);
    return ConicMatrix(a.xx, a.xy, a.yy, xw, yw, ww);
  }

  @override
  bool operator ==(Object other) =>
      other is KernelOrigin && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'KernelOrigin($x, $y)';
}
