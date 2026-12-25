import 'dart:math' as math;
import 'dart:ui';

import '../../domain/construction/geo_object.dart';
import '../../domain/construction/objects/arc.dart';
import '../../domain/construction/objects/circle_segment.dart';
import '../../domain/construction/objects/sector.dart';
import '../../domain/math/circle_eq.dart';
import '../../domain/math/round_shape.dart';
import '../../domain/math/vec2.dart';
import '../../domain/projective/conic_shape.dart';
import 'canvas_viewport.dart';
import 'hidden_line.dart';
import 'large_radius_arc.dart';
import 'round_outline.dart';
import 'screen_figure.dart';

/// One stroke of an object's curved ink, as the hidden pass needs it
/// (intent 004, milestone 5): a point of the screen with its camera
/// depth for every parameter in `[0, 1]`, and the number of equal
/// [steps] of the parameter it is drawn in.
///
/// Either the curve is known exactly at every parameter (an arc of a
/// circle), or only at its sample points ([chords]), and [at] runs
/// straight between them. `hiddenAlongCurve` treats the two
/// differently, and says why.
class InkCurve {
  InkCurve(this.steps, this.at, {this.closed = false}) : chords = false;

  /// The polygon through [points], in order.
  InkCurve.through(List<InkPoint> points)
    : steps = points.length - 1,
      chords = true,
      closed = points.length > 2 && points.first.point == points.last.point,
      at = ((u) {
        final last = points.length - 1;
        if (last <= 0) {
          return points.first;
        }
        final x = u * last;
        final i = x.floor().clamp(0, last - 1);
        final f = x - i;
        if (f <= 0) {
          return points[i];
        }
        if (f >= 1) {
          return points[i + 1];
        }
        final from = points[i];
        final to = points[i + 1];
        return (
          point: from.point + (to.point - from.point) * f,
          depth: from.depth + (to.depth - from.depth) * f,
        );
      });

  final int steps;
  final InkPoint Function(double u) at;
  final bool chords;

  /// Whether the curve ends where it began: a stretch that runs through
  /// that point is then drawn as one stroke.
  final bool closed;

  /// The sample points, exactly: one at each step, both ends included.
  /// Worked out once, since the pass reads them three times over (the
  /// curve's box, its states, its strokes).
  late final List<InkPoint> points = [
    for (var i = 0; i <= steps; i++) at(i >= steps ? 1.0 : i / steps),
  ];

  /// The sample point at step [i].
  InkPoint sample(int i) => points[i];
}

/// The length on screen, in pixels, of one step of a curve drawn from
/// its samples. A circle of 100 px radius in such steps strays from the
/// true curve by about a hundredth of a pixel.
const double inkCurveStepPx = 3;

