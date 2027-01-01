import '../construction/geo_object.dart';
import '../construction/objects/cone.dart';
import '../construction/objects/cylinder.dart';
import '../construction/objects/free_point.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/intersection_point.dart';
import '../construction/objects/point_on_object.dart';
import '../construction/objects/point_on_side.dart';
import '../construction/objects/point_on_sphere.dart';
import '../construction/objects/section_corner.dart';
import '../math/grid_snap.dart';
import '../math/round_shape.dart';
import '../math/vec2.dart';
import '../projective/absolute.dart';
import '../projective/space/side_parameter.dart';
import 'tool.dart';

/// The point a tool should use for one tap: an existing point to reuse
/// (`isNew: false`), or a newly built point not yet in any construction.
typedef ResolvedPoint = ({GeoPoint point, bool isNew});

/// Turns a hit-tested tap into the point every point-collecting tool
/// agrees on — the single resolution ladder shared by `PointTool` and
/// `MultiPointTool.collectVertex` (DECISIONS, Phase 20):
///
/// 1. The topmost hit is a point → reuse it. The hit tester ranks any
///    in-threshold point above every curve, so this also dedups taps on
///    an existing intersection or glued point. [newId] is not called.
/// 2. Two of the in-threshold curves have an intersection branch within
///    [ToolInput.snapThreshold] of the tap → a new [IntersectionPoint]
///    at the nearest such branch. Pairs are tried in rank order and a
///    strictly closer branch is required to displace the running best,
///    so ties go to the better-ranked pair.
/// 3. At least one curve's glued position stays within
///    [ToolInput.snapThreshold] of the tap → a new [PointOnObject] glued
///    to the ranked-best such curve ([ToolInput.hits] order) — this also
///    catches parallel/coincident curves and crossings out of reach. The
///    projection check matters for curves whose hit target is wider than
///    their analytic carrier: a `Sector` is hit on its straight radius
///    edges too, but a glue there would teleport the point out to the
///    carrier arc, so those taps fall through instead.
/// 4. Otherwise → a new [FreePoint] at the tap position, quantized to
///    the grid while [ToolInput.gridSnapStep] > 0 (Phase 45) — grid
///    rounding is deliberately the *last* rung, so reusing an existing
///    point or snapping to a curve/crossing always wins over the grid.
///
/// A `snapThreshold` of 0 (the `ToolInput` default) disables rung 2 and
/// rung 3's projection check, so inputs built without the extra hit data
/// degrade to the old behavior (glue to the ranked-best curve, always).
/// [resolvePoint], or null when the tap names no point of the active
/// plane (`ToolInput.placed` is false) and nothing under it can stand
/// in: the answer every tool that collects points asks for.
///
/// Such a tap can still take an existing point, and a point of a line
/// drawn from its space value, which is read off the screen. Every
/// other rung of the ladder starts from where the tap fell in the plane,
/// and there is no such place.
///
/// With [onSurfaces], a tap on a sphere makes a point of the sphere
/// (intent 022), and one on the side of a cone or a cylinder a point of
/// the side (intent 030): see [resolvePoint].
ResolvedPoint? tryResolvePoint(
  ToolInput input,
  String Function() newId, {
  bool onSurfaces = false,
}) {
  if (input.placed) {
    return resolvePoint(input, newId, onSurfaces: onSurfaces);
  }
  final hit = input.hit;
  if (hit is GeoPoint) {
    return (point: hit, isNew: _isOfferedCorner(hit, input));
  }
  for (final object in input.hits) {
    final onSide = _onLineOfAnotherSheet(object, input, newId);
    if (onSide != null) {
      return (point: onSide, isNew: true);
    }
    if (object is GeoLine && object.line == null && object.hasSpaceExtent) {
      final parameter = input.spaceParameterOn?.call(object);
      if (parameter != null) {
        return (
          point: PointOnObject.onSpaceLine(
            id: newId(),
            curve: object,
            parameter: parameter,
          ),
          isNew: true,
        );
      }
    }
  }
  if (onSurfaces) {
    final onSphere = pointOnSurfaceUnder(input, newId);
    if (onSphere != null) {
      return (point: onSphere, isNew: true);
    }
  }
  return null;
}

