import 'dart:math' as math;

import '../../math/round_shape.dart';
import '../../math/vec3.dart';
import 'plane_frame.dart';
import 'round_section.dart';

/// What the part of a round solid on one side of a plane measures
/// (intent 021).
class RoundPartMeasure {
  const RoundPartMeasure({
    required this.volume,
    required this.side,
    required this.ends,
    required this.cut,
  });

  final double volume;

  /// The curved surface that is kept: a cap of a sphere, the kept part
  /// of a cone's or a cylinder's side.
  final double side;

  /// The kept parts of the solid's own flat ends.
  final double ends;

  /// The section: the face the plane made.
  final double cut;

  /// All of it.
  double get surface => side + ends + cut;
}

/// A frame of the plane of [shape], its normal towards the kept side.
/// Which way its axes run in the plane says nothing: what is read in it
/// is carried back to space.
PlaneFrame cutFrameOf(CutRoundShape shape) {
  final n = shape.normal;
  // The axis of space the normal leans on least.
  final along = n.x.abs() <= n.y.abs() && n.x.abs() <= n.z.abs()
      ? Vec3.unitX
      : n.y.abs() <= n.z.abs()
      ? Vec3.unitY
      : Vec3.unitZ;
  return PlaneFrame.withAxis(shape.origin, n, along)!;
}

/// The region in which the plane of [shape] cuts its cone or cylinder,
/// in [cutFrameOf]'s coordinates; null for a sphere, and when the plane
/// misses the solid or only touches it.
RoundCut? roundPartCut(CutRoundShape shape) => switch (shape.whole) {
  final DiscSolidShape solid => cutDiscSolid(solid, cutFrameOf(shape)),
  SphereShape() => null,
};

/// The measures of [shape], or null when the plane leaves nothing of
/// the solid (`CutRoundShape.isEmpty`).
///
/// **A sphere's cap** of height `h` holds `π h² (3r − h) ⁄ 3` under
/// `2π r h` of the sphere.
///
/// **A cone's part.** The volume is a flux from the apex: the field
/// `(x − apex) ⁄ 3` has divergence one and runs along the side, which
/// therefore carries none of it. What is left is the kept base times
/// the cone's height and the section times the apex's height over the
/// cutting plane, signed, over three. Both areas are exact (a segment
/// of a circle; `RoundCut.area`).
///
/// **A cylinder's part.** Each line of the solid along the rise is kept
/// from the plane on, a share that is linear across the base and
/// clamped to none and all. The volume is the cylinder's height times
/// that share summed over the base disc: a segment of the disc where
/// the share is all, and across the strip where it is part a smooth
/// integrand, summed by Gauss–Legendre in the angle that makes the
/// disc's width a cosine.
///
/// **The sides** are sums round the base circle of the kept part of
/// each line of the side: for a cylinder its kept length, for a cone
/// the kept share of the thin triangle from the apex. The share changes
/// its formula where the plane crosses a rim, at angles known in closed
/// form, and between them it is smooth and summed like the strip.
RoundPartMeasure? measureRoundPart(CutRoundShape shape) {
  if (shape.isEmpty) {
    return null;
  }
  switch (shape.whole) {
    case SphereShape(:final centre, :final radius):
      final over = shape.heightOf(centre);
      final cap = math.min(radius + over, 2 * radius);
      return RoundPartMeasure(
        volume: math.pi * cap * cap * (3 * radius - cap) / 3,
        side: 2 * math.pi * radius * cap,
        ends: 0,
        cut: over.abs() < radius
            ? math.pi * (radius * radius - over * over)
            : 0,
      );
    case final DiscSolidShape solid:
      return _DiscPart(shape, solid).measure();
  }
}

/// One plane's side of one cone or cylinder: the heights over the plane
/// of the base's centre and of every point of its rim, and how far a
/// line of the side climbs.
class _DiscPart {
  _DiscPart(this.shape, this.solid)
    : r = solid.radius,
      centreHeight = shape.heightOf(solid.centre),
      climb = shape.normal.dot(solid.rise) {
    final a = shape.normal.dot(solid.u) * r;
    final b = shape.normal.dot(solid.v) * r;
    swing = math.sqrt(a * a + b * b);
    crest = math.atan2(b, a);
  }

