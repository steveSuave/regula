import 'dart:math' as math;

/// Where a point is on the side of a cone or a cylinder: the stored
/// value of a point glued to one (intent 030, DECISIONS §"A point on a
/// cone or a cylinder is glued by an angle and a share of the height").
///
/// - [angle] goes round the axis, from the first axis of the sheet the
///   base circle is drawn in towards its second, about the circle's
///   centre. It is the angle a point glued to the base circle stores, so
///   the two at one angle share a line of the side.
/// - [along] is the share of the way from the base to the far end: 0 on
///   the base rim, 1 at a cone's apex or on a cylinder's far rim.
///
/// Any finite pair is a value. An [along] outside `[0, 1]` is read as
/// the nearer end, and an [angle] as any angle is. Only a gesture writes
/// the pair in its usual form ([SideParameter.normalized]); a file's is
/// kept as written.
class SideParameter {
  /// Throws [ArgumentError] unless both numbers are finite.
  SideParameter(this.angle, this.along) {
    if (!angle.isFinite) {
      throw ArgumentError.value(angle, 'angle', 'must be finite');
    }
    if (!along.isFinite) {
      throw ArgumentError.value(along, 'along', 'must be finite');
    }
  }

  /// The pair in the form a gesture writes: [angle] in `(−π, π]` and
  /// [along] in `[0, 1]`.
  factory SideParameter.normalized(double angle, double along) {
    // An angle already within the turn is kept to the bit, so that a
    // drag that comes back to where it began is no drag.
    var turned = angle;
    if (!(angle > -math.pi && angle <= math.pi)) {
      turned = math.atan2(math.sin(angle), math.cos(angle));
      if (turned == -math.pi) {
        turned = math.pi;
      }
    }
    return SideParameter(turned, along.clamp(0.0, 1.0).toDouble());
  }

  final double angle;
  final double along;

  /// Bit for bit: what undo is held to.
  @override
  bool operator ==(Object other) =>
      other is SideParameter &&
      _sameBits(other.angle, angle) &&
      _sameBits(other.along, along);

  static bool _sameBits(double a, double b) =>
      a == b && a.isNegative == b.isNegative;

  @override
  int get hashCode => Object.hash(angle, along);

  @override
  String toString() => 'SideParameter(angle $angle, along $along)';
}