/// The ladder of [tryResolvePoint] for a tap that names a point of the
/// active plane.
///
/// With [onSurfaces] there is one more rung, after a curve within reach
/// and before the free point: a sphere, or the side of a cone or a
/// cylinder, under the tap, whose surface is nearer the viewer there
/// than the active plane is, takes the point as a [PointOnSphere]
/// (intent 022) or a [PointOnSide] (intent 030).
ResolvedPoint resolvePoint(
  ToolInput input,
  String Function() newId, {
  bool onSurfaces = false,
}) {
  final hit = input.hit;
  if (hit is GeoPoint) {
    return (point: hit, isNew: _isOfferedCorner(hit, input));
  }
  final curves = [
    for (final object in input.hits)
      if (object is GeoLine || object is GeoCircle) object,
  ];
  var bestDistance = input.snapThreshold;
  (GeoObject, GeoObject, int)? bestPair;
  for (var i = 0; i < curves.length; i++) {
    for (var j = i + 1; j < curves.length; j++) {
      // A meet is of two curves of the tap's own sheet.
      if (_isOfAnotherSheet(curves[i], input) ||
          _isOfAnotherSheet(curves[j], input)) {
        continue;
      }
      final branch = nearestIntersectionBranch(
        curves[i],
        curves[j],
        input.position,
        absolute: input.absolute,
      );
      if (branch != null && branch.distance < bestDistance) {
        bestDistance = branch.distance;
        bestPair = (curves[i], curves[j], branch.index);
      }
    }
  }
  if (bestPair case (final curve1, final curve2, final index)) {
    return (
      point: IntersectionPoint(
        curve1: curve1,
        curve2: curve2,
        branchIndex: index,
        id: newId(),
        absolute: input.absolute,
      ),
      isNew: true,
    );
  }
  for (final curve in curves) {
    if (_isOfAnotherSheet(curve, input)) {
      final onSide = _onLineOfAnotherSheet(curve, input, newId);
      if (onSide != null) {
        return (point: onSide, isNew: true);
      }
      continue;
    }
    // A line drawn from its space value has no chart to project the tap
    // onto: the canvas reads the parameter off its screen image (intent
    // 004, milestone 3). It was hit, so it is within reach by the hit
    // test's own measure.
    if (curve is GeoLine && curve.line == null) {
      final parameter = curve.hasSpaceExtent
          ? input.spaceParameterOn?.call(curve)
          : null;
      if (parameter == null) {
        continue;
      }
      return (
        point: PointOnObject.onSpaceLine(
          id: newId(),
          curve: curve,
          parameter: parameter,
        ),
        isNew: true,
      );
    }
    // A section with straight edges only: nothing of it takes a point.
    if (curve case GeoCircle(:final ownParameter?) when ownParameter.isEmpty) {
      continue;
    }
    final glued = PointOnObject.near(
      id: 'glue-probe',
      curve: curve,
      position: input.position,
    );
    if (input.snapThreshold > 0 &&
        glued.position!.distanceTo(input.position) > input.snapThreshold) {
      continue;
    }
    return (
      point: PointOnObject(
        id: newId(),
        curve: curve,
        parameter: glued.parameter,
      ),
      isNew: true,
    );
  }
  if (onSurfaces) {
    final onSphere = pointOnSurfaceUnder(input, newId);
    if (onSphere != null) {
      return (point: onSphere, isNew: true);
    }
  }
  return (
    point: input.freePoint(
      id: newId(),
      position: snapToGrid(input.position, input.gridSnapStep),
    ),
    isNew: true,
  );
}

