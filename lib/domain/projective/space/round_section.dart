import 'dart:math' as math;

import '../../math/angle_geometry.dart';
import '../../math/round_shape.dart';
import '../../math/vec2.dart';
import '../../math/vec3.dart';
import '../complex.dart';
import '../conic_matrix.dart';
import '../curve_parameter.dart';
import '../proj_point.dart';
import 'plane_frame.dart';
import 'section.dart';

/// What the section of a cone or a cylinder is called. Only the name
/// asks: nothing in the geometry tells these apart but the two straight
/// ones, where the section has no curved edge.
enum RoundCutKind {
  circle,
  ellipse,
  parabola,
  hyperbola,
  triangle,
  parallelogram,
}

/// A piece of a conic as a rational quadratic: from [start] to [end],
/// leaving and arriving along the lines to [control], with a positive
/// [weight]. Below 1 it is a piece of an ellipse, at 1 of a parabola,
/// above 1 of a hyperbola, and no reader has to ask which.
class ConicPiece {
  const ConicPiece(this.start, this.control, this.end, this.weight)
    : assert(weight > 0, 'a control point past infinity');

  final Vec2 start;
  final Vec2 control;
  final Vec2 end;
  final double weight;

  /// The point of the piece farthest from its chord.
  Vec2 get shoulder =>
      (start + control * (2 * weight) + end) / (2 * (1 + weight));

  /// How far [shoulder] is from the middle of the chord: no point of the
  /// piece is farther than this from the chord.
  double get rise =>
      weight / (1 + weight) * control.distanceTo((start + end) / 2);

  /// The two pieces that meet at [shoulder].
  (ConicPiece, ConicPiece) split() {
    final middle = shoulder;
    final half = math.sqrt((1 + weight) / 2);
    return (
      ConicPiece(
        start,
        (start + control * weight) / (1 + weight),
        middle,
        half,
      ),
      ConicPiece(middle, (end + control * weight) / (1 + weight), end, half),
    );
  }

  /// The point at [t], from [start] at 0 to [end] at 1.
  Vec2 pointAt(double t) {
    final s = 1 - t;
    final a = s * s;
    final b = 2 * weight * s * t;
    final c = t * t;
    return (start * a + control * b + end * c) / (a + b + c);
  }

  /// The point nearest [p], by golden section over [pointAt]: for a
  /// piece near enough its chord that the distance has one minimum.
  Vec2 nearestTo(Vec2 p) {
    const golden = 0.6180339887498949;
    var low = 0.0;
    var high = 1.0;
    double off(double t) => pointAt(t).squaredDistanceTo(p);
    var a = high - golden * (high - low);
    var b = low + golden * (high - low);
    var atA = off(a);
    var atB = off(b);
    for (var i = 0; i < 48; i++) {
      if (atA < atB) {
        high = b;
        b = a;
        atB = atA;
        a = high - golden * (high - low);
        atA = off(a);
      } else {
        low = a;
        a = b;
        atA = atB;
        b = low + golden * (high - low);
        atB = off(b);
      }
    }
    return pointAt((low + high) / 2);
  }

  /// The point of the piece farthest in [direction]: an end, or where the
  /// piece turns back, the roots of the derivative's numerator.
  Vec2 farthest(Vec2 direction) {
    var best = end.dot(direction) > start.dot(direction) ? end : start;
    // As `a s² + b s t + c t²` with s = 1 − t.
    final p = start.dot(direction);
    final q = control.dot(direction);
    final r = end.dot(direction);
    final a = weight * (q - p);
    final b = r - p;
    final c = weight * (r - q);
    final disc = b * b - 4 * a * c;
    if (disc < 0) {
      return best;
    }
    final h = -(b + (b < 0 ? -1 : 1) * math.sqrt(disc)) / 2;
    // The two roots t/s, as h/c and a/h, neither losing digits.
    for (final (t, s) in [(h, c), (a, h)]) {
      if (s + t == 0) {
        continue;
      }
      final at = t / (s + t);
      if (at > 0 && at < 1) {
        final point = pointAt(at);
        if (point.dot(direction) > best.dot(direction)) {
          best = point;
        }
      }
    }
    return best;
  }

  /// How fast the point moves at [t]: the length of the derivative of
  /// [pointAt].
  double speedAt(double t) {
    final s = 1 - t;
    final a = s * s;
    final b = 2 * weight * s * t;
    final c = t * t;
    final under = a + b + c;
    final da = -2 * s;
    final db = 2 * weight * (s - t);
    final dc = 2 * t;
    final over = start * a + control * b + end * c;
    final dOver = start * da + control * db + end * dc;
    return (dOver * under - over * (da + db + dc)).norm / (under * under);
  }