/// The curved strokes of a visible, defined [object] under [camera], or
/// null when it has none that the hidden pass can cut: a kind with
/// straight ink or with none, and a circle too large on screen to be
/// walked whole, which stays with its per-kind code.
///
/// The geometry is the painter's per-kind code's, restated as points:
/// what is drawn from these is the same curve, to under a pixel, and it
/// is drawn from them only where part of it is hidden. [box] is the
/// world box, in the object's own sheet, that unbounded curves are
/// clipped to, and [locusRuns] the painter's own clipping of a locus.
List<InkCurve>? curveInkOf(
  CanvasViewport camera,
  GeoObject object, {
  required ({Vec2 min, Vec2 max}) box,
  required double conicFlatnessPx,
  List<List<Vec2>> Function(GeoLocus locus)? locusRuns,
}) {
  final viewport = camera.forObject(object);
  if (object is GeoRoundSolid) {
    final shape = object.shape;
    switch (shape) {
      case null:
        return null;
      case SphereShape():
        // The outline: a circle of the screen, all of it at the
        // centre's depth.
        final outline = sphereOutline(viewport, shape);
        if (outline.radius > largeRadiusThreshold) {
          return null;
        }
        return [
          InkCurve(_stepsFor(2 * math.pi * outline.radius), (u) {
            final turn = 2 * math.pi * u;
            return (
              point:
                  outline.centre +
                  Offset(math.cos(turn), math.sin(turn)) * outline.radius,
              depth: outline.depth,
            );
          }, closed: true),
        ];
      case DiscSolidShape():
        // Its grazing generators: straight, and cut exactly.
        return [
          for (final (from, to) in outlineGenerators(
            shape,
            viewport.towardsViewer,
          ))
            InkCurve.through([
              (
                point: viewport.spaceToScreen(from),
                depth: viewport.depthOf(from),
              ),
              (point: viewport.spaceToScreen(to), depth: viewport.depthOf(to)),
            ]),
        ];
    }
  }
  if (object is GeoAngle && drawnInSpace(object)) {
    final marker = spaceAngleMarker(viewport, object);
    if (marker == null) {
      return null;
    }
    return [
      InkCurve.through([
        for (final p in [...marker, marker.first])
          (point: viewport.spaceToScreen(p), depth: viewport.depthOf(p)),
      ]),
    ];
  }
  if (drawnInSpace(object)) {
    return null;
  }
  final flat = viewport.flat;
  // A point of the planar frame carried to the screen by the sheet map,
  // at the depth of the sheet there.
  InkPoint lift(Offset planar) {
    final point = viewport.sheetToScreen(planar);
    return (point: point, depth: viewport.sheetDepthAt(point));
  }

  InkCurve through(Iterable<Offset> planar) =>
      InkCurve.through([for (final p in planar) lift(p)]);

  // World angles, so that the view's rotation is the camera's business.
  InkCurve arc(
    CircleEq circle,
    double start,
    double sweep, {
    bool closed = false,
  }) {
    final radius = flat.worldToScreenLength(circle.radius);
    return InkCurve(_stepsFor(radius * sweep.abs()), closed: closed, (u) {
      final angle = start + sweep * u;
      return lift(
        flat.worldToScreen(
          circle.center +
              Vec2(math.cos(angle), math.sin(angle)) * circle.radius,
        ),
      );
    });
  }

  bool tooLarge(CircleEq circle) =>
      flat.worldToScreenLength(circle.radius) > largeRadiusThreshold;

  switch (object) {
    case Arc():
      final circle = object.circle!;
      if (tooLarge(circle)) {
        return null;
      }
      return [
        arc(circle, object.startAngle!, object.sweep!),
        if (object is CircleSegment)
          through([
            flat.worldToScreen(object.endPosition!),
            flat.worldToScreen(object.startPosition!),
          ]),
      ];
    case Sector():
      final circle = object.circle!;
      if (tooLarge(circle)) {
        return null;
      }
      final rim = arc(circle, object.startAngle!, object.sweep!);
      final centre = flat.worldToScreen(circle.center);
      Offset end(double angle) => flat.worldToScreen(
        circle.center + Vec2(math.cos(angle), math.sin(angle)) * circle.radius,
      );
      return [
        through([centre, end(object.startAngle!)]),
        rim,
        through([end(object.startAngle! + object.sweep!), centre]),
      ];
    case GeoCircle():
      final circle = object.circle;
      if (circle != null) {
        return tooLarge(circle)
            ? null
            : [arc(circle, 0, 2 * math.pi, closed: true)];
      }
      final strokes = ConicShape.of(object.conic!).polylines(
        min: box.min,
        max: box.max,
        flatness: flat.screenToWorldLength(conicFlatnessPx),
      );
      return [
        for (final stroke in strokes)
          if (stroke.points.length >= 2)
            through([
              for (final point in stroke.points) flat.worldToScreen(point),
              if (stroke.closed) flat.worldToScreen(stroke.points.first),
            ]),
      ];
    case GeoAngle():
      final angle = object.angle!;
      final vertex = flat.worldToScreen(angle.vertex);
      final radius = object.attributes.angleMarkerRadius;
      if ((angle.sweep - math.pi / 2).abs() <= defaultEpsilon) {
        final side = 0.7 * radius;
        final d1 = angle.startDirection;
        final d2 = d1.rotated(angle.sweep);
        Offset corner(Vec2 d) => vertex + flat.worldToScreenDirection(d) * side;
        return [
          through([vertex, corner(d1), corner(d1 + d2), corner(d2), vertex]),
        ];
      }
      // The marker's radius is pixels of the planar frame, and its
      // angles are the screen's there: turning the other way from the
      // world's.
      final start = flat.worldToScreenAngle(angle.startDirection.angle);
      Offset rim(double u) {
        final at = start - angle.sweep * u;
        return vertex + Offset(math.cos(at), math.sin(at)) * radius;
      }
      return [
        through([vertex, rim(0)]),
        InkCurve(_stepsFor(radius * angle.sweep), (u) => lift(rim(u))),
        through([rim(1), vertex]),
      ];
    case GeoLocus():
      final runs = locusRuns?.call(object);
      if (runs == null) {
        return null;
      }
      return [
        for (final run in runs)
          if (run.length >= 2)
            through([for (final point in run) flat.worldToScreen(point)]),
      ];
    default:
      return null;
  }
}

int _stepsFor(double lengthPx) =>
    (lengthPx / inkCurveStepPx).ceil().clamp(8, 4096);
