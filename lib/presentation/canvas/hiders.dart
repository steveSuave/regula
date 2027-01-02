import 'dart:math' as math;
import 'dart:ui';

import '../../domain/construction/geo_object.dart';
import '../../domain/construction/objects/point_on_side.dart';
import '../../domain/construction/objects/point_on_sphere.dart';
import '../../domain/math/round_shape.dart';
import '../../domain/math/vec3.dart';
import 'canvas_viewport.dart';
import 'hidden_line.dart';
import 'large_radius_arc.dart';
import 'round_outline.dart';
import 'screen_figure.dart';

/// What hides ink under one camera: [all] of it; by a round solid's id
/// its [own] hider, which its outline is not tested against; and the
/// [margin] by which ink must be behind one to count.
typedef Hiders = ({List<Hider> all, Map<String, Hider> own, double margin});

const Hiders noHiders = (all: [], own: {}, margin: 0);

/// What hides: every face of every visible polyhedron, as the screen
/// sees it, and every visible round solid whole; and the margin that
/// keeps each from hiding what lies in it (intent 004, milestones 3
/// and 5). DECISIONS §"Hidden ink is asked of the occluder".
///
/// None when the camera looks straight down. There a solid's lower
/// edges lie exactly under its upper ones on screen, on the outline of
/// the face that would hide them, where inside and outside are a coin
/// toss; and a figure seen in plan is the planar figure, which is
/// drawn as it always was. A solid that is not visible hides nothing,
/// even while hidden objects are being shown: making a solid invisible
/// is how the user asks for the wireframe.
Hiders hidersOf(
  Iterable<GeoObject> objects,
  CanvasViewport viewport,
  Size size,
) {
  if (!viewport.isTilted) {
    return noHiders;
  }
  final hiders = <Hider>[];
  final own = <String, Hider>{};
  var near = double.negativeInfinity;
  var far = double.infinity;
  // What a sphere too large for the canvas adds: see below.
  var large = 0.0;
  void span(double depth) {
    near = math.max(near, depth);
    far = math.min(far, depth);
  }

  for (final object in objects) {
    if (object is! GeoSolid ||
        !object.isDefined ||
        !object.attributes.visible) {
      continue;
    }
    if (object is GeoPolyhedron) {
      hiders.addAll(
        screenInkOf(objects, viewport, size, object).faces.map(FaceHider.new),
      );
      object.spaceVertices!.map(viewport.depthOf).forEach(span);
    } else if (object is GeoRoundSolid) {
      // A round solid hides as one thing, not face by face: ink on
      // its far side is hidden by the whole of it. Ink inside it is
      // not hidden by it (intent 034).
      switch (object.shape) {
        case null:
          break;
        case final SphereShape shape:
          final outline = sphereOutline(viewport, shape);
          final hider = SphereHider(
            centre: outline.centre,
            radius: outline.radius,
            depth: outline.depth,
            scale: viewport.state.scale,
          );
          hiders.add(hider);
          own[object.id] = hider;
          if (outline.radius > largeRadiusThreshold) {
            // The margin is for rounding, at the scale of what is
            // looked at. A sphere through four points nearly in one
            // plane is a million times that, and its own depth would
            // give a margin that shows every hidden edge of a cube
            // beside it. It counts as deep as the canvas is wide.
            large = viewport.screenToWorldLength(
              size.bottomRight(Offset.zero).distance,
            );
            break;
          }
          span(outline.depth + shape.radius);
          span(outline.depth - shape.radius);
        case final DiscSolidShape shape:
          // A flat one hides nothing, as a flat pyramid hides
          // nothing: it has no inside.
          if (shape.height == 0) {
            break;
          }
          final hider = RoundHider(
            viewport,
            shape,
            discSolidRegion(viewport, shape),
          );
          hiders.add(hider);
          own[object.id] = hider;
          rimPoints(shape, samples: 8).map(viewport.depthOf).forEach(span);
          if (shape is CylinderShape) {
            rimPoints(
              shape,
              far: true,
              samples: 8,
            ).map(viewport.depthOf).forEach(span);
          } else {
            span(viewport.depthOf(shape.far));
          }
        case final CutRoundShape shape:
          // A part of a convex solid is convex, and hides as one.
          final picture = roundPartPicture(viewport, shape);
          if (picture.region.length < 3) {
            break;
          }
          // It is not its own (`own`): a whole solid strokes only its
          // outline, which nothing of itself is in front of, but a part
          // strokes its rims and its cut too, and hides the far side
          // of each as a cone hides the far side of its base circle.
          hiders.add(RoundHider(viewport, shape, picture.region));
          roundPartExtents(shape).map(viewport.depthOf).forEach(span);
      }
    }
  }
  if (hiders.isEmpty) {
    return noHiders;
  }
  return (
    all: hiders,
    own: own,
    margin: hiddenDepthMargin * math.max(near - far, large) + hiddenDepthFloor,
  );
}