  /// The length of the piece (intent 020).
  ///
  /// A conic's arc has no closed form but a circle's and a parabola's,
  /// so it is integrated: [speedAt] by Gauss–Legendre at eight points,
  /// on halves until the two halves of a stretch say what the stretch
  /// said, to a part in 10¹⁴ of the piece. The piece is a rational
  /// quadratic with a positive weight, so its speed is smooth and never
  /// zero, and eight points are exact to rounding after a few halvings.
  double get length {
    final tolerance =
        1e-14 * (start.distanceTo(control) + control.distanceTo(end));
    double over(double from, double to) {
      final middle = (from + to) / 2;
      final half = (to - from) / 2;
      var sum = 0.0;
      for (var k = 0; k < _gaussNodes.length; k++) {
        final step = half * _gaussNodes[k];
        sum +=
            _gaussWeights[k] *
            (speedAt(middle - step) + speedAt(middle + step));
      }
      return sum * half;
    }

    double refine(double from, double to, double whole, int depth) {
      final middle = (from + to) / 2;
      final first = over(from, middle);
      final second = over(middle, to);
      if (depth == 0 || (first + second - whole).abs() <= tolerance) {
        return first + second;
      }
      return refine(from, middle, first, depth - 1) +
          refine(middle, to, second, depth - 1);
    }

    return refine(0, 1, over(0, 1), _maxLengthHalvings);
  }

  static const int _maxLengthHalvings = 16;

  /// The eight-point Gauss–Legendre rule on [−1, 1], its positive half.
  static const List<double> _gaussNodes = [
    0.1834346424956498,
    0.5255324099163290,
    0.7966664774136267,
    0.9602898564975363,
  ];
  static const List<double> _gaussWeights = [
    0.3626837833783620,
    0.3137066458778873,
    0.2223810344533745,
    0.1012285362903763,
  ];

  /// The area between the piece and its chord, positive when the piece
  /// turns counter-clockwise.
  double get signedCap =>
      (control - start).cross(end - start) / 2 * conicCapRatio(weight);
}

/// The area between a rational quadratic of weight [w] and its chord, as
/// a fraction of its control triangle: 2/3 for a parabola (Archimedes),
/// less for an ellipse, more for a hyperbola.
///
/// One function of the weight, smooth through 1. Its closed forms on the
/// two sides are both 0/0 there, so near 1 it is summed as the series
/// they share: `w·F` with `(1 − w²)·F′ = 3w·F − 2`.
double conicCapRatio(double w) {
  final e = w - 1;
  if (e.abs() < 0.1) {
    var term = 2 / 3;
    var sum = term;
    for (var n = 1; n <= 16; n++) {
      term *= -(n + 2) / (2 * n + 3) * e;
      sum += term;
    }
    return w * sum;
  }
  if (w < 1) {
    final s = math.sqrt(1 - w * w);
    return w * (math.acos(w) - w * s) / (s * s * s);
  }
  final s = math.sqrt(w * w - 1);
  // Divided through by s³ term by term: s³ alone overflows first.
  return w * (w - math.log(w + s) / s) / (s * s);
}

/// An edge of a [RoundCut], in the plane's coordinates.
sealed class RoundCutEdge {
  const RoundCutEdge(this.start, this.end);

  final Vec2 start;
  final Vec2 end;
}

/// A straight edge: where the plane leaves through a flat end, or a line
/// of the side that the plane holds.
///
/// [side] says which (intent 020), and is the edge's name while the
/// plane moves: [baseChord], [farChord], or the line of the side through
/// the base rim's corner 0 or 1 ([sideLine0], [sideLine1]).
final class CutChord extends RoundCutEdge {
  const CutChord(super.start, super.end, this.side);

  final int side;

  static const int baseChord = 0;
  static const int farChord = 1;
  static const int sideLine0 = 2;
  static const int sideLine1 = 3;
}

/// A curved edge: the stretch of the side whose lines stand on the base
/// circle from the angle [from] on for [sweep], counter-clockwise there.
final class CutArc extends RoundCutEdge {
  const CutArc(super.start, super.end, this.from, this.sweep, this.pieces);

  final double from;
  final double sweep;

