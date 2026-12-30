import '../math/circle_eq.dart';
import '../math/line_eq.dart';
import '../math/vec2.dart';

/// The point of the world that kernel values are written relative to
/// (intent 025).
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

  @override
  bool operator ==(Object other) =>
      other is KernelOrigin && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'KernelOrigin($x, $y)';
}