/// How strongly a point on the far side of its sphere, or on the part of
/// a cone's or a cylinder's side that faces away, is painted, dot and
/// name (intents 022 and 030); and any point behind a solid (intent
/// 034).
const double farSideAlpha = 0.4;

/// Whether [object] is a point with a solid in front of it as [viewport]
/// stands: the one answer the painter draws a point faint by and the
/// canvas rings a tapped point by (intent 034). DECISIONS §"Hidden ink
/// is asked of the occluder".
///
/// It is the hiders' answer, so a point is behind a solid exactly where
/// an edge through it would be dashed: behind a face, inside a
/// polyhedron, on the far surface of a round solid or behind it, and
/// not inside a round solid. A point glued to a surface is asked about
/// that surface by [isOnFarSideOfItsSurface], whose answer has no
/// margin to flicker in on the outline, and its host's hider is left
/// out of the rest.
bool isPointBehindSolid(
  GeoObject object,
  Hiders hiders,
  CanvasViewport viewport,
) {
  if (object is! GeoPoint) {
    return false;
  }
  if (isOnFarSideOfItsSurface(object, viewport.towardsViewer)) {
    return true;
  }
  final at = object.spacePosition;
  if (at == null || hiders.all.isEmpty) {
    return false;
  }
  final host = switch (object) {
    PointOnSphere() => hiders.own[object.sphere.id],
    PointOnSide() => hiders.own[object.solid.id],
    _ => null,
  };
  final seenAt = viewport.spaceToScreen(at);
  final depth = viewport.depthOf(at);
  for (final hider in hiders.all) {
    final box = hider.bounds;
    if (!identical(hider, host) &&
        seenAt.dx >= box.left &&
        seenAt.dx <= box.right &&
        seenAt.dy >= box.top &&
        seenAt.dy <= box.bottom &&
        hider.hides(seenAt, depth, hiders.margin)) {
      return true;
    }
  }
  return false;
}

/// Whether [object] is a point glued to a sphere and on the side of it
/// away from the viewer, [towardsViewer] being the unit direction of
/// space towards them (intent 022).
///
/// Asked of the point's own direction from the centre, with no depth
/// margin: on the outline the answer changes and the point does not
/// move. A sphere that is not shown has no front for the point to be
/// behind.
///
/// So is a point glued to the side of a cone or a cylinder (intent 030),
/// asked of the side's outward normal along the point's line of it: at a
/// cone's apex that is the line of the stored angle.
bool isOnFarSideOfItsSurface(GeoObject object, Vec3 towardsViewer) {
  if (object is PointOnSide) {
    final shape = object.shape;
    return object.solid.attributes.visible &&
        shape != null &&
        object.spacePosition != null &&
        shape.sideNormal(object.parameter.angle).dot(towardsViewer) < 0;
  }
  if (object is! PointOnSphere || !object.sphere.attributes.visible) {
    return false;
  }
  final centre = object.sphere.sphere3?.centre;
  final at = object.spacePosition;
  return centre != null && at != null && (at - centre).dot(towardsViewer) < 0;
}