  final CutRoundShape shape;
  final DiscSolidShape solid;
  final double r;

  /// The height of the base circle's point at θ over the plane is
  /// `centreHeight + swing · cos(θ − crest)`; of the far point of the
  /// line through it, on a cylinder, [climb] more.
  final double centreHeight;
  final double climb;
  late final double swing;
  late final double crest;

  double get farHeight => centreHeight + climb;

  double _rimHeight(double angle) =>
      centreHeight + swing * math.cos(angle - crest);

  /// The area of the part of a disc of the solid's radius that is over
  /// the plane, its centre at the height [over]. An end lying in the
  /// plane itself is not kept as an end: it is the section, and is
  /// counted there.
  double _keptDisc(double over) {
    if (swing == 0) {
      return over > 0 ? math.pi * r * r : 0;
    }
    return _segment(-over * r / swing);
  }

  /// The area of the disc beyond the chord at [t] from its centre.
  double _segment(double t) {
    if (t >= r) {
      return 0;
    }
    if (t <= -r) {
      return math.pi * r * r;
    }
    // `r² (α − sin α cos α)` for the half-angle α the chord is seen
    // under from the centre. The angle is read from the chord's own
    // half-length, and a small one is summed as a series: a chord that
    // only just enters the disc cuts off the cube of how far it enters,
    // which the difference of the two terms cannot hold.
    final half = math.atan2(math.sqrt((r - t) * (r + t)), t);
    final x = 2 * half;
    if (x < 0.5) {
      final xx = x * x;
      final series =
          1 -
          xx /
              20 *
              (1 - xx / 42 * (1 - xx / 72 * (1 - xx / 110 * (1 - xx / 156))));
      return r * r * x * xx / 12 * series;
    }
    return r * r * (x - math.sin(x)) / 2;
  }

  RoundPartMeasure measure() {
    final cut = roundPartCut(shape)?.area ?? 0;
    final height = solid.height.abs();
    final base = _keptDisc(centreHeight);
    switch (solid) {
      case ConeShape():
        return RoundPartMeasure(
          volume: math.max(0, (base * height + cut * farHeight) / 3),
          side: _coneSide(),
          ends: base,
          cut: cut,
        );
      case CylinderShape():
        return RoundPartMeasure(
          volume: height * _keptShareOverBase(),
          side: _cylinderSide(),
          ends: base + _keptDisc(farHeight),
          cut: cut,
        );
    }
  }

  /// The share of a line of a cylinder that is kept, from the height
  /// over the plane of its foot on the base: none under [_shareFloor],
  /// all from [_shareCeiling] on, and in between in proportion.
  double _share(double footHeight) {
    if (climb == 0) {
      return footHeight >= 0 ? 1 : 0;
    }
    return ((footHeight - _shareFloor) / climb.abs()).clamp(0.0, 1.0);
  }

  double get _shareFloor => climb > 0 ? -climb : 0;
  double get _shareCeiling => climb < 0 ? -climb : 0;

  /// The kept share of each line, summed over the base disc.
  double _keptShareOverBase() {
    if (swing == 0) {
      return math.pi * r * r * _share(centreHeight);
    }
    // Across the disc along the direction the heights climb in, the
    // chord at `t` from the centre is at one height.
    double at(double height) => (height - centreHeight) * r / swing;
    final all = _segment(at(_shareCeiling));
    if (climb == 0) {
      return all;
    }
    final low = math.asin((at(_shareFloor) / r).clamp(-1.0, 1.0));
    final high = math.asin((at(_shareCeiling) / r).clamp(-1.0, 1.0));
    if (!(high > low)) {
      return all;
    }
    final strip = _integrate(
      (phi) {
        final cos = math.cos(phi);
        final height = centreHeight + swing * math.sin(phi);
        return _share(height) * 2 * r * r * cos * cos;
      },
      low,
      high,
      math.pi * r * r,
    );
    return all + strip;
  }

