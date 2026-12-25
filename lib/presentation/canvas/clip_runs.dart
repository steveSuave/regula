import '../../domain/math/vec2.dart';

/// The polyline through [points] clipped to the box [min]..[max], as runs
/// of points: one for each time it is inside. A null point is a gap.
/// [trimmed] says whether the box took anything away, and [hasGap]
/// whether there was a gap.
///
/// Clipping is exact and by segment, so a run that leaves the box and
/// comes back is two runs rather than one across the middle. A segment
/// nothing trimmed keeps its endpoints *bit-identical*, so a figure that
/// fits on screen paints exactly what it would have unclipped.
({List<List<Vec2>> runs, bool trimmed, bool hasGap}) clipRuns(
  Iterable<Vec2?> points,
  ({Vec2 min, Vec2 max}) box,
) {
  final runs = <List<Vec2>>[];
  List<Vec2>? run;
  Vec2? runEnd;
  var trimmed = false;
  var hasGap = false;
  void endRun() {
    if (run != null) {
      runs.add(run!);
    }
    run = null;
    runEnd = null;
  }

  Vec2? previous;
  for (final point in points) {
    if (point == null) {
      endRun();
      hasGap = true;
      previous = null;
      continue;
    }
    if (previous == null) {
      previous = point;
      continue;
    }
    final from = previous;
    previous = point;
    final piece = clipSegmentToBox(from, point, box.min, box.max);
    if (piece == null) {
      // Wholly outside: the stroke resumes where the curve comes back.
      endRun();
      trimmed = true;
      continue;
    }
    final (start, end) = piece;
    if (start != from || end != point) {
      trimmed = true;
    }
    if (run == null || runEnd != start) {
      endRun();
      run = [start];
    }
    run!.add(end);
    runEnd = end;
  }
  endRun();
  return (runs: runs, trimmed: trimmed, hasGap: hasGap);
}

/// The part of the segment [a]→[b] inside the box [min]..[max], or null
/// when none of it is (Liang–Barsky).
///
/// An endpoint the box does not cut is returned **as itself**, not
/// recomputed from its parameter, so an unclipped segment survives bit
/// for bit. A non-finite endpoint is refused rather than clamped: it
/// has no position to clip toward, and it is exactly what must never
/// reach a `Path`.
(Vec2, Vec2)? clipSegmentToBox(Vec2 a, Vec2 b, Vec2 min, Vec2 max) {
  if (!a.x.isFinite || !a.y.isFinite || !b.x.isFinite || !b.y.isFinite) {
    return null;
  }
  final dx = b.x - a.x;
  final dy = b.y - a.y;
  var t0 = 0.0;
  var t1 = 1.0;
  for (final (p, q) in [
    (-dx, a.x - min.x),
    (dx, max.x - a.x),
    (-dy, a.y - min.y),
    (dy, max.y - a.y),
  ]) {
    if (p == 0) {
      // Parallel to this edge: in or out for the whole segment.
      if (q < 0) return null;
      continue;
    }
    final r = q / p;
    if (p < 0) {
      if (r > t1) return null;
      if (r > t0) t0 = r;
    } else {
      if (r < t0) return null;
      if (r < t1) t1 = r;
    }
  }
  return (
    t0 == 0 ? a : Vec2(a.x + t0 * dx, a.y + t0 * dy),
    t1 == 1 ? b : Vec2(a.x + t1 * dx, a.y + t1 * dy),
  );
}
