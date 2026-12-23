import 'dart:math' as math;

import 'vec3.dart';

/// What a round solid is in space (intent 004, milestone 5): a view
/// struct, as `CircleEq` is a circle's. The painter, the hit test and
/// the hidden-ink pass read it; domain code reads the kind's own value.
sealed class RoundShape {
  const RoundShape();

  /// The stretch of the line `origin + s · direction` that is inside
  /// the solid, as its two parameters in order, or null when the line
  /// misses it or only touches it. Every round solid is convex, so the
  /// stretch is one.
  ///
  /// This is what the solid is to a view: along the view ray through a
  /// point of the screen, where its surface is, near and far. The hit
  /// test and the hidden-ink pass both ask it.
  (double, double)? span(Vec3 origin, Vec3 direction);

  /// Whether [point] is in the solid, its surface included.
  bool contains(Vec3 point);
}

/// A sphere: a centre and a positive radius.
final class SphereShape extends RoundShape {
  const SphereShape(this.centre, this.radius);

  final Vec3 centre;
  final double radius;

  @override
  (double, double)? span(Vec3 origin, Vec3 direction) {
    final along = direction.dot(direction);
    if (along <= 0) {
      return null;
    }
    final from = origin - centre;
    final b = from.dot(direction);
    // The discriminant from the perpendicular part of the offset: far
    // from the parameter's origin `|f|² − b²` has lost its digits.
    final foot = from - direction * (b / along);
    final reach = radius * radius - foot.dot(foot);
    if (reach <= 0) {
      return null;
    }
    final half = math.sqrt(reach / along);
    final middle = -b / along;
    return (middle - half, middle + half);
  }

  @override
  bool contains(Vec3 point) =>
      (point - centre).dot(point - centre) <= radius * radius;

  @override
  bool operator ==(Object other) =>
      other is SphereShape && other.centre == centre && other.radius == radius;

  @override
  int get hashCode => Object.hash(centre, radius);

  @override
  String toString() => 'SphereShape($centre, $radius)';
}

/// A disc and what stands on it: the part cones and cylinders share.
///
/// The base is the disc of [radius] about [centre] in the plane spanned
/// by the orthonormal [u] and [v]; [rise] runs from the base's centre
/// to the solid's far point, the apex of a cone or the centre of a
/// cylinder's far end. It need not be square to the base: an oblique
/// solid is one whose rise leans.
///
/// At the fraction λ of the way up (measured square to the base) the
/// solid's section is a disc about `centre + λ · rise`, parallel to the
/// base: of the base's radius for a cylinder, of `(1 − λ)` times it for
/// a cone. Everything here is read off that.
sealed class DiscSolidShape extends RoundShape {
  const DiscSolidShape(this.centre, this.u, this.v, this.radius, this.rise);

  final Vec3 centre;
  final Vec3 u;
  final Vec3 v;
  final double radius;
  final Vec3 rise;

  /// Whether the sections shrink to a point at the far end.
  bool get _tapers;

  /// The base plane's unit normal, `u × v`.
  Vec3 get normal => u.cross(v);

  /// The far point: a cone's apex, the centre of a cylinder's far end.
  Vec3 get far => centre + rise;

  /// How far the far point is from the base plane, signed along
  /// [normal]. Zero for a solid that is flat.
  double get height => normal.dot(rise);

  /// The point of the base's rim at [angle], from [u] towards [v].
  Vec3 rim(double angle) =>
      centre + (u * math.cos(angle) + v * math.sin(angle)) * radius;

  @override
  (double, double)? span(Vec3 origin, Vec3 direction) {
    final h = height;
    if (h == 0) {
      // Flat: a disc has no inside.
      return null;
    }
    final n = normal;
    final rate = n.dot(direction) / h;
    final level = n.dot(origin - centre) / h;
    // The offset from the axis, in the base plane's directions: linear
    // in the parameter.
    final from = origin - centre - rise * level;
    final step = direction - rise * rate;
    final r2 = radius * radius;
    final slack = _tapers ? 1 - level : 1.0;
    final shrink = _tapers ? rate : 0.0;
    // |from + s·step|² − r²·(slack − s·shrink)², as a·s² + 2·b·s + c.
    final a = step.dot(step) - r2 * shrink * shrink;
    final b = from.dot(step) + r2 * slack * shrink;
    final c = from.dot(from) - r2 * slack * slack;
    double f(double s) => (a * s + 2 * b) * s + c;
    final roots = <double>[];
    final scale = step.dot(step) + r2 * shrink * shrink;
    if (a.abs() <= 1e-14 * scale) {
      if (b != 0) {
        roots.add(-c / (2 * b));
      }
    } else {
      final discriminant = b * b - a * c;
      if (discriminant > 0) {
        final root = math.sqrt(discriminant);
        final big = b >= 0 ? -b - root : -b + root;
        roots.add(big / a);
        if (big != 0) {
          roots.add(c / big);
        }
      }
    }
    if (rate == 0) {
      // Level with the base all the way: between the two ends or not,
      // and then inside the section's disc between its two crossings.
      if (level < 0 || level > 1 || roots.length < 2) {
        return null;
      }
      roots.sort();
      return roots[1] > roots[0] ? (roots[0], roots[1]) : null;
    }
    // Between the two ends, then inside the side: decided on each
    // stretch between two crossings at its middle.
    final e0 = -level / rate;
    final e1 = (1 - level) / rate;
    final low = math.min(e0, e1);
    final high = math.max(e0, e1);
    final cuts = [
      low,
      for (final root in roots)
        if (root > low && root < high) root,
      high,
    ]..sort();
    double? start;
    double? end;
    for (var i = 0; i + 1 < cuts.length; i++) {
      if (cuts[i + 1] <= cuts[i]) {
        continue;
      }
      if (f((cuts[i] + cuts[i + 1]) / 2) < 0) {
        start ??= cuts[i];
        end = cuts[i + 1];
      }
    }
    return start == null || end == null ? null : (start, end);
  }

  @override
  bool contains(Vec3 point) {
    final h = height;
    if (h == 0) {
      return false;
    }
    final level = normal.dot(point - centre) / h;
    if (level < 0 || level > 1) {
      return false;
    }
    final off = point - centre - rise * level;
    final reach = radius * (_tapers ? 1 - level : 1);
    return off.dot(off) <= reach * reach;
  }
}

/// A cone: a disc and an apex, anywhere.
final class ConeShape extends DiscSolidShape {
  const ConeShape(super.centre, super.u, super.v, super.radius, super.rise);

  @override
  bool get _tapers => true;

  Vec3 get apex => far;

  @override
  bool operator ==(Object other) =>
      other is ConeShape &&
      other.centre == centre &&
      other.u == u &&
      other.v == v &&
      other.radius == radius &&
      other.rise == rise;

  @override
  int get hashCode => Object.hash(centre, u, v, radius, rise);

  @override
  String toString() => 'ConeShape($centre, $radius, to $far)';
}

/// A cylinder: a disc, and its copy moved along [rise].
final class CylinderShape extends DiscSolidShape {
  const CylinderShape(super.centre, super.u, super.v, super.radius, super.rise);

  @override
  bool get _tapers => false;

  @override
  bool operator ==(Object other) =>
      other is CylinderShape &&
      other.centre == centre &&
      other.u == u &&
      other.v == v &&
      other.radius == radius &&
      other.rise == rise;

  @override
  int get hashCode => Object.hash(centre, u, v, radius, rise);

  @override
  String toString() => 'CylinderShape($centre, $radius, to $far)';
}