  /// The edge, end to end.
  final List<ConicPiece> pieces;

  /// The length of the edge: its pieces' (see [ConicPiece.length]).
  double get length {
    var sum = 0.0;
    for (final piece in pieces) {
      sum += piece.length;
    }
    return sum;
  }

  /// Points of the edge from [start] to [end], both included, with no
  /// point of the edge farther than [flatness] from the polyline. They
  /// are points of the curve and not near it.
  List<Vec2> polyline(double flatness) {
    final points = [start];
    void walk(ConicPiece piece, int depth) {
      if (depth == 0 || !(piece.rise > flatness)) {
        points.add(piece.end);
        return;
      }
      final (first, second) = piece.split();
      walk(first, depth - 1);
      walk(second, depth - 1);
    }

    for (final piece in pieces) {
      walk(piece, _maxSplits);
    }
    return points;
  }

  static const int _maxSplits = 10;

  /// The point of the edge nearest [p].
  ///
  /// The pieces are split until each is close to its chord, the chords
  /// say which can hold the nearest point, and on those it is found by
  /// golden section: along a piece that is nearly straight the distance
  /// has one minimum.
  Vec2 nearestTo(Vec2 p) {
    var size = 0.0;
    for (final piece in pieces) {
      size = math.max(size, piece.end.distanceTo(start));
      size = math.max(size, piece.shoulder.distanceTo(start));
    }
    final flatness = size * 1e-3;
    final flat = <(ConicPiece, double)>[];
    void walk(ConicPiece piece, int depth) {
      if (depth > 0 && piece.rise > flatness) {
        final (first, second) = piece.split();
        walk(first, depth - 1);
        walk(second, depth - 1);
        return;
      }
      final along = piece.end - piece.start;
      final t = along.normSquared == 0
          ? 0.0
          : ((p - piece.start).dot(along) / along.normSquared).clamp(0.0, 1.0);
      flat.add((piece, p.distanceTo(piece.start + along * t)));
    }

    for (final piece in pieces) {
      walk(piece, _maxSplits);
    }
    final reach = flat.map((entry) => entry.$2).reduce(math.min) + 2 * flatness;
    var best = start;
    for (final (piece, distance) in flat) {
      if (distance > reach) {
        continue;
      }
      final at = piece.nearestTo(p);
      if (at.distanceTo(p) < best.distanceTo(p)) {
        best = at;
      }
    }
    return end.distanceTo(p) < best.distanceTo(p) ? end : best;
  }
}

/// The region in which a plane cuts a cone or a cylinder (intent 015),
/// in the plane's own coordinates.
///
/// **It is swept by the base circle's own angle.** Every point of the
/// side is on one line of the side, named by the angle θ of its foot on
/// the base circle, and the plane meets that line once. With the plane's
/// heights `H`, the point at θ is
///
/// - on a cylinder `foot + λ·rise`, `λ = −H(foot) / (n·rise)`, on the
///   solid while `0 ≤ λ ≤ 1`;
/// - on a cone `apex + (foot − apex) / g`, `g = 1 − H(foot) / H(apex)`,
///   on the solid while `g ≥ 1`. The other half of a double cone has
///   `g < 0` and never enters.
///
/// Both `λ` and `g` are `α cos θ + β sin θ + γ`, so where the curve
/// enters and leaves the solid is one cosine, and ellipse, parabola and
/// hyperbola are one calculation.
///
/// θ stops naming points in two cases, and there the edges are straight:
/// a plane through the apex, and one along a cylinder's axis direction.
class RoundCut {
  RoundCut._(
    this._cutter,
    this.kind,
    this.edges, {
    required this.cutsBase,
    required this.cutsFarEnd,
  });

  final _Cutter _cutter;

  final RoundCutKind kind;

  /// The angle θ as the parameter of the curved edges.
  late final CurveParameter parameter = arcs.isEmpty
      ? const NoCurveParameter()
      : _CutParameter(_cutter, arcs);

  /// The boundary, each edge starting where the last one ended. A whole
  /// curve is one edge that ends where it starts.
  final List<RoundCutEdge> edges;

  /// Whether a straight edge crosses the base, and the far end of a
  /// cylinder.
  final bool cutsBase;
  final bool cutsFarEnd;

