import 'vec3.dart';

/// What a round solid is in space (intent 004, milestone 5): a view
/// struct, as `CircleEq` is a circle's. The painter, the hit test and
/// the hidden-ink pass read it; domain code reads the kind's own value.
sealed class RoundShape {
  const RoundShape();
}

/// A sphere: a centre and a positive radius.
final class SphereShape extends RoundShape {
  const SphereShape(this.centre, this.radius);

  final Vec3 centre;
  final double radius;

  @override
  bool operator ==(Object other) =>
      other is SphereShape && other.centre == centre && other.radius == radius;

  @override
  int get hashCode => Object.hash(centre, radius);

  @override
  String toString() => 'SphereShape($centre, $radius)';
}
