import 'dart:ui';

import '../../domain/construction/geo_object.dart';
import '../../domain/construction/objects/round_section.dart';
import '../../domain/construction/objects/segment.dart';
import '../../domain/math/vec2.dart';
import '../../domain/projective/conic_matrix.dart';
import '../../domain/projective/conic_shape.dart';
import 'canvas_hit_tester.dart';
import 'canvas_viewport.dart';
import 'screen_figure.dart';

/// Hit testing for the space view, in screen pixels (intent 004,
/// milestone 2).
///
/// `CanvasHitTester` measures in world units on the base plane, which is
/// the right question while the view is the plan: a world disc is a
/// screen disc. Turn the camera and it is not — the disc is an ellipse,
/// and an object off the plane has no world point under the pointer at
/// all. So here each object is turned into its screen ink
/// ([screenInkOf]) and the pointer is measured against that.
///
/// The order is the planar tester's, with depth added: kind priority
/// first (a point beats a curve beats a line beats a polygon), then
/// distance, then the latest inserted. Between two objects of one
/// priority whose distances are within [depthBand] pixels of each
/// other, the one nearer the viewer wins — two edges that cross on
/// screen are not usefully ranked by a pixel of pointer placement.
class SpaceHitTester {
  const SpaceHitTester();

  /// The width of a distance band inside which depth decides.
  static const double depthBand = 4;

  /// Every object within [thresholdPx] of [pointer], best first.
  List<GeoObject> hitTestAll(
    Iterable<GeoObject> objects,
    CanvasViewport viewport,
    Size canvasSize,
    Offset pointer,
    double thresholdPx, {
    bool includeHidden = false,
  }) {
    final candidates =
        <
          ({
            GeoObject object,
            int priority,
            double distance,
            double depth,
            int index,
          })
        >[];
    var index = 0;
    for (final object in objects) {
      index++;
      if ((!object.attributes.visible && !includeHidden) ||
          !object.isDefined ||
          object.isInternal) {
        continue;
      }
      final nearest = screenInkOf(
        objects,
        viewport,
        canvasSize,
        object,
      ).nearest(pointer, viewport.forObject(object).sheetDepthAt(pointer));
      if (nearest.distance > thresholdPx) {
        continue;
      }
      candidates.add((
        object: object,
        priority: switch (object) {
          GeoPoint() => 0,
          // A section tapped on a straight edge only is a region there,
          // so that the edge's own segment, a line, can be taken
          // (intent 020).
          RoundSection()
              when _offCurvedEdges(object, viewport, pointer, thresholdPx) =>
            5,
          GeoCircle() => 1,
          GeoLine() => 2,
          GeoLocus() => 2,
          GeoAngle() => 3,
          GeoMeasurement() || GeoText() => 4,
          GeoPolygon() => 5,
          // Lowest: a plane's patch hits everywhere inside it, so
          // anything drawn in or in front of it must win the tap.
          // A solid's faces are regions too, and rank with planes: the
          // nearer under the pointer wins.
          GeoPlane() || GeoSolid() => 6,
        },
        distance: nearest.distance,
        depth: nearest.depth,
        index: index,
      ));
    }
    candidates.sort((a, b) {
      if (a.priority != b.priority) {
        return a.priority.compareTo(b.priority);
      }
      final bandA = (a.distance / depthBand).floor();
      final bandB = (b.distance / depthBand).floor();
      if (bandA != bandB) {
        return bandA.compareTo(bandB);
      }
      if ((a.depth - b.depth).abs() > _depthTie) {
        return b.depth.compareTo(a.depth); // nearer the viewer first
      }
      if (a.distance != b.distance) {
        return a.distance.compareTo(b.distance);
      }
      return b.index.compareTo(a.index); // exact tie: latest inserted first
    });
    return [for (final c in candidates) c.object];
  }

  /// Whether [pointer] is farther than [thresholdPx] from every curved
  /// edge of [section] as [camera] shows it.
  static bool _offCurvedEdges(
    RoundSection section,
    CanvasViewport camera,
    Offset pointer,
    double thresholdPx,
  ) {
    final cut = section.cut;
    if (cut == null) {
      return false;
    }
    final sheet = camera.forObject(section);
    final flatness = sheet.screenToWorldLength(0.25);
    for (final arc in cut.arcs) {
      final points = [
        for (final p in arc.polyline(flatness)) sheet.worldToScreen(p),
      ];
      for (var i = 0; i + 1 < points.length; i++) {
        final a = points[i];
        final along = points[i + 1] - a;
        final length2 = along.distanceSquared;
        final t = length2 == 0
            ? 0.0
            : (((pointer - a).dx * along.dx + (pointer - a).dy * along.dy) /
                      length2)
                  .clamp(0.0, 1.0);
        if ((a + along * t - pointer).distance <= thresholdPx) {
          return false;
        }
      }
    }
    return true;
  }