  /// The corner where the plane's line in an end crosses that end's rim
  /// (intent 020): the base's, or with [far] the far end's of a
  /// cylinder. Null while the plane does not cross that rim.
  ///
  /// [which] is 0 or 1, and names the same crossing while the plane
  /// moves: 0 is the one from which the rim climbs over the plane going
  /// counter-clockwise in the base's own axes. The two change places
  /// only through a plane parallel to the end, which crosses no rim.
  Vec2? rimCorner(int which, {bool far = false}) {
    final chord = _chord(far ? CutChord.farChord : CutChord.baseChord);
    if (chord == null) {
      return null;
    }
    return _cutter.whichOnRim(chord.start, far: far) == which
        ? chord.start
        : chord.end;
  }

  /// The two ends of the straight edge named [side] (see [CutChord]),
  /// or null while the cut has no such edge. A chord's are in the rim's
  /// order, corner 0 first; a line of the side starts at the base.
  (Vec2, Vec2)? sideEnds(int side) {
    final chord = _chord(side);
    if (chord == null) {
      return null;
    }
    switch (side) {
      case CutChord.baseChord || CutChord.farChord:
        final far = side == CutChord.farChord;
        return _cutter.whichOnRim(chord.start, far: far) == 0
            ? (chord.start, chord.end)
            : (chord.end, chord.start);
      default:
        final base = rimCorner(side - CutChord.sideLine0)!;
        return chord.start == base
            ? (chord.start, chord.end)
            : (chord.end, chord.start);
    }
  }

  CutChord? _chord(int side) {
    for (final edge in edges) {
      if (edge is CutChord && edge.side == side) {
        return edge;
      }
    }
    return null;
  }

  /// The curved edges: none, one, or the two of a cylinder cut by both
  /// its ends.
  late final List<CutArc> arcs = List.unmodifiable(edges.whereType<CutArc>());

  /// The area of the region. The plane's axes are orthonormal, so it is
  /// the area in space.
  late final double area = _area();

  double _area() {
    final origin = edges.first.start;
    var sum = 0.0;
    for (final edge in edges) {
      switch (edge) {
        case CutChord():
          sum += (edge.start - origin).cross(edge.end - origin) / 2;
        case CutArc(:final pieces):
          for (final piece in pieces) {
            sum += (piece.start - origin).cross(piece.end - origin) / 2;
            sum += piece.signedCap;
          }
      }
    }
    return sum.abs();
  }

  /// The length of the boundary (intent 020): the straight edges end to
  /// end and the curved ones by [CutArc.length]. Worked out when first
  /// asked for, and kept with the cut.
  late final double perimeter = _perimeter();

  double _perimeter() {
    var sum = 0.0;
    for (final edge in edges) {
      sum += switch (edge) {
        CutChord() => edge.start.distanceTo(edge.end),
        CutArc() => edge.length,
      };
    }
    return sum;
  }

  /// The centre of mass: where a text about the region hangs. It is
  /// inside, the region being convex, and moves smoothly as the shape
  /// changes its name. Read off the outline at a thousandth of the
  /// region's size, which is finer than a text is placed.
  late final Vec2 centre = _centre();

  Vec2 _centre() {
    final origin = edges.first.start;
    var size = 0.0;
    for (final edge in edges) {
      size = math.max(size, edge.end.distanceTo(origin));
      if (edge is CutArc) {
        for (final piece in edge.pieces) {
          size = math.max(size, piece.end.distanceTo(origin));
        }
      }
    }
    final points = outline(size * 1e-3);
    var twice = 0.0;
    var moment = Vec2.zero;
    var mean = Vec2.zero;
    for (var i = 0; i < points.length; i++) {
      final a = points[i] - origin;
      final b = points[(i + 1) % points.length] - origin;
      final cross = a.cross(b);
      twice += cross;
      moment += (a + b) * cross;
      mean += a;
    }
    // A sliver has no area to divide by; the mean of its points is on it.
    return twice.abs() <= 1e-9 * size * size
        ? origin + mean / points.length.toDouble()
        : origin + moment / (3 * twice);
  }

  /// The point of the region farthest in [direction], which need not have
  /// length one: four of them are its box in any frame.
  Vec2 farthest(Vec2 direction) {
    var best = edges.first.start;
    void offer(Vec2 p) {
      if (p.dot(direction) > best.dot(direction)) {
        best = p;
      }
    }

    for (final edge in edges) {
      switch (edge) {
        case CutChord():
          offer(edge.end);
        case CutArc(:final pieces):
          for (final piece in pieces) {
            offer(piece.farthest(direction));
          }
      }
    }
    return best;
  }