/// A point glued to the first surface under the tap that can hold one,
/// where the tap is on it, on the part that faces the viewer; null when
/// the tap is on none. A sphere holds a point anywhere (intent 022), a
/// cone or a cylinder on its side and not on a flat end (intent 030).
///
/// A surface that stands behind the ground of the active plane, as the
/// viewer sees it, is not what was tapped: the user is working in a
/// plane in front of it, a face of a cube with a sphere inside, and the
/// tap is the plane's. Where the tap names no point of the plane, or the
/// input does not say which way the viewer looks, the surface has it.
///
/// The side of a cone or a cylinder is told from its ends by the view
/// ([DiscSolidShape.sideFacing]), so an input that does not say which
/// way the viewer looks puts no point on one.
GeoPoint? pointOnSurfaceUnder(ToolInput input, String Function() newId) {
  for (final object in input.hits) {
    if (!hostsSurfacePoints(object)) {
      continue;
    }
    final at = input.surfacePointOn?.call(object as GeoSolid);
    if (at == null) {
      continue;
    }
    final view = input.viewDirection;
    final ground = input.placed ? input.spacePointOn?.call(input.plane) : null;
    if (view != null && ground != null && (at - ground).dot(view) > 0) {
      continue;
    }
    if (object is GeoSphere) {
      final parameter = PointOnSphere.parameterNear(object, at);
      if (parameter != null) {
        return PointOnSphere(id: newId(), sphere: object, parameter: parameter);
      }
    } else if (object is GeoRoundSolid) {
      final side = switch (object.shape) {
        final DiscSolidShape shape when view != null => shape.sideFacing(
          at,
          view * -1.0,
        ),
        _ => null,
      };
      if (side != null) {
        return PointOnSide(
          id: newId(),
          solid: object,
          parameter: SideParameter.normalized(side.angle, side.along),
        );
      }
    }
  }
  return null;
}

/// Whether [object] is a surface a tap can put a point on
/// ([pointOnSurfaceUnder]): a sphere, a cone or a cylinder. Not a part
/// one was cut into.
bool hostsSurfacePoints(GeoObject object) =>
    object is GeoSphere || object is Cone || object is Cylinder;

/// What [resolveSpacePoint] made of a tap: the point, or with no point
/// the reason to give, or neither where there is nothing to say.
typedef SpacePoint = ({ResolvedPoint? resolved, ScopeRefusal? refusal});

/// The point a tool of space should use for a tap that is for its
/// point: the one function every such tool asks (intent 032), so that
/// none has a ladder or a depth test of its own.
///
/// An existing point is taken wherever it is. Otherwise the tap keeps
/// only what a point can be glued to from where it fell in the active
/// plane: a curve of that plane's sheet, a line of space, a line of
/// another sheet read off the screen, and a sphere or the side of a cone
/// or a cylinder, which takes the point when its surface is nearer the
/// viewer than the ground ([pointOnSurfaceUnder]). What is left goes to
/// [tryResolvePoint].
///
/// A tap on a solid, a plane's patch or a face over points of space that
/// found none of those is refused as [ScopeRefusal.wantsPoint]: a point
/// behind it is not what was meant. So is a tap on a flat end of a cone
/// or a cylinder, or on one that stands behind the ground. A sphere is
/// not refused for standing behind the ground. It is seen through there,
/// as by every tool that collects points.
SpacePoint resolveSpacePoint(ToolInput tap, String Function() newId) {
  if (tap.hit is GeoPoint) {
    return (resolved: tryResolvePoint(tap, newId), refusal: null);
  }
  final plane = tap.plane;
  final sheet = plane == null ? Sheet.base : Sheet.of(plane);
  bool gluable(GeoObject hit) => switch (hit) {
    GeoLine() =>
      (hit.sheet == sheet && hit.projLine != null) ||
          (hit.line == null && hit.hasSpaceExtent) ||
          (hit.line != null && hit.sheet != sheet),
    GeoCircle() => hit.sheet == sheet,
    _ => false,
  };
  final usable = [
    for (final hit in tap.hits)
      if (hit is GeoPoint || hostsSurfacePoints(hit) || gluable(hit)) hit,
  ];
  final input = tap.withHits(usable);
  if (usable.every(hostsSurfacePoints) &&
      tap.hits.any(_isSolidGround) &&
      pointOnSurfaceUnder(input, () => 'sphere-probe') == null) {
    return (resolved: null, refusal: ScopeRefusal.wantsPoint);
  }
  return (
    resolved: tryResolvePoint(input, newId, onSurfaces: true),
    refusal: null,
  );
}

