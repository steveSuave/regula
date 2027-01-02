import 'dart:math' as math;
import 'dart:ui';

import '../../domain/construction/geo_object.dart';
import '../../domain/construction/objects/circle_segment.dart';
import '../../domain/construction/objects/round_section.dart';
import '../../domain/construction/objects/sector.dart';
import '../../domain/math/circle_eq.dart';
import '../../domain/math/round_shape.dart';
import '../../domain/math/vec2.dart';
import '../../domain/math/vec3.dart';
import '../../domain/projective/conic_shape.dart';
import '../../domain/projective/space/round_section.dart';
import 'canvas_viewport.dart';
import 'clip_runs.dart';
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

/// The equator of a sphere, or of a part of one, as ink (intent 035),
/// or null when it has none to draw ([roundEquator]).
InkCurve? equatorInkOf(CanvasViewport camera, GeoRoundSolid object) {
  final shape = object.shape;
  if (shape == null) {
    return null;
  }
  final viewport = camera.forObject(object);
  final equator = roundEquator(viewport, shape);
  if (equator == null) {
    return null;
  }
  return InkCurve(_stepsFor(equator.lengthPx), (u) {
    final p = equator.at(u);
    return (point: viewport.spaceToScreen(p), depth: viewport.depthOf(p));
  }, closed: equator.closed);
}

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
      case CutRoundShape():
        // A part strokes all it shows of itself: its rims, its sides
        // and the edge of its cut. What lies on a round surface is
        // given by parameter, to be decided at its own points.
        InkPoint ink(Vec3 p) =>
            (point: viewport.spaceToScreen(p), depth: viewport.depthOf(p));
        final step = viewport.screenToWorldLength(inkCurveStepPx);
        final flatness = viewport.screenToWorldLength(roundSectionFlatnessPx);
        return [
          for (final stroke in roundPartPicture(viewport, shape).curves)
            if (stroke.at case final at?)
              InkCurve(
                _stepsFor(_screenLength(viewport, stroke.points)),
                (u) => ink(at(u)),
                closed: stroke.closed,
              )
            else if (stroke.pieces case final pieces?)
              ..._arcCurves(
                pieces,
                (p) => ink(stroke.frame!.lift(p)),
                step: step,
                flatness: flatness,
                closed: stroke.closed,
              )
            else
              InkCurve.through([for (final p in stroke.points) ink(p)]),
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
  // at the depth of the sheet there. The depth is read through space and
  // not back off the screen: seen edge-on a plane has none to read, and
  // its ink would all be taken for the plane's origin (the centre of the
  // sphere, for an arc of a great circle, which is behind its surface).
  InkPoint lift(Offset planar) => (
    point: viewport.sheetToScreen(planar),
    depth: viewport.depthOnSheet(planar),
  );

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
    case GeoArc():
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
    case RoundSection():
      return _sectionCurves(camera, object, box);
    case GeoCircle():
      final circle = object.circle;
      if (circle != null) {
        return tooLarge(circle)
            ? null
            : [arc(circle, 0, 2 * math.pi, closed: true)];
      }
      final strokes = ConicShape.of(object.worldConic!).polylines(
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

/// The edges of a section of a cone or a cylinder (intent 015), as far as
/// [box] sees them.
///
/// The curved edges lie on the solid, so they have to be given by
/// parameter and decided at their own points: a chord sags inside. Each
/// piece is split at its shoulder until it is a step long, so that the
/// samples are even along the edge where the base circle's angle is not:
/// a sharp hyperbola has nearly all its length in a sliver of the angle,
/// and its tip is a shoulder and so a sample. A piece out of the box is
/// left out before it is split, so the steps are as many as can be seen
/// at any zoom.
List<InkCurve> _sectionCurves(
  CanvasViewport camera,
  RoundSection section,
  ({Vec2 min, Vec2 max}) box,
) {
  final frame = section.sheet.frame!;
  // Straight through space, and not by way of the sheet map: seen
  // edge-on, a plane has no depth to read back off the screen.
  InkPoint lift(Vec2 p) {
    final at = frame.lift(p);
    return (point: camera.spaceToScreen(at), depth: camera.depthOf(at));
  }

  final step = camera.screenToWorldLength(inkCurveStepPx);
  final flatness = camera.screenToWorldLength(roundSectionFlatnessPx);
  bool isOut(ConicPiece piece) {
    final ConicPiece(:start, :control, :end) = piece;
    bool all(bool Function(Vec2) test) =>
        test(start) && test(control) && test(end);
    return all((p) => p.x < box.min.x) ||
        all((p) => p.x > box.max.x) ||
        all((p) => p.y < box.min.y) ||
        all((p) => p.y > box.max.y);
  }

  final curves = <InkCurve>[];
  for (final edge in section.cut!.edges) {
    switch (edge) {
      case CutChord():
        final seen = clipSegmentToBox(edge.start, edge.end, box.min, box.max);
        if (seen != null) {
          curves.add(InkCurve.through([lift(seen.$1), lift(seen.$2)]));
        }
      case CutArc():
        curves.addAll(
          _arcCurves(
            edge.pieces,
            lift,
            step: step,
            flatness: flatness,
            isOut: isOut,
            closed: section.isClosedCurve,
          ),
        );
    }
  }
  return curves;
}

/// A curved edge of a cut as curves given by parameter: runs of its
/// [pieces], each split until it is a [step] long, with what is
/// [isOut] of sight left out. A run that is the whole of a [closed]
/// edge closes.
List<InkCurve> _arcCurves(
  List<ConicPiece> pieces,
  InkPoint Function(Vec2) lift, {
  required double step,
  required double flatness,
  required bool closed,
  bool Function(ConicPiece piece)? isOut,
}) {
  final runs = <List<ConicPiece>>[[]];
  var whole = true;
  void walk(ConicPiece piece, int depth) {
    if (isOut != null && isOut(piece)) {
      whole = false;
      if (runs.last.isNotEmpty) {
        runs.add([]);
      }
    } else if (depth > 0 &&
        (piece.start.distanceTo(piece.end) > step || piece.rise > flatness)) {
      final (first, second) = piece.split();
      walk(first, depth - 1);
      walk(second, depth - 1);
    } else {
      runs.last.add(piece);
    }
  }

  for (final piece in pieces) {
    walk(piece, _maxSectionSplits);
  }
  return [
    for (final run in runs)
      if (run.isNotEmpty)
        InkCurve(run.length, closed: whole && closed, (u) {
          final x = u * run.length;
          final i = x.floor().clamp(0, run.length - 1);
          return lift(run[i].pointAt((x - i).clamp(0.0, 1.0)));
        }),
  ];
}

/// The length on the screen of the chain through [points].
double _screenLength(CanvasViewport camera, List<Vec3> points) {
  var length = 0.0;
  for (var i = 0; i + 1 < points.length; i++) {
    length +=
        (camera.spaceToScreen(points[i + 1]) - camera.spaceToScreen(points[i]))
            .distance;
  }
  return length;
}

/// Enough to take a piece of any size on screen down to a step.
const int _maxSectionSplits = 40;

int _stepsFor(double lengthPx) =>
    (lengthPx / inkCurveStepPx).ceil().clamp(8, 4096);
