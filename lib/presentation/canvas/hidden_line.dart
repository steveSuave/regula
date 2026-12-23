import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show visibleForTesting;

/// A face that can hide what is behind it: its outline on the screen,
/// and the camera depth of its plane under a screen point (larger is
/// nearer the viewer, as `CanvasViewport.depthOf`).
typedef Occluder = ({List<Offset> loop, double Function(Offset point) depth});

/// Something that hides the ink behind it (intent 004, milestone 5): a
/// flat face of a solid, or a round solid whole.
///
/// **It is asked two questions**, and nothing else is known about it.
/// Whether it hides a point of space; and where, along a straight
/// stroke, that answer might change. The rule the first one states is
/// milestone 3's, per point: ink is hidden when this is in front of it
/// along the view. How much must be in front is the *margin*, and it is
/// a length of solid along the view, in the units of
/// `CanvasViewport.depthOf`: for a flat face that is how far the face's
/// plane is in front of the point, the number it always was, and for a
/// round solid it is the length of the view ray from the point towards
/// the viewer that runs inside the solid. That is what leaves ink *on*
/// a curved surface seen on the near side and hidden on the far side,
/// with the change at the outline, where the length goes to nothing.
/// DECISIONS §"Hidden ink is asked of the occluder".
abstract interface class Hider {
  /// A box on the screen outside which this hides nothing.
  Rect get bounds;

  /// Whether the point of space seen at [point] on the screen, at camera
  /// [depth], has more than [margin] of this in front of it.
  bool hides(Offset point, double depth, double margin);

  /// Adds to [cuts] every parameter in (0, 1) of the stroke from [a] to
  /// [b], at depths [depthA] and [depthB], where [hides] might change
  /// its answer; between two neighbours it does not. False, with nothing
  /// added, when no point of the stroke is hidden.
  bool cutsAlong(
    Offset a,
    Offset b,
    double depthA,
    double depthB,
    double margin,
    List<double> cuts,
  );
}

/// A flat face as a [Hider].
///
/// Under a parallel projection depth runs linearly along a stroke and
/// affinely over a flat face, so along the stroke the answer can change
/// only where it crosses an edge of the face's outline or passes
/// through its plane.
class FaceHider implements Hider {
  FaceHider(this.face);

  final Occluder face;

  @override
  late final Rect bounds = _boundsOf(face.loop);

  @override
  bool hides(Offset point, double depth, double margin) =>
      face.loop.length >= 3 &&
      face.depth(point) - depth - margin > 0 &&
      _inside(face.loop, point);

  @override
  bool cutsAlong(
    Offset a,
    Offset b,
    double depthA,
    double depthB,
    double margin,
    List<double> cuts,
  ) {
    final loop = face.loop;
    if (loop.length < 3) {
      return false;
    }
    // How far the face is in front of the stroke at each end, past the
    // margin; linear in between.
    final g0 = face.depth(a) - depthA - margin;
    final g1 = face.depth(b) - depthB - margin;
    if (g0 <= 0 && g1 <= 0) {
      return false;
    }
    if ((g0 > 0) != (g1 > 0)) {
      cuts.add(g0 / (g0 - g1));
    }
    final along = b - a;
    for (var i = 0; i < loop.length; i++) {
      final p = loop[i];
      final edge = loop[(i + 1) % loop.length] - p;
      final denominator = along.dx * edge.dy - along.dy * edge.dx;
      if (denominator == 0) {
        continue;
      }
      final from = p - a;
      final t = (from.dx * edge.dy - from.dy * edge.dx) / denominator;
      final s = (from.dx * along.dy - from.dy * along.dx) / denominator;
      if (t > 0 && t < 1 && s >= 0 && s <= 1) {
        cuts.add(t);
      }
    }
    return true;
  }
}