/// What a planar tool sees through and a tap for a point must not: a
/// solid that is no sphere, a plane's patch, a region over points of
/// space.
bool _isSolidGround(GeoObject hit) =>
    (hit is GeoSolid && hit is! GeoSphere) ||
    hit is GeoPlane ||
    (hit is GeoPolygon && hit.polygonLoops.isEmpty);

/// Whether [curve] has its planar value in a sheet other than the one
/// the tap was placed in. `PlaneScope` lets one line such through to the
/// Point tool, a straight side of a section (intent 020), and hands a
/// tool of space everything. A circle of another sheet takes no point
/// from a tap: its place would be read from the active plane's
/// coordinates, which mean nothing in the circle's (intent 032).
bool _isOfAnotherSheet(GeoObject curve, ToolInput input) {
  final plane = input.plane;
  final drawnInASheet = switch (curve) {
    GeoLine() => curve.line != null,
    GeoCircle() => true,
    _ => false,
  };
  return drawnInASheet &&
      curve.sheet != (plane == null ? Sheet.base : Sheet.of(plane));
}

/// A point glued to [curve], a line of another sheet than the tap's,
/// where the tap is on its screen image; null when [curve] is not one
/// or the screen does not say where.
///
/// [ToolInput.position] is in the active plane's coordinates and means
/// nothing in the line's. The place along the line is read off the
/// screen, as for a line of space, and taken into the line's own sheet.
PointOnObject? _onLineOfAnotherSheet(
  GeoObject curve,
  ToolInput input,
  String Function() newId,
) {
  if (curve is! GeoLine || !_isOfAnotherSheet(curve, input)) {
    return null;
  }
  final along = curve.spaceParameterFrame;
  final frame = curve.sheetFrame;
  final parameter = input.spaceParameterOn?.call(curve);
  if (along == null || frame == null || parameter == null) {
    return null;
  }
  return PointOnObject.near(
    id: newId(),
    curve: curve,
    position: frame.pull(along.origin + along.direction * parameter),
  );
}

/// Whether [point] is a corner of a section that the tap offered and the
/// construction does not have yet (intent 020, `PlaneScope`): it is on
/// top like a point that exists, and is new like one the tap made.
bool _isOfferedCorner(GeoPoint point, ToolInput input) =>
    point is SectionCorner &&
    !input.objects.any((object) => identical(object, point));

/// The intersection branch of `curve1 ∩ curve2` nearest [tap], or null
/// when no branch is currently real and drawable (a real miss, a parent
/// undefined).
///
/// Re-pointed at the projective candidates (Phase 110): the index is the
/// canonical-order position in [intersectionCandidates] — exactly what
/// `IntersectionPoint.branchIndex` addresses — and only real finite
/// candidates take part. A tie (tangency doubles its point) resolves to
/// the lower index.
///
/// [absolute] must be the *document's*, because the candidate list it
/// indexes into is filtered against it (Phase 125): a caller left on the
/// default would index a different list from the one the construction
/// stores. Its callers in `lib/domain/tools/` take it from
/// [ToolInput.absolute], which the canvas fills from
/// `Construction.kernel` (Phase 126) — that threading is what let the
/// codec stop refusing non-Euclidean documents, and it has to stay ahead
/// of anything that widens where those documents come from.
({int index, double distance})? nearestIntersectionBranch(
  GeoObject curve1,
  GeoObject curve2,
  Vec2 tap, {
  Absolute absolute = Absolute.euclidean,
}) {
  final candidates = intersectionCandidates(curve1, curve2, absolute: absolute);
  int? bestIndex;
  var bestDistance = double.infinity;
  for (var i = 0; i < candidates.length; i++) {
    // The candidates are the kernel's and the tap is the world's.
    final p = curve1.worldPoint(candidates[i]);
    if (p == null) {
      continue;
    }
    final d = p.distanceTo(tap);
    if (d < bestDistance) {
      bestDistance = d;
      bestIndex = i;
    }
  }
  if (bestIndex == null) {
    return null;
  }
  return (index: bestIndex, distance: bestDistance);
}