  /// The boundary as one closed loop of points, the first not repeated,
  /// no part of it farther than [flatness] from the true one.
  List<Vec2> outline(double flatness) {
    final points = <Vec2>[];
    for (final edge in edges) {
      final walked = switch (edge) {
        CutChord() => [edge.start, edge.end],
        CutArc() => edge.polyline(flatness),
      };
      points.addAll(walked.take(walked.length - 1));
    }
    return points;
  }
}

/// The cut of [solid] by [frame]'s plane, or null when the plane misses
/// it, only touches it, or the solid is flat.
///
/// Whether the plane is through the apex, along the axis direction, in
/// an end, or only touching is asked at rounding scale
/// ([sectionMergeEpsilon] of the coordinates' extent), as `sectionLoops` asks
/// whether two of its corners are one. A plane built through the apex
/// passes it only to the last bit. It is a statement about arithmetic:
/// a plane a millionth off the apex cuts a very sharp hyperbola.
RoundCut? cutDiscSolid(DiscSolidShape solid, PlaneFrame frame) {
  if (solid.height == 0) {
    return null;
  }
  final cutter = _Cutter(solid, frame);
  return switch (solid) {
    ConeShape() => cutter.cone(),
    CylinderShape() => cutter.cylinder(),
  };
}

/// The conic in which [frame]'s plane cuts the side of [solid], taken
/// without its ends: both halves of the double cone, or the unbounded
/// cylinder.
///
/// **Total**, like a sphere's: a plane that misses the solid has one
/// too, with or without real points, and in the straight cases it is a
/// pair of lines. Null only for a flat solid, which has no side.
ConicMatrix? discSolidConic(DiscSolidShape solid, PlaneFrame frame) {
  final height = solid.height;
  if (height == 0) {
    return null;
  }
  // Each as (x, y, constant) in the plane's coordinates: the level over
  // the base as a fraction of the height, and the offset from the axis
  // along the base's two axes.
  (double, double, double) along(Vec3 axis) => (
    axis.dot(frame.u),
    axis.dot(frame.v),
    axis.dot(frame.origin - solid.centre),
  );
  final level = along(solid.normal / height);
  (double, double, double) offset(Vec3 axis) {
    final (x, y, c) = along(axis);
    final lean = solid.rise.dot(axis);
    return (x - lean * level.$1, y - lean * level.$2, c - lean * level.$3);
  }

  final p = offset(solid.u);
  final q = offset(solid.v);
  final r = solid.radius;
  final reach = switch (solid) {
    ConeShape() => (-r * level.$1, -r * level.$2, r * (1 - level.$3)),
    CylinderShape() => (0.0, 0.0, r),
  };
  // p² + q² − reach².
  double entry(
    double Function((double, double, double)) i,
    double Function((double, double, double)) j,
  ) => i(p) * j(p) + i(q) * j(q) - i(reach) * j(reach);
  double x((double, double, double) f) => f.$1;
  double y((double, double, double) f) => f.$2;
  double w((double, double, double) f) => f.$3;
  return ConicMatrix(
    Complex(entry(x, x)),
    Complex(entry(x, y)),
    Complex(entry(y, y)),
    Complex(entry(x, w)),
    Complex(entry(y, w)),
    Complex(entry(w, w)),
  );
}

/// One plane against one solid: the heights over the plane, and the
/// point of the plane on each line of the side.
class _Cutter {
  _Cutter(this.solid, this.frame) {
    final n = frame.normal;
    centreHeight = frame.heightOf(solid.centre);
    final a = n.dot(solid.u) * solid.radius;
    final b = n.dot(solid.v) * solid.radius;
    swing = math.sqrt(a * a + b * b);
    crest = math.atan2(b, a);
    climb = n.dot(solid.rise);
    farHeight = frame.heightOf(solid.far);

    double extent(Vec3 p) =>
        math.max(p.x.abs(), math.max(p.y.abs(), p.z.abs()));
    slack =
        sectionMergeEpsilon *
        (1 + math.max(extent(solid.centre), extent(solid.far)) + solid.radius);

    foot0 = frame.pull(solid.centre);
    footU = Vec2(solid.u.dot(frame.u), solid.u.dot(frame.v)) * solid.radius;
    footV = Vec2(solid.v.dot(frame.u), solid.v.dot(frame.v)) * solid.radius;
    rise = Vec2(solid.rise.dot(frame.u), solid.rise.dot(frame.v));
  }

  final DiscSolidShape solid;
  final PlaneFrame frame;