  /// The angles of the base circle at which its height over the plane
  /// is one of [levels], and the two ends of a turn about the crest, in
  /// order.
  List<double> _stops(List<double> levels) {
    final stops = [crest - math.pi, crest + math.pi];
    if (swing > 0) {
      for (final level in levels) {
        final c = (level - centreHeight) / swing;
        if (c.abs() < 1) {
          final half = math.acos(c);
          stops
            ..add(crest - half)
            ..add(crest + half);
        }
      }
    }
    return stops..sort();
  }

  double _sumRound(List<double> levels, double Function(double) f) {
    final scale = 2 * math.pi * r * (r + solid.rise.norm);
    final stops = _stops(levels);
    var sum = 0.0;
    for (var i = 0; i + 1 < stops.length; i++) {
      if (stops[i + 1] > stops[i]) {
        sum += _integrate(f, stops[i], stops[i + 1], scale);
      }
    }
    return sum;
  }

  Vec3 _rimTangent(double angle) =>
      (solid.v * math.cos(angle) - solid.u * math.sin(angle)) * r;

  double _cylinderSide() => _sumRound(
    climb == 0 ? const [0] : [_shareFloor, _shareCeiling],
    (angle) =>
        _rimTangent(angle).cross(solid.rise).norm * _share(_rimHeight(angle)),
  );

  double _coneSide() {
    final apex = farHeight;
    // Where the rim is on the other side of the plane from the apex,
    // the kept share is `1 ⁄ (1 + |rim| ⁄ |apex|)`, squared: with the
    // apex near the plane it falls from all to none within a sliver of
    // the turn next to the rim's crossing, which no fixed rule sees.
    // The turn is stopped wherever the rim's height doubles, from an
    // eighth of the apex's on, so that between two stops the share
    // changes by a bounded factor.
    final levels = [0.0];
    if (apex != 0 && swing > 0) {
      for (
        var level = -apex / 8;
        level.abs() <= swing + centreHeight.abs();
        level *= 2
      ) {
        levels.add(level);
      }
    }
    return _sumRound(levels, (angle) {
      final rim = _rimHeight(angle);
      // The thin triangle from the apex to the rim at this angle, and
      // the share of it over the plane: its area grows as the square
      // of the way from the apex.
      final double share;
      if (apex >= 0 && rim >= 0) {
        share = 1;
      } else if (apex <= 0 && rim <= 0) {
        share = 0;
      } else {
        final crossing = apex / (apex - rim);
        share = apex > 0 ? crossing * crossing : 1 - crossing * crossing;
      }
      final toApex = solid.far - solid.rim(angle);
      return _rimTangent(angle).cross(toApex).norm / 2 * share;
    });
  }
}

/// The integral of [f] from [from] to [to] by Gauss–Legendre at eight
/// points, on halves until the two halves of a stretch say what the
/// stretch said, to a part in 10¹³ of [scale]. For an integrand that is
/// smooth between its ends, which is what it is handed.
double _integrate(
  double Function(double) f,
  double from,
  double to,
  double scale,
) {
  final tolerance = 1e-13 * scale;
  double over(double a, double b) {
    final middle = (a + b) / 2;
    final half = (b - a) / 2;
    var sum = 0.0;
    for (var k = 0; k < _gaussNodes.length; k++) {
      final step = half * _gaussNodes[k];
      sum += _gaussWeights[k] * (f(middle - step) + f(middle + step));
    }
    return sum * half;
  }

  double refine(double a, double b, double whole, int depth) {
    final middle = (a + b) / 2;
    final first = over(a, middle);
    final second = over(middle, b);
    if (depth == 0 || (first + second - whole).abs() <= tolerance) {
      return first + second;
    }
    return refine(a, middle, first, depth - 1) +
        refine(middle, b, second, depth - 1);
  }

  return refine(from, to, over(from, to), 14);
}

/// The eight-point Gauss–Legendre rule on [−1, 1], its positive half.
const List<double> _gaussNodes = [
  0.1834346424956498,
  0.5255324099163290,
  0.7966664774136267,
  0.9602898564975363,
];
const List<double> _gaussWeights = [
  0.3626837833783620,
  0.3137066458778873,
  0.2223810344533745,
  0.1012285362903763,
];
