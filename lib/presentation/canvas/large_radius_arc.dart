import 'dart:math' as math;
import 'dart:ui';

/// Screen radius (px) above which circle and arc carriers are drawn as
/// sampled polyline paths instead of `drawCircle` / `drawArc`.
///
/// Mobile GPU backends (Impeller in particular, and fp16 shader paths on
/// some Android GPUs) silently drop circle/oval primitives once the
/// radius grows to thousands of pixels, so a big circle vanishes at high
/// zoom even while its rim crosses the screen. Straight segments with
/// far-away endpoints render fine (the infinite-line strategy relies on
/// that), so the fallback keeps every vertex near the viewport and lets
/// the canvas clip do the rest. At this threshold the polyline's sagitta
/// error stays under [maxSagitta], far below a pixel.
const double largeRadiusThreshold = 2048.0;

/// Largest allowed deviation (px) between a sampled chord and the true
/// arc — chooses the chord length in [addSampledArc].
const double maxSagitta = 0.05;

/// Upper bound on segments per sampled arc, so a full turn of an
/// extremely large circle can't build an absurd path. Only reachable
/// when most of the rim is on screen, where the resulting coarser
/// sagitta is still invisible relative to the radius.
const int maxArcSegments = 4096;

/// The angular window (screen angles, y-down) of the circle around
/// [center] with [radius] whose rim can intersect the canvas [size]
/// padded by [margin] px, or null when the rim misses the canvas
/// entirely (the circle wholly off screen — or the viewport strictly
/// inside the disc, where a stroke draws nothing).
///
/// `halfWidth == pi` means the full circle: the canvas surrounds or
/// straddles the center, so no direction can be ruled out. Otherwise the
/// window is the cone from the center tangent to the canvas's bounding
/// circle — every canvas point, rim or interior, lies within it.
({double center, double halfWidth})? visibleAngularWindow({
  required Offset center,
  required double radius,
  required Size size,
  required double margin,
}) => visibleAngularWindowIn(
  center: center,
  radius: radius,
  frame: Offset.zero & size,
  margin: margin,
);

/// [visibleAngularWindow] for a canvas region that does not start at the
/// origin: the painter's planar frame under a tilted camera (intent 004),
/// which is the canvas pulled back through the sheet map. For
/// `Offset.zero & size` the arithmetic is the same to the bit.
({double center, double halfWidth})? visibleAngularWindowIn({
  required Offset center,
  required double radius,
  required Rect frame,
  required double margin,
}) {
  final viewCenter = frame.center;
  final toView = viewCenter - center;
  final dist = toView.distance;
  // Half-diagonal of the canvas, padded: the canvas's bounding circle.
  final reach = (viewCenter - frame.topLeft).distance + margin;
  if ((dist - radius).abs() > reach) {
    return null;
  }
  if (dist <= reach) {
    return (center: 0, halfWidth: math.pi);
  }
  return (
    center: math.atan2(toView.dy, toView.dx),
    halfWidth: math.asin(reach / dist),
  );
}

/// The pieces of the arc from [start] through a signed [sweep] (screen
/// angles) that fall inside [window], as increasing `(start, end)`
/// subintervals of the arc's own angle range, ascending and disjoint.
/// Empty when the arc never enters the window. Handles the ±2π
/// wraparound between the atan2-based window and an arbitrarily-phased
/// arc by intersecting against the window's shifted copies.
List<({double start, double end})> arcWindowOverlap({
  required double start,
  required double sweep,
  required ({double center, double halfWidth}) window,
}) {
  final a = sweep >= 0 ? start : start + sweep;
  final b = a + sweep.abs();
  final pieces = <({double start, double end})>[];
  for (var k = -2; k <= 2; k++) {
    final shift = k * 2 * math.pi;
    final lo = window.center - window.halfWidth + shift;
    final hi = window.center + window.halfWidth + shift;
    final s = math.max(a, lo);
    final e = math.min(b, hi);
    if (e - s > 1e-9) {
      pieces.add((start: s, end: e));
    }
  }
  return pieces;
}