/// A sphere as a [Hider], whole: not its near half as a face, because
/// ink inside it is hidden too, by the part of it in front.
///
/// On the screen it is a disc about [centre] of [radius] pixels; its
/// centre is at camera [depth], and [scale] is the pixels in one unit
/// of depth (a parallel projection has one scale). Under a point of the
/// disc at distance ρ from the middle the sphere runs from depth
/// `depth − h` to `depth + h`, with `h = √(radius² − ρ²) / scale`, and
/// what it puts in front of a point at depth `d` there is the length of
/// that stretch above `d`.
class SphereHider implements Hider {
  SphereHider({
    required this.centre,
    required this.radius,
    required this.depth,
    required this.scale,
  });

  final Offset centre;
  final double radius;
  final double depth;
  final double scale;

  @override
  late final Rect bounds = Rect.fromCircle(center: centre, radius: radius);

  /// The length of the sphere along the view in front of a point: zero
  /// outside the disc and for a point on the near surface or nearer.
  double inFrontOf(Offset point, double pointDepth) {
    final reach = radius * radius - (point - centre).distanceSquared;
    if (reach <= 0) {
      return 0;
    }
    final h = math.sqrt(reach) / scale;
    return math.max(0, depth + h - math.max(pointDepth, depth - h));
  }

  @override
  bool hides(Offset point, double depth, double margin) =>
      inFrontOf(point, depth) > margin;

  @override
  bool cutsAlong(
    Offset a,
    Offset b,
    double depthA,
    double depthB,
    double margin,
    List<double> cuts,
  ) {
    // The answer changes where the stroke crosses the outline on the
    // screen, and where it passes through the near surface, taken the
    // margin deeper. Each is a quadratic in the stroke's parameter. (A
    // third place, where the sphere is thinner than the margin just
    // inside its outline, is the outline to thirteen places.)
    final from = a - centre;
    final along = b - a;
    final aa = along.distanceSquared;
    final fa = from.dx * along.dx + from.dy * along.dy;
    final ff = from.distanceSquared;
    final before = cuts.length;
    _addRoots(aa, fa, ff - radius * radius, cuts);
    // Depth in pixels, so that the three coordinates share a unit.
    final z0 = (depthA - (depth - margin)) * scale;
    final dz = (depthB - depthA) * scale;
    _addRoots(aa + dz * dz, fa + z0 * dz, ff + z0 * z0 - radius * radius, cuts);
    // With no crossing at all the stroke is in one state throughout,
    // and its start says which.
    return cuts.length > before || hides(a, depthA, margin);
  }

  /// The roots in (0, 1) of `p·t² + 2·q·t + r`, added to [cuts].
  static void _addRoots(double p, double q, double r, List<double> cuts) {
    if (p <= 0) {
      return;
    }
    final discriminant = q * q - p * r;
    if (discriminant <= 0) {
      return;
    }
    final root = math.sqrt(discriminant);
    // The stable pair: no subtraction of near-equal numbers.
    final big = q >= 0 ? -q - root : -q + root;
    final t1 = big / p;
    if (t1 > 0 && t1 < 1) {
      cuts.add(t1);
    }
    if (big != 0) {
      final t2 = r / big;
      if (t2 > 0 && t2 < 1) {
        cuts.add(t2);
      }
    }
  }
}