  /// The best hit, or null.
  GeoObject? hitTest(
    Iterable<GeoObject> objects,
    CanvasViewport viewport,
    Size canvasSize,
    Offset pointer,
    double thresholdPx, {
    bool includeHidden = false,
  }) => hitTestAll(
    objects,
    viewport,
    canvasSize,
    pointer,
    thresholdPx,
    includeHidden: includeHidden,
  ).firstOrNull;

  /// The visible, defined objects of which everything drawn is inside
  /// the screen rectangle [box], edges included (intent 018).
  ///
  /// The screen sibling of `CanvasHitTester.objectsContainedIn`, for any
  /// camera and for objects of space: a solid by its outline, a plane by
  /// its patch, a curve as the screen shows it. An angle counts by its
  /// vertex and a text by the place it hangs from, as there, and what
  /// runs off to infinity is never inside. With the camera looking
  /// straight down, an object on the base plane is asked of the planar
  /// test itself, so the answer in plan is the one it always was.
  List<GeoObject> objectsWithin(
    Iterable<GeoObject> objects,
    CanvasViewport viewport,
    Size canvasSize,
    Rect box,
  ) => [
    for (final object in objects)
      if (object.attributes.visible &&
          object.isDefined &&
          !object.isInternal &&
          _within(objects, viewport, canvasSize, object, box))
        object,
  ];

  bool _within(
    Iterable<GeoObject> objects,
    CanvasViewport camera,
    Size canvasSize,
    GeoObject object,
    Rect box,
  ) {
    // Not `Rect.contains`, which leaves out the right and bottom edges.
    bool inside(Offset p) =>
        p.dx >= box.left &&
        p.dx <= box.right &&
        p.dy >= box.top &&
        p.dy <= box.bottom;
    if (!camera.isTilted && object.sheet.isBase && !drawnInSpace(object)) {
      return const CanvasHitTester()
          .objectsContainedIn(
            [object],
            (p) => inside(camera.worldToScreen(p)),
            cardinalAngle: -camera.state.rotation,
          )
          .isNotEmpty;
    }
    final viewport = camera.forObject(object);
    bool all(Iterable<Offset> points) =>
        points.isNotEmpty && points.every(inside);
    switch (object) {
      case GeoLine() when object is! Segment:
        return false;
      case GeoAngle(:final angle):
        final vertex = object.spaceAngle?.vertex;
        return inside(
          angle != null
              ? viewport.worldToScreen(angle.vertex)
              : camera.spaceToScreen(vertex!),
        );
      case GeoMeasurement(:final anchor):
        return inside(
          anchor != null
              ? viewport.worldToScreen(anchor)
              : camera.spaceToScreen(object.spaceAnchor!),
        );
      case GeoText(:final anchor):
        return inside(viewport.worldToScreen(anchor));
      // Every sample: the ink of a locus is thinned out.
      case GeoLocus(:final samples?):
        return all(samples.whereType<Vec2>().map(viewport.worldToScreen));
      // A conic's ink is cut to the canvas, and part of a curve inside
      // the box is not the curve. Only an ellipse has an end to it.
      case GeoCircle(circle: null, worldConic: final conic?)
          when object is! RoundSection:
        return all(_wholeEllipse(conic, viewport));
      default:
        final ink = screenInkOf(objects, camera, canvasSize, object);
        return all([
          ?ink.dot,
          for (final (a, b) in ink.segments) ...[a, b],
          ...?ink.fill,
          for (final piece in ink.moreFills) ...piece,
          for (final face in ink.faces) ...face.loop,
        ]);
    }
  }

  /// The points of the ellipse [conic] as [viewport] shows it, all the
  /// way round; none for a conic that is no ellipse.
  static List<Offset> _wholeEllipse(
    ConicMatrix conic,
    CanvasViewport viewport,
  ) {
    final shape = ConicShape.of(conic);
    final x = shape.extentAlong(1, 0);
    final y = shape.extentAlong(0, 1);
    if (x == null || y == null) {
      return const [];
    }
    final slack = 1e-6 * (x.max - x.min + y.max - y.min);
    return [
      for (final stroke in shape.polylines(
        min: Vec2(x.min - slack, y.min - slack),
        max: Vec2(x.max + slack, y.max + slack),
        flatness: viewport.screenToWorldLength(_boxFlatness),
      ))
        for (final point in stroke.points) viewport.worldToScreen(point),
    ];
  }

  /// How far, in pixels, the points of an ellipse asked whole may be
  /// from it.
  static const double _boxFlatness = 0.25;

  /// Depths closer than this are one depth: objects on one sheet differ
  /// only by rounding.
  static const double _depthTie = 1e-9;
}
