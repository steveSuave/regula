import '../../math/vec3.dart';
import '../complex.dart';

/// Where a point is on a sphere: the one stored value of a point glued to
/// one (intent 022, DECISIONS §"A point on a sphere is glued by one
/// complex number").
///
/// The sphere is the complex projective line, and a point of it a pair
/// `[z₀ : z₁]` up to a common factor. The pair is kept with its larger
/// entry equal to one: [u] is the other entry, and [pole] says which of
/// the two it is.
///
/// - [pole] 0 is `[u : 1]`: the picture of the sphere from its top, with
///   `u = 0` the bottom. Direction `(2 Re u, 2 Im u, |u|² − 1) / (|u|² + 1)`.
/// - [pole] 1 is `[1 : u]`: the picture from the bottom, with `u = 0` the
///   top. Direction `(2 Re u, −2 Im u, 1 − |u|²) / (|u|² + 1)`.
///
/// Each picture is used on the half of the sphere away from its pole,
/// where `|u| ≤ 1` and the map stretches lengths by between 1 and 2. So
/// no place on the sphere is a bad one: what two angles do at a pole
/// happens nowhere.
///
/// The axes are the world's. A sphere has none of its own.
class SphereParameter {
  /// Throws [ArgumentError] unless [u] is finite and [pole] is 0 or 1.
  SphereParameter(this.u, this.pole) {
    if (pole != 0 && pole != 1) {
      throw ArgumentError.value(pole, 'pole', 'must be 0 or 1');
    }
    if (!u.re.isFinite || !u.im.isFinite) {
      throw ArgumentError.value(u, 'u', 'must be finite');
    }
  }

  /// The parameter of the unit [direction], with `|u| ≤ 1`: the bottom
  /// half and the level circle from the top, the upper half from the
  /// bottom.
  ///
  /// Null when [direction] is zero or not finite. A direction that is
  /// not a unit is read as the unit along it.
  static SphereParameter? ofDirection(Vec3 direction) {
    final d = direction.normalizedOrNull;
    if (d == null || !d.x.isFinite || !d.y.isFinite || !d.z.isFinite) {
      return null;
    }
    return d.z <= 0
        ? SphereParameter(Complex(d.x / (1 - d.z), d.y / (1 - d.z)), 0)
        : SphereParameter(Complex(d.x / (1 + d.z), -d.y / (1 + d.z)), 1);
  }

  final Complex u;

  /// 0 when [u] is the first entry of the pair, 1 when it is the second.
  final int pole;

  /// The unit vector from the sphere's centre to the point.
  ///
  /// A [u] outside the unit disc names the point its reciprocal names
  /// from the other pole, and is read there: squaring it as it stands
  /// would overflow long before the point stopped being a point.
  Vec3 get direction {
    var re = u.re;
    var im = u.im;
    var from = pole;
    final larger = re.abs() > im.abs() ? re.abs() : im.abs();
    if (larger > 1) {
      // 1 / u, by the larger part first so that nothing overflows.
      final a = re / larger;
      final b = im / larger;
      final n = (a * a + b * b) * larger;
      re = a / n;
      im = -b / n;
      from = 1 - pole;
    }
    final n = re * re + im * im;
    return from == 0
        ? Vec3(2 * re / (n + 1), 2 * im / (n + 1), (n - 1) / (n + 1))
        : Vec3(2 * re / (n + 1), -2 * im / (n + 1), (1 - n) / (n + 1));
  }

  /// Bit for bit: what undo is held to.
  @override
  bool operator ==(Object other) =>
      other is SphereParameter &&
      other.pole == pole &&
      other.u.re == u.re &&
      other.u.im == u.im;

  @override
  int get hashCode => Object.hash(u.re, u.im, pole);

  @override
  String toString() => 'SphereParameter(${u.re} + ${u.im}i, pole $pole)';
}