  /// The height over the plane of the base circle's point at θ is
  /// `centreHeight + swing · cos(θ − crest)`.
  late final double centreHeight;
  late final double swing;
  late final double crest;

  /// How far a line of a cylinder's side climbs over the plane.
  late final double climb;
  late final double farHeight;

  /// Heights closer than this are one height.
  late final double slack;

  late final Vec2 foot0;
  late final Vec2 footU;
  late final Vec2 footV;
  late final Vec2 rise;

  Vec2 _foot(double cos, double sin) => foot0 + footU * cos + footV * sin;

  double _height(double cos, double sin) =>
      centreHeight + swing * (cos * math.cos(crest) + sin * math.sin(crest));

  /// Which of a rim's two crossings the plane's point [p] is: 0 where
  /// the rim climbs over the plane going counter-clockwise, 1 where it
  /// comes back down. The height along the rim is a cosine about
  /// [crest], so this is the sign of a sine.
  int whichOnRim(Vec2 p, {required bool far}) {
    final from = frame.lift(p) - (far ? solid.far : solid.centre);
    final angle = math.atan2(from.dot(solid.v), from.dot(solid.u));
    return math.sin(angle - crest) < 0 ? 0 : 1;
  }

  /// The base circle's point at [angle], or the far circle's.
  Vec2 _rim(double angle, {bool far = false}) {
    final foot = _foot(math.cos(angle), math.sin(angle));
    return far ? foot + rise : foot;
  }

  RoundCut? cone() {
    if (farHeight.abs() <= slack) {
      return _throughApex();
    }
    // Counted from the plane on the side away from the apex: the feet
    // that are over there, or on the plane, have their line cut.
    final side = farHeight > 0 ? -1.0 : 1.0;
    final middle = side * centreHeight;
    final top = side > 0 ? crest : crest + math.pi;
    if (swing <= slack) {
      // Parallel to the base, and its own plane included.
      return middle >= -slack ? _whole(top, _name()) : null;
    }
    if (middle + swing <= slack) {
      return null;
    }
    if (middle - swing >= -slack) {
      return _whole(top, _name());
    }
    final half = math.acos((-middle / swing).clamp(-1.0, 1.0));
    final start = _rim(top - half);
    final end = _rim(top + half);
    return RoundCut._(
      this,
      _name(),
      [
        _arc(top - half, 2 * half, start, end),
        CutChord(end, start, CutChord.baseChord),
      ],
      cutsBase: true,
      cutsFarEnd: false,
    );
  }

  RoundCut? _throughApex() {
    if (swing - centreHeight.abs() <= slack) {
      return null;
    }
    final half = math.acos(-centreHeight / swing);
    final apex = frame.pull(solid.far);
    final a = _rim(crest - half);
    final b = _rim(crest + half);
    return RoundCut._(
      this,
      RoundCutKind.triangle,
      [
        CutChord(apex, a, CutChord.sideLine0),
        CutChord(a, b, CutChord.baseChord),
        CutChord(b, apex, CutChord.sideLine1),
      ],
      cutsBase: true,
      cutsFarEnd: false,
    );
  }

  RoundCut? cylinder() {
    final reach = climb.abs();
    if (reach <= slack) {
      return _alongAxis();
    }
    // How far up its line, in height over the plane, each foot's point
    // is: from 0 at the base to [reach] at the far end.
    final side = climb > 0 ? -1.0 : 1.0;
    final middle = side * centreHeight;
    final top = side > 0 ? crest : crest + math.pi;
    if (swing <= slack) {
      return middle >= -slack && middle <= reach + slack
          ? _whole(top, _name())
          : null;
    }
    if (middle + swing <= slack || middle - swing >= reach - slack) {
      return null;
    }
    final cutsBase = middle - swing < -slack;
    final cutsFar = middle + swing > reach + slack;
    // Angles from [top]: past [low] the point is under the base, and
    // short of [high] it is over the far end.
    final low = math.acos((-middle / swing).clamp(-1.0, 1.0));
    final high = math.acos(((reach - middle) / swing).clamp(-1.0, 1.0));
    final List<RoundCutEdge> edges;
    if (!cutsBase && !cutsFar) {
      return _whole(top, _name());
    } else if (!cutsFar) {
      final start = _rim(top - low);
      final end = _rim(top + low);
      edges = [
        _arc(top - low, 2 * low, start, end),
        CutChord(end, start, CutChord.baseChord),
      ];
    } else if (!cutsBase) {
      final start = _rim(top + high, far: true);
      final end = _rim(top - high, far: true);
      edges = [
        _arc(top + high, 2 * (math.pi - high), start, end),
        CutChord(end, start, CutChord.farChord),
      ];
    } else {
      final farStart = _rim(top + high, far: true);
      final baseEnd = _rim(top + low);
      final baseStart = _rim(top - low);
      final farEnd = _rim(top - high, far: true);
      edges = [
        _arc(top + high, low - high, farStart, baseEnd),
        CutChord(baseEnd, baseStart, CutChord.baseChord),
        _arc(top - low, low - high, baseStart, farEnd),
        CutChord(farEnd, farStart, CutChord.farChord),
      ];
    }
    return RoundCut._(
      this,
      _name(),
      List.unmodifiable(edges),
      cutsBase: cutsBase,
      cutsFarEnd: cutsFar,
    );
  }