/// Appends the arc of the circle around [center] with [radius] from
/// screen angle [start] to [end] (increasing, y-down convention) as a
/// polyline whose sagitta stays below [maxSagitta], capped at
/// [maxArcSegments] segments. Starts a new contour unless
/// [startWithMove] is false, which continues the current one with a
/// straight chord to the arc's first point.
void addSampledArc(
  Path path,
  Offset center,
  double radius,
  double start,
  double end, {
  bool startWithMove = true,
}) {
  var first = startWithMove;
  for (final point in sampledArc(center, radius, start, end)) {
    if (first) {
      path.moveTo(point.dx, point.dy);
      first = false;
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
}

/// The points [addSampledArc] walks.
List<Offset> sampledArc(
  Offset center,
  double radius,
  double start,
  double end,
) {
  final span = end - start;
  final chord = math.sqrt(8 * radius * maxSagitta);
  final segments = (span * radius / chord).ceil().clamp(2, maxArcSegments);
  return [
    for (var i = 0; i <= segments; i++)
      center +
          Offset(
                math.cos(start + span * i / segments),
                math.sin(start + span * i / segments),
              ) *
              radius,
  ];
}

/// The stretch of the rim of a large circle that can be seen on a canvas
/// of [size], as points: what a sphere's outline is drawn and picked by
/// past [largeRadiusThreshold] (intent 019). Empty when the rim is out of
/// sight.
List<Offset> visibleRim({
  required Offset center,
  required double radius,
  required Size size,
  required double margin,
}) {
  final window = visibleAngularWindow(
    center: center,
    radius: radius,
    size: size,
    margin: margin,
  );
  return window == null
      ? const []
      : sampledArc(
          center,
          radius,
          window.center - window.halfWidth,
          window.center + window.halfWidth,
        );
}

/// A convex polygon that covers exactly the disc's pixels within [frame]:
/// the frame itself when it sits inside the disc, empty when it sits
/// outside, otherwise the pie slice over the visible window (every point
/// of the frame lies inside the tangent cone the window comes from), cut
/// off behind the frame.
///
/// **Cut off, because every corner has to be near the canvas** (see
/// [largeRadiusThreshold]). The slice used to run to the centre. With that
/// a million pixels away, the software renderer Chrome has on a machine
/// without a GPU smeared the tint's edge over a dozen pixels and more
/// (intent 019).
List<Offset> visibleDiscPolygon({
  required Offset center,
  required double radius,
  required Rect frame,
  required double margin,
}) {
  final window = visibleAngularWindowIn(
    center: center,
    radius: radius,
    frame: frame,
    margin: margin,
  );
  if (window == null) {
    return radius > (frame.center - center).distance
        ? [frame.topLeft, frame.topRight, frame.bottomRight, frame.bottomLeft]
        : const [];
  }
  if (window.halfWidth >= math.pi - 1e-9) {
    return sampledArc(center, radius, 0, 2 * math.pi);
  }
  final arc = sampledArc(
    center,
    radius,
    window.center - window.halfWidth,
    window.center + window.halfWidth,
  );
  // The frame is within `reach` of its middle, and the line across the
  // slice at that depth cuts the slice's sides this far from the centre,
  // `(dist - reach) / cos(halfWidth)`; never past the rim, where the slice
  // is down to its cap.
  final dist = (frame.center - center).distance;
  final reach = (frame.center - frame.topLeft).distance + margin;
  final behind = math.min(
    1.0,
    dist * math.sqrt((dist - reach) / (dist + reach)) / radius,
  );
  return [
    ...arc,
    center + (arc.last - center) * behind,
    center + (arc.first - center) * behind,
  ];
}

/// The part of the convex [polygon] on one side of the line through [a]
/// and [b]: where the cross product of `b - a` with the way from [a] to
/// the point has the sign of [side]. Empty when nothing is there.
List<Offset> clipToSide(
  List<Offset> polygon,
  Offset a,
  Offset b, {
  required double side,
}) {
  final along = b - a;
  double height(Offset p) =>
      (along.dx * (p.dy - a.dy) - along.dy * (p.dx - a.dx)) * side.sign;
  final kept = <Offset>[];
  for (var i = 0; i < polygon.length; i++) {
    final p = polygon[i];
    final q = polygon[(i + 1) % polygon.length];
    final hp = height(p);
    final hq = height(q);
    if (hp >= 0) {
      kept.add(p);
    }
    if ((hp > 0 && hq < 0) || (hp < 0 && hq > 0)) {
      kept.add(Offset.lerp(p, q, hp / (hp - hq))!);
    }
  }
  return kept;
}