Rect _boundsOf(List<Offset> points) {
  if (points.isEmpty) {
    return Rect.zero;
  }
  var left = points.first.dx;
  var right = left;
  var top = points.first.dy;
  var bottom = top;
  for (final p in points.skip(1)) {
    left = math.min(left, p.dx);
    right = math.max(right, p.dx);
    top = math.min(top, p.dy);
    bottom = math.max(bottom, p.dy);
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// The parts of a stroke that something hides: the stretches of the
/// segment from [a] to [b], as parameter intervals in `[0, 1]`, that
/// some one of [hiders] hides. Sorted, merged, empty when nothing hides
/// it.
///
/// **The rule is per point**, and each hider states it for itself (see
/// [Hider]). Nothing is assumed about the solid a face belongs to, so a
/// solid that is not convex, and two solids one behind the other, need
/// no rule of their own. Each hider says where along the stroke its
/// answer might change, and each stretch between two such places is
/// decided at its middle.
///
/// [margin] is what keeps an edge of a face, and anything drawn in a
/// face or on a round surface, from being hidden by what it lies in:
/// rounding would otherwise put half of it behind. It is a tolerance on
/// where ink goes and not on the figure.
List<(double, double)> hiddenBehind(
  Offset a,
  Offset b,
  double depthA,
  double depthB,
  Iterable<Hider> hiders, {
  required double margin,
}) {
  final hidden = <(double, double)>[];
  final along = b - a;
  final rise = depthB - depthA;
  for (final hider in hiders) {
    final cuts = <double>[0, 1];
    if (!hider.cutsAlong(a, b, depthA, depthB, margin, cuts)) {
      continue;
    }
    cuts.sort();
    for (var i = 0; i + 1 < cuts.length; i++) {
      final from = cuts[i];
      final to = cuts[i + 1];
      if (to <= from) {
        continue;
      }
      final middle = (from + to) / 2;
      if (hider.hides(a + along * middle, depthA + rise * middle, margin)) {
        hidden.add((from, to));
      }
    }
  }
  return _merged(hidden);
}

/// [hiddenBehind] for flat faces given as they are collected: what
/// milestone 3 called the parts of a stroke that a face hides.
List<(double, double)> hiddenIntervals(
  Offset a,
  Offset b,
  double depthA,
  double depthB,
  Iterable<Occluder> faces, {
  required double margin,
}) => hiddenBehind(a, b, depthA, depthB, [
  for (final face in faces) FaceHider(face),
], margin: margin);

List<(double, double)> _merged(List<(double, double)> hidden) {
  if (hidden.length < 2) {
    return hidden;
  }
  hidden.sort((x, y) => x.$1.compareTo(y.$1));
  final merged = <(double, double)>[hidden.first];
  for (final (from, to) in hidden.skip(1)) {
    final last = merged.last;
    if (from <= last.$2) {
      if (to > last.$2) {
        merged[merged.length - 1] = (last.$1, to);
      }
    } else {
      merged.add((from, to));
    }
  }
  return merged;
}

/// A point of ink: where it is on the screen and its camera depth.
typedef InkPoint = ({Offset point, double depth});

/// The parts of a curve that something hides (intent 004, milestone 5):
/// parameter intervals in `[0, 1]` of the curve [at], sorted and merged.
///
/// **Hidden-ness is decided at points of the curve, never of a chord.**
/// A chord of a circle drawn on a sphere sags inside the sphere, and
/// every point of it has some of the sphere in front: tested by its
/// chords, the near half of the circle would be hidden too. So the
/// curve is asked for exact points at [steps] equal steps of its
/// parameter, each is decided as a point, and where two neighbours
/// differ the change is found by bisection *on the curve* until the two
/// sides are within [resolution] pixels on the screen.
///
/// With [chords] the curve is the polygon through its sample points
/// and nothing finer is known: a sampled conic, a locus. Each chord is
/// then a straight stroke and is cut exactly, as [hiddenBehind] cuts
/// one, so that a long chord passing behind a small face is not missed
/// between two samples. Such a curve does not lie on a round surface,
/// which is what the first rule is for.
///
/// Between two samples in the same state a curve given by parameter is
/// taken to stay in it, so something narrower than a step, crossed
/// between two samples, is missed. The steps are a few pixels.
List<(double, double)> hiddenAlongCurve(
  InkPoint Function(double u) at,
  int steps,
  Iterable<Hider> hiders, {
  required double margin,
  bool chords = false,
  double resolution = hiddenCurveResolutionPx,
}) {
  final hidden = <(double, double)>[];
  if (steps < 1 || hiders.isEmpty) {
    return hidden;
  }
  if (chords) {
    var from = at(0);
    for (var i = 0; i < steps; i++) {
      final to = at((i + 1) / steps);
      for (final (a, b) in hiddenBehind(
        from.point,
        to.point,
        from.depth,
        to.depth,
        hiders,
        margin: margin,
      )) {
        // Whole chords join their neighbours exactly: the end of one
        // and the start of the next are the same number.
        hidden.add((
          a == 0 ? i / steps : (i + a) / steps,
          b == 1 ? (i + 1) / steps : (i + b) / steps,
        ));
      }
      from = to;
    }
    return _merged(hidden);
  }
  bool hiddenAt(InkPoint p) {
    for (final hider in hiders) {
      if (hider.hides(p.point, p.depth, margin)) {
        return true;
      }
    }
    return false;
  }

  /// Where between [lo] and [hi], which differ, the state changes.
  double change(double lo, InkPoint atLo, bool stateLo, double hi) {
    var low = lo;
    var high = hi;
    var lowPoint = atLo.point;
    var highPoint = at(hi).point;
    for (var i = 0; i < 48; i++) {
      if ((highPoint - lowPoint).distance <= resolution) {
        break;
      }
      final middle = (low + high) / 2;
      if (middle <= low || middle >= high) {
        break;
      }
      final p = at(middle);
      if (hiddenAt(p) == stateLo) {
        low = middle;
        lowPoint = p.point;
      } else {
        high = middle;
        highPoint = p.point;
      }
    }
    return (low + high) / 2;
  }

  var previous = at(0);
  var state = hiddenAt(previous);
  var since = 0.0;
  for (var i = 1; i <= steps; i++) {
    final u = i == steps ? 1.0 : i / steps;
    final p = at(u);
    final next = hiddenAt(p);
    if (next != state) {
      final turn = change((i - 1) / steps, previous, state, u);
      if (state) {
        hidden.add((since, turn));
      }
      since = turn;
      state = next;
    }
    previous = p;
  }
  if (state) {
    hidden.add((since, 1));
  }
  return hidden;
}

/// Milestone 3's function, word for word, kept beside [hiddenBehind]
/// until stage B of milestone 5 closes: the test that holds the two
/// equal to the bit on flat faces is what lets the rewrite ship.
@visibleForTesting
List<(double, double)> hiddenIntervalsAsMilestone3(
  Offset a,
  Offset b,
  double depthA,
  double depthB,
  Iterable<Occluder> faces, {
  required double margin,
}) {
  final hidden = <(double, double)>[];
  final along = b - a;
  for (final face in faces) {
    final loop = face.loop;
    if (loop.length < 3) {
      continue;
    }
    // How far the face is in front of the segment at each end, past the
    // margin; linear in between.
    final g0 = face.depth(a) - depthA - margin;
    final g1 = face.depth(b) - depthB - margin;
    if (g0 <= 0 && g1 <= 0) {
      continue;
    }
    final cuts = <double>[0, 1];
    if ((g0 > 0) != (g1 > 0)) {
      cuts.add(g0 / (g0 - g1));
    }
    for (var i = 0; i < loop.length; i++) {
      final p = loop[i];
      final edge = loop[(i + 1) % loop.length] - p;
      final denominator = along.dx * edge.dy - along.dy * edge.dx;
      if (denominator == 0) {
        continue;
      }
      final from = p - a;
      final t = (from.dx * edge.dy - from.dy * edge.dx) / denominator;
      final s = (from.dx * along.dy - from.dy * along.dx) / denominator;
      if (t > 0 && t < 1 && s >= 0 && s <= 1) {
        cuts.add(t);
      }
    }
    cuts.sort();
    for (var i = 0; i + 1 < cuts.length; i++) {
      final from = cuts[i];
      final to = cuts[i + 1];
      if (to <= from) {
        continue;
      }
      final middle = (from + to) / 2;
      if (g0 + (g1 - g0) * middle > 0 && _inside(loop, a + along * middle)) {
        hidden.add((from, to));
      }
    }
  }
  if (hidden.length < 2) {
    return hidden;
  }
  hidden.sort((x, y) => x.$1.compareTo(y.$1));
  final merged = <(double, double)>[hidden.first];
  for (final (from, to) in hidden.skip(1)) {
    final last = merged.last;
    if (from <= last.$2) {
      if (to > last.$2) {
        merged[merged.length - 1] = (last.$1, to);
      }
    } else {
      merged.add((from, to));
    }
  }
  return merged;
}

/// [hidden] with every stretch shorter than [least] — hidden or seen —
/// given to its neighbour, so that no piece of a stroke is too short to
/// draw.
///
/// An edge that runs behind a face up to a corner they share is hidden
/// up to the corner, give or take the margin: what is left at the
/// corner is a piece of the stroke a fraction of a pixel long, which
/// would be drawn as a speck of solid line at the end of a dashed one.
/// [least] is that length as a fraction of the stroke.
List<(double, double)> absorbSlivers(
  List<(double, double)> hidden,
  double least,
) {
  if (hidden.isEmpty) {
    return hidden;
  }
  // The whole stroke as alternating pieces.
  final pieces = <({double from, double to, bool hidden})>[];
  var at = 0.0;
  for (final (from, to) in hidden) {
    if (from > at) {
      pieces.add((from: at, to: from, hidden: false));
    }
    pieces.add((from: from, to: to, hidden: true));
    at = to;
  }
  if (at < 1) {
    pieces.add((from: at, to: 1, hidden: false));
  }
  if (pieces.length > 1) {
    for (var i = 0; i < pieces.length; i++) {
      final piece = pieces[i];
      if (piece.to - piece.from < least) {
        final neighbour = i > 0 ? pieces[i - 1] : pieces[i + 1];
        pieces[i] = (from: piece.from, to: piece.to, hidden: neighbour.hidden);
      }
    }
  }
  final result = <(double, double)>[];
  for (final piece in pieces) {
    if (!piece.hidden) {
      continue;
    }
    if (result.isNotEmpty && result.last.$2 == piece.from) {
      result[result.length - 1] = (result.last.$1, piece.to);
    } else {
      result.add((piece.from, piece.to));
    }
  }
  return result;
}

/// The stretches of `[0, 1]` that [hidden] leaves: what is drawn as it
/// always was.
List<(double, double)> visibleIntervals(List<(double, double)> hidden) {
  final visible = <(double, double)>[];
  var at = 0.0;
  for (final (from, to) in hidden) {
    if (from > at) {
      visible.add((at, from));
    }
    at = to;
  }
  if (at < 1) {
    visible.add((at, 1));
  }
  return visible;
}

/// Even-odd: an outline that crosses itself, or a face that is not
/// convex, is read the way the painter fills it.
bool _inside(List<Offset> polygon, Offset p) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i];
    final b = polygon[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) &&
        p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// How closely, in pixels, the place where a curve passes behind
/// something is found.
const double hiddenCurveResolutionPx = 0.25;

/// The dash period, in pixels, of a hidden stretch of a stroke that is
/// solid where it is seen.
const double hiddenDashPeriod = 8;

/// The stroke width, in pixels, of a measurement's witness: the thin
/// line a distance through the air is the length of (intent 004,
/// milestone 4). Thinner than any object's stroke, because it is not
/// one.
const double witnessStrokeWidth = 1;

/// How much of its opacity a hidden stretch keeps.
const double hiddenInkAlpha = 0.6;

/// The depth by which ink must be behind a face to be hidden by it, as
/// a fraction of the depth the solids span. Ink in a face's own plane
/// is level with it up to rounding, which is many orders smaller.
const double hiddenDepthMargin = 1e-6;

/// The least such depth, for a figure with no depth to speak of.
const double hiddenDepthFloor = 1e-12;

/// The shortest piece of a stroke, in pixels, drawn in a state of its
/// own; a shorter one takes its neighbour's.
const double hiddenSliverPx = 1.5;