  RoundCut? _alongAxis() {
    if (swing - centreHeight.abs() <= slack) {
      return null;
    }
    final half = math.acos(-centreHeight / swing);
    final a = _rim(crest - half);
    final b = _rim(crest + half);
    final c = _rim(crest + half, far: true);
    final d = _rim(crest - half, far: true);
    return RoundCut._(
      this,
      RoundCutKind.parallelogram,
      [
        CutChord(a, b, CutChord.baseChord),
        CutChord(b, c, CutChord.sideLine1),
        CutChord(c, d, CutChord.farChord),
        CutChord(d, a, CutChord.sideLine0),
      ],
      cutsBase: true,
      cutsFarEnd: true,
    );
  }

  RoundCut _whole(double from, RoundCutKind kind) {
    final start = _at(math.cos(from), math.sin(from));
    return RoundCut._(
      this,
      kind,
      [_arc(from, 2 * math.pi, start, start)],
      cutsBase: false,
      cutsFarEnd: false,
    );
  }

  /// [_at] and its divisor continued to complex cosines and sines.
  ProjPoint atComplex(Complex cos, Complex sin) {
    Complex linear(double c, double x, double y) =>
        Complex(c) + cos.scale(x) + sin.scale(y);
    final footX = linear(foot0.x, footU.x, footV.x);
    final footY = linear(foot0.y, footU.y, footV.y);
    final height = linear(
      centreHeight,
      swing * math.cos(crest),
      swing * math.sin(crest),
    );
    switch (solid) {
      case ConeShape():
        final apexX = Complex(foot0.x + rise.x);
        final apexY = Complex(foot0.y + rise.y);
        final divisor = Complex.one - height.scale(1 / farHeight);
        if (divisor.abs2 == 0) {
          return ProjPoint(footX - apexX, footY - apexY, Complex.zero);
        }
        return ProjPoint(
          apexX + (footX - apexX) / divisor,
          apexY + (footY - apexY) / divisor,
          Complex.one,
        );
      case CylinderShape():
        final up = height.scale(1 / climb);
        return ProjPoint(
          footX - up.scale(rise.x),
          footY - up.scale(rise.y),
          Complex.one,
        );
    }
  }

  /// The angle of the line of the side through the plane's point [p], a
  /// point of the curve.
  double angleOf(Vec2 p) {
    final from = frame.lift(p) - solid.centre;
    final level = solid.normal.dot(from) / solid.height;
    final off = from - solid.rise * level;
    return math.atan2(off.dot(solid.v), off.dot(solid.u));
  }

  /// What the point at θ is divided by, in homogeneous coordinates.
  double _divisor(double cos, double sin) => switch (solid) {
    ConeShape() => 1 - _height(cos, sin) / farHeight,
    CylinderShape() => 1,
  };

  /// The point of the plane on the line of the side over the foot at
  /// ([cos], [sin]), which for a control point is off the unit circle.
  Vec2 _at(double cos, double sin) {
    final foot = _foot(cos, sin);
    switch (solid) {
      case ConeShape():
        final apex = foot0 + rise;
        return apex + (foot - apex) / _divisor(cos, sin);
      case CylinderShape():
        return foot - rise * (_height(cos, sin) / climb);
    }
  }

