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

/// A round solid that is whole: a sphere, a cone, a cylinder. What a
/// [CutRoundShape] is a part of.
sealed class WholeRoundShape extends RoundShape {
  const WholeRoundShape();
}

/// A sphere: a centre and a positive radius.
final class SphereShape extends WholeRoundShape {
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

/// A line nearer than this to a cone's or a cylinder's surface, relative
/// to the coordinates' extent, is on it ([DiscSolidShape.meetLine]). It
/// is the size of the arithmetic's rounding and of nothing drawn.
const double lineMeetEpsilon = 1e-12;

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
sealed class DiscSolidShape extends WholeRoundShape {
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

  /// How far the far point is to the side of the base's centre, along
  /// the base plane: zero for a right solid.
  double get lean => (rise - normal * height).norm;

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

  /// Where the line `origin + s · direction` enters the solid and leaves
  /// it, as its two parameters in order, or null when it misses the
  /// solid or only touches it: the meets of a line with the solid's
  /// surface, for a point that is one of them.
  ///
  /// [span] asks the same for a view ray, where a hair's breadth of the
  /// outline does not matter. Here three lines are common in a figure
  /// and are decided on purpose, not by the last bit ([lineMeetEpsilon]
  /// of the coordinates' extent):
  ///
  /// - a line **along the side**, from a cone's apex to its rim or
  ///   parallel to a cylinder's axis on its surface, meets the solid at
  ///   the two ends of its stretch there;
  /// - a line **across an end**, in its plane, meets it at the rim;
  /// - a line **through the apex** into the cone meets it at the apex.
  ///
  /// The line is measured from the point of it nearest the cone's apex
  /// or the cylinder's middle, so a far [origin] costs no digits. For a
  /// cone that also makes the side's equation homogeneous: how near the
  /// line passes to the apex is read from a small vector, not as the
  /// difference of two large numbers.
  (double, double)? meetLine(Vec3 origin, Vec3 direction) {
    final h = height;
    final pace = direction.norm;
    if (h == 0 || !(pace > 0) || !pace.isFinite) {
      return null;
    }
    double extent(Vec3 p) =>
        math.max(p.x.abs(), math.max(p.y.abs(), p.z.abs()));
    final slack =
        lineMeetEpsilon *
        (1 +
            math.max(extent(origin), math.max(extent(centre), extent(far))) +
            radius);

    final pivot = _tapers ? far : centre + rise * 0.5;
    final pivotLevel = _tapers ? 1.0 : 0.5;
    final offset = (pivot - origin).dot(direction) / (pace * pace);
    final from = origin + direction * offset - pivot;

    // Fractions of the way up: [lift] above the pivot at the foot, and
    // [rate] more for each unit of the parameter.
    final n = normal;
    var lift = n.dot(from) / h;
    var rate = n.dot(direction) / h;
    final isLevel = (rate * h).abs() / pace * (radius + rise.norm) <= slack;
    double low;
    double high;
    if (isLevel) {
      final up = (pivotLevel + lift) * h.abs();
      if (up < -slack || up > h.abs() + slack) {
        return null;
      }
      lift = (pivotLevel + lift).clamp(0.0, 1.0) - pivotLevel;
      rate = 0;
      low = double.negativeInfinity;
      high = double.infinity;
    } else {
      final base = (-pivotLevel - lift) / rate;
      final top = (1 - pivotLevel - lift) / rate;
      low = math.min(base, top);
      high = math.max(base, top);
    }

    // The offset from the axis, in the base plane's directions, and the
    // radius of the section at the same height.
    final off = from - rise * lift;
    final step = direction - rise * rate;
    Vec3 offAt(double s) => off + step * s;
    double reachAt(double s) => _tapers ? -radius * (lift + rate * s) : radius;

    // A line that runs with the lines of the side is in the surface,
    // inside or outside for its whole length.
    if (!isLevel) {
      final base = (-pivotLevel - lift) / rate;
      if (_tapers && from.norm <= slack) {
        return offAt(base).norm <= radius + slack
            ? (offset + math.min(base, 0), offset + math.max(base, 0))
            : null;
      }
      if (!_tapers && step.norm * (high - low) <= slack) {
        return off.norm <= radius + slack
            ? (offset + low, offset + high)
            : null;
      }
    }

    // |off + s·step|² − reach², as a·s² + 2·b·s + c.
    final shrink = _tapers ? radius * rate : 0.0;
    final a = step.dot(step) - shrink * shrink;
    final b = off.dot(step) - (_tapers ? radius * lift * shrink : 0.0);
    final c = off.dot(off) - reachAt(0) * reachAt(0);
    double f(double s) => (a * s + 2 * b) * s + c;
    final crossings = <double>[];
    final discriminant = b * b - a * c;
    if (discriminant > 0) {
      final root = math.sqrt(discriminant);
      final big = b >= 0 ? -b - root : -b + root;
      // A line parallel to one of the side's has one of the two at
      // infinity, or so far out that the ends' planes drop it.
      crossings
        ..add(big / a)
        ..add(c / big)
        ..removeWhere((s) => !s.isFinite)
        ..sort();
    }

    double? start;
    double? end;
    if (isLevel) {
      if (crossings.length == 2) {
        start = crossings[0];
        end = crossings[1];
      }
    } else {
      final cuts = [
        low,
        for (final s in crossings)
          if (s > low && s < high) s,
        high,
      ];
      for (var i = 0; i + 1 < cuts.length; i++) {
        if (f((cuts[i] + cuts[i + 1]) / 2) < 0) {
          start ??= cuts[i];
          end = cuts[i + 1];
        }
      }
    }
    if (start == null || end == null) {
      return null;
    }
    // Only touching: the middle of the stretch is no deeper than
    // rounding, or the stretch itself is no longer.
    final middle = (start + end) / 2;
    if ((end - start) * pace <= slack ||
        reachAt(middle) - offAt(middle).norm <= slack) {
      return null;
    }
    return (offset + start, offset + end);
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

/// The part of a round solid on one side of a plane (intent 021): a
/// cap, a frustum, a wedge.
///
/// The plane passes through [origin] and [normal], of length one,
/// points to the side that is kept. A part of a convex solid is convex,
/// so every reader of a round shape that asks only [span] and
/// [contains] reads a part as it reads a whole.
final class CutRoundShape extends RoundShape {
  const CutRoundShape(this.whole, this.origin, this.normal);

  final WholeRoundShape whole;
  final Vec3 origin;
  final Vec3 normal;

  /// How far [point] is over the plane, on the kept side.
  double heightOf(Vec3 point) => (point - origin).dot(normal);

  /// The stretch of a turn on which `middle + a cos t + b sin t` is not
  /// negative, as where it starts and how far it runs counter-clockwise:
  /// the whole turn from 0, a stretch shorter than a turn about the
  /// angle where the sum is greatest, or null when it is never so.
  ///
  /// The height over a plane of a point going round any circle of space
  /// is such a sum, so this is the part of a rim, or of a sphere's
  /// outline, that a plane keeps. A circle that only touches the plane
  /// from under it keeps nothing.
  static ({double from, double sweep})? keptTurn(
    double middle,
    double a,
    double b,
  ) {
    final swing = math.sqrt(a * a + b * b);
    if (middle >= swing) {
      return middle > 0 || swing > 0 ? (from: 0, sweep: 2 * math.pi) : null;
    }
    if (middle <= -swing) {
      return null;
    }
    final half = math.acos((-middle / swing).clamp(-1.0, 1.0));
    return (from: math.atan2(b, a) - half, sweep: 2 * half);
  }

  /// The part of the base's rim that is kept, or with [far] of a
  /// cylinder's far rim, by the angle `DiscSolidShape.rim` takes
  /// ([keptTurn]). Null when none of it is, and for a sphere, which has
  /// no rim, and the far end of a cone, which is a point.
  ({double from, double sweep})? keptRim({bool far = false}) {
    final solid = whole;
    if (solid is! DiscSolidShape || (far && solid is ConeShape)) {
      return null;
    }
    return keptTurn(
      heightOf(far ? solid.far : solid.centre),
      normal.dot(solid.u) * solid.radius,
      normal.dot(solid.v) * solid.radius,
    );
  }

  /// Whether the plane leaves nothing of the solid on the kept side: no
  /// point of it is over the plane. A solid that is flat has no inside
  /// to keep a part of.
  bool get isEmpty {
    switch (whole) {
      case SphereShape(:final centre, :final radius):
        return heightOf(centre) <= -radius;
      case final DiscSolidShape solid:
        if (solid.height == 0) {
          return true;
        }
        if (keptRim() != null) {
          return false;
        }
        return switch (solid) {
          ConeShape() => heightOf(solid.far) <= 0,
          CylinderShape() => keptRim(far: true) == null,
        };
    }
  }

  @override
  (double, double)? span(Vec3 origin, Vec3 direction) {
    final inside = whole.span(origin, direction);
    if (inside == null) {
      return null;
    }
    var (low, high) = inside;
    final height = heightOf(origin);
    final rate = direction.dot(normal);
    if (rate == 0) {
      return height >= 0 ? inside : null;
    }
    final crossing = -height / rate;
    if (rate > 0) {
      low = math.max(low, crossing);
    } else {
      high = math.min(high, crossing);
    }
    return high > low ? (low, high) : null;
  }

  @override
  bool contains(Vec3 point) => heightOf(point) >= 0 && whole.contains(point);

  @override
  bool operator ==(Object other) =>
      other is CutRoundShape &&
      other.whole == whole &&
      other.origin == origin &&
      other.normal == normal;

  @override
  int get hashCode => Object.hash(whole, origin, normal);

  @override
  String toString() => 'CutRoundShape($whole, over $origin along $normal)';
}