  /// The curve over the base circle from [from] on for [sweep], between
  /// the points already known to be its ends.
  CutArc _arc(double from, double sweep, Vec2 start, Vec2 end) {
    final pieces = <ConicPiece>[];
    // A piece of the base circle is a rational quadratic, and the plane
    // sees it through a projection, which carries the control point and
    // multiplies the weight by the divisors. Halved until the weight is
    // positive: a control point past infinity is on the wrong side.
    void add(double a, double b, Vec2 pa, Vec2 pb, int depth) {
      final middle = (a + b) / 2;
      final c = math.cos((b - a) / 2);
      if (b - a <= math.pi / 2 + 1e-9) {
        final cos = math.cos(middle) / c;
        final sin = math.sin(middle) / c;
        final weight =
            c *
            _divisor(cos, sin) /
            math.sqrt(
              _divisor(math.cos(a), math.sin(a)) *
                  _divisor(math.cos(b), math.sin(b)),
            );
        if (weight > _minWeight || depth == 0) {
          pieces.add(
            ConicPiece(pa, _at(cos, sin), pb, math.max(weight, _minWeight)),
          );
          return;
        }
      }
      final pm = _at(math.cos(middle), math.sin(middle));
      add(a, middle, pa, pm, depth - 1);
      add(middle, b, pm, pb, depth - 1);
    }

    add(from, from + sweep, start, end, 48);
    return CutArc(start, end, from, sweep, List.unmodifiable(pieces));
  }

  static const double _minWeight = 0.2;

  /// The curve's class, from how the plane stands to the lines of the
  /// side: it is parallel to none, one, or two of them.
  RoundCutKind _name() {
    if (solid is ConeShape) {
      final spare = climb.abs() - swing;
      if (spare.abs() <= slack) {
        return RoundCutKind.parabola;
      }
      if (spare < 0) {
        return RoundCutKind.hyperbola;
      }
    }
    final conic = discSolidConic(solid, frame)!;
    final xx = conic.xx.re;
    final yy = conic.yy.re;
    final level = sectionMergeEpsilon * (xx.abs() + yy.abs());
    return (xx - yy).abs() <= level && conic.xy.re.abs() <= level
        ? RoundCutKind.circle
        : RoundCutKind.ellipse;
  }
}

/// The base circle's angle, over the curved edges of one cut.
class _CutParameter implements CurveParameter {
  const _CutParameter(this._cutter, this._arcs);

  final _Cutter _cutter;
  final List<CutArc> _arcs;

  /// One arc that is the whole turn.
  bool get _isWhole => _arcs.length == 1 && _arcs.single.sweep >= 2 * math.pi;

  @override
  bool get isEmpty => false;

  @override
  ProjPoint pointAt(Complex angle) => _cutter.atComplex(angle.cos, angle.sin);

  @override
  double? near(Vec2 position, {double? on}) {
    final arcs = on == null ? _arcs : [_arcAt(on)];
    var best = arcs.first;
    var at = best.nearestTo(position);
    for (final arc in arcs.skip(1)) {
      final other = arc.nearestTo(position);
      if (other.distanceTo(position) < at.distanceTo(position)) {
        best = arc;
        at = other;
      }
    }
    final angle = _cutter.angleOf(at);
    if (_isWhole) {
      return angle;
    }
    // Counted from the arc's start, so that it runs on along the arc
    // without a jump of a turn. A rounding short of the start is the
    // start, and past the end the end.
    final along = ccwSweep(best.from, angle);
    if (along <= best.sweep) {
      return best.from + along;
    }
    return along - best.sweep < 2 * math.pi - along
        ? best.from + best.sweep
        : best.from;
  }

  @override
  double clamp(double angle) => _isWhole ? angle : _nearest(angle).$2;

  @override
  (double, double)? stretchAt(double angle) {
    if (_isWhole) {
      return null;
    }
    final arc = _arcAt(angle);
    return (arc.from, arc.sweep);
  }

  CutArc _arcAt(double angle) => _nearest(angle).$1;

  /// The arc [angle] is on or nearest to, and the angle on it. A step to
  /// an end is taken from [angle] itself, so the answer is on the same
  /// turn and a path towards it does not go the long way round.
  (CutArc, double) _nearest(double angle) {
    var best = _arcs.first;
    var step = double.infinity;
    for (final arc in _arcs) {
      if (ccwSweep(arc.from, angle) <= arc.sweep) {
        return (arc, angle);
      }
      final back = ccwSweep(arc.from + arc.sweep, angle);
      final on = ccwSweep(angle, arc.from);
      final nearer = back <= on ? -back : on;
      if (nearer.abs() < step.abs()) {
        best = arc;
        step = nearer;
      }
    }
    return (best, angle + step);
  }
}
