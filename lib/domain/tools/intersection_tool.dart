import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/incidence.dart';
import '../construction/object_attributes.dart';
import '../construction/objects/chart_line.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/intersection_point.dart';
import '../construction/objects/line_plane_intersection_point.dart';
import '../construction/objects/line_solid_intersection_point.dart';
import '../construction/objects/line_sphere_intersection_point.dart';
import '../construction/objects/plane_intersection_line.dart';
import '../construction/objects/round_part.dart';
import '../construction/objects/sphere_meet_circle.dart';
import '../construction/objects/sphere_meet_plane.dart';
import '../construction/space_incidence.dart';
import '../math/round_shape.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import '../projective/absolute.dart';
import '../projective/space/plane_frame.dart';
import 'plane_scope.dart';
import 'point_coincidence.dart';
import 'point_resolution.dart';
import 'solid_cut.dart';
import 'tool.dart';

/// Collects two distinct curves (lines and/or circles; segments, rays,
/// arcs and sectors count through their carriers), then creates the
/// [IntersectionPoint] branch nearest the second tap.
///
/// Branch picking rides the shared [nearestIntersectionBranch] helper.
/// Curves that don't currently intersect still commit (branch 0): the
/// point starts undefined and appears when the curves are dragged
/// together, like every other derived object.
///
/// A visible existing point on *both* curves at the chosen branch
/// already is their intersection — the crossing point of two segments
/// when one curve is their angle bisector, a shared endpoint, the same
/// pair intersected twice — so the tap is refused instead of stacking a
/// duplicate on it, like the transform tool's duplicate image (Phase
/// 40); the collected curve stays armed. "Already on this branch" is an
/// [IntersectionPoint] on the same pair whose branch is this one —
/// whichever way round either was tapped, since the pair is stored
/// canonically — or any point [structurallyIncident] on both curves whose
/// position classifies to it. A multi-branch pair dedups per branch: an existing point on
/// another branch doesn't block this one. A point occupying the crossing
/// by *theorem* rather than by incident parents (a centroid at the third
/// median's crossing) is caught by the numeric identity probe
/// ([coincidentExistingPoint]) and refused the same way.
///
/// Like `AngleTool`'s two-line mode, nothing is created on other taps:
/// both inputs must
/// be existing curves, so empty-canvas, point and angle taps are ignored.
/// The first collected curve is haloed via [previewObjectIds].
class IntersectionTool implements ToolInputPreview, ScopedTool {
  IntersectionTool({required this.newId});

  /// Produces a fresh unique object id per call (see `PointTool.newId`).
  final String Function() newId;

  /// It finds the plane two curves meet in by itself, and takes planes:
  /// it is handed whatever is tapped.
  @override
  ToolScope get scope => ToolScope.space;

  /// A [GeoLine], [GeoCircle], [GeoPlane] or [GeoRoundSolid] (enforced in
  /// [onInput]).
  GeoObject? _first;

  @override
  bool get hasPartialInput => _first != null;

  @override
  List<Vec2> get previewPositions => const [];

  @override
  List<String> get previewObjectIds => [?_first?.id];

  @override
  ToolResult onInput(ToolInput input) {
    final hit = input.hit;
    // The null check is load-bearing: flow analysis won't promote
    // `GeoObject?` through the union of negative type tests alone.
    if (hit == null ||
        (hit is! GeoLine &&
            hit is! GeoCircle &&
            hit is! GeoPlane &&
            hit is! GeoRoundSolid)) {
      return const ToolIgnored();
    }
    // A part of a round solid is met by nothing yet (intent 021).
    if (hit is RoundPart) {
      return const ToolIgnored(ScopeRefusal.notUsable);
    }
    final first = _first;
    if (first == null) {
      _first = hit;
      return const ToolAccepted();
    }
    if (identical(first, hit)) {
      return const ToolIgnored();
    }
    if (first is GeoSphere && hit is GeoSphere) {
      return _spheresMeet(input, first, hit);
    }
    // A round solid meets a line in two points and a plane in what the
    // Section tool builds (intent 004, milestone 5, and intent 015).
    if (first is GeoRoundSolid || hit is GeoRoundSolid) {
      final meet = switch ((first, hit)) {
        (final GeoLine l, final GeoRoundSolid s) ||
        (final GeoRoundSolid s, final GeoLine l) => _lineSolidMeet(input, l, s),
        (final GeoPlane p, final GeoRoundSolid s) ||
        (
          final GeoRoundSolid s,
          final GeoPlane p,
        ) => newSolidCut(newId, input.objects, p, s),
        // A circle and a sphere meet in two points of the circle's
        // plane. Not offered yet.
        _ => null,
      };
      if (meet == null) {
        final offered =
            first is GeoLine ||
            first is GeoPlane ||
            hit is GeoLine ||
            hit is GeoPlane;
        return ToolIgnored(
          offered ? ScopeRefusal.alreadyThere : ScopeRefusal.cannotCombine,
        );
      }
      _first = null;
      return ToolCommitted(AddObjectCommand(meet));
    }
    // A plane meets a line in a point and a plane in a line (intent 004,
    // milestone 2). Those are single-valued, so there is no branch to
    // pick; the only refusal is an intersection that already exists.
    if (first is GeoPlane || hit is GeoPlane) {
      final meet = switch ((first, hit)) {
        (final GeoPlane a, final GeoPlane b) => PlaneIntersectionLine(
          id: newId(),
          plane1: a,
          plane2: b,
        ),
        (final GeoLine l, final GeoPlane p) ||
        (
          final GeoPlane p,
          final GeoLine l,
        ) => LinePlaneIntersectionPoint(id: newId(), line: l, plane: p),
        // A circle and a plane: the circle's own plane meets the other
        // in a line, and that line meets the circle. Not offered yet.
        _ => null,
      };
      if (meet == null) {
        return const ToolIgnored(ScopeRefusal.cannotCombine);
      }
      if (_existingMeet(input.objects, meet)) {
        return const ToolIgnored(ScopeRefusal.alreadyThere);
      }
      _first = null;
      return ToolCommitted(AddObjectCommand(meet));
    }
    // Two curves on different sheets, or with no sheet: they meet, if
    // at all, in a plane that holds both — and "holds" is by
    // construction, so two lines of space that are merely close have no
    // intersection here, which is what skew lines have. The active plane
    // is asked first. Each curve is then read in that plane through an
    // adapter, and from there on this is the planar tool.
    var curve1 = first;
    var curve2 = hit;
    final adapters = <GeoObject>[];
    // "Different sheets" includes a line that is on the sheet by
    // structure and off it for now: a base segment with one end lifted.
    bool inSpace(GeoObject curve) =>
        curve is GeoLine && curve.projLine == null && curve.spaceLine != null;
    if (!first.sheet.exists ||
        first.sheet != hit.sheet ||
        inSpace(first) ||
        inSpace(hit)) {
      final plane = planesHolding(input.objects, [
        first,
        hit,
      ], preferred: input.plane).firstOrNull;
      if (plane == null) {
        // Of a circle that would be saying too much: `liesIn` does not
        // know which planes hold one.
        return ToolIgnored(
          first is GeoLine && hit is GeoLine
              ? ScopeRefusal.noCommonPlane
              : ScopeRefusal.cannotCombine,
        );
      }
      GeoObject? read(GeoObject curve) {
        if (identical(curve.sheet.plane, plane) && !inSpace(curve)) {
          return curve;
        }
        if (curve is! GeoLine) {
          return null;
        }
        final existing = adapterOf(curve, plane, input.objects);
        if (existing != null) {
          return existing;
        }
        final adapter = ChartLine(id: newId(), source: curve, plane: plane);
        adapters.add(adapter);
        return adapter;
      }

      final read1 = read(first);
      final read2 = read(hit);
      if (read1 == null || read2 == null) {
        return const ToolIgnored(ScopeRefusal.cannotCombine);
      }
      curve1 = read1;
      curve2 = read2;
    }
    // The tap names a branch only in the coordinates it was read in: the
    // active plane's. In another plane a line pair has the one crossing
    // anyway.
    final sameChart =
        input.placed &&
        curve1.sheet ==
            (input.plane == null ? Sheet.base : Sheet.of(input.plane!));
    final index =
        (sameChart
            ? nearestIntersectionBranch(
                curve1,
                curve2,
                input.position,
                absolute: input.absolute,
              )?.index
            : null) ??
        0;
    // Built before the duplicate check, not after: the constructor puts
    // the pair in canonical order and renumbers the branch onto it, so
    // the candidate's own address is the one to compare against — the tap
    // order it came from is not comparable to anything.
    final candidate = IntersectionPoint(
      curve1: curve1,
      curve2: curve2,
      branchIndex: index,
      id: newId(),
      absolute: input.absolute,
    );
    if (_existingIntersection(input.objects, candidate, input.absolute)) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    // The structural check above misses points that sit on the crossing
    // by *theorem* rather than by incident parents — a centroid built as
    // two medians' intersection occupies the third median's crossings
    // too. The numeric identity probe catches those; same refusal.
    if (coincidentExistingPoint(
          input.objects,
          candidate,
          absolute: input.absolute,
        ) !=
        null) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    _first = null;
    return ToolCommitted(
      adapters.isEmpty
          ? AddObjectCommand(candidate)
          : MacroCommand([
              for (final adapter in adapters) AddObjectCommand(adapter),
              AddObjectCommand(candidate),
            ]),
    );
  }

  /// The circle two spheres meet in (intent 019), with the plane they
  /// share made beside it, hidden: the circle is its picture. The two
  /// are one pair in either order, and a plane left behind by a deleted
  /// circle is used again.
  ToolResult _spheresMeet(ToolInput input, GeoSphere a, GeoSphere b) {
    final shared = input.objects
        .whereType<SphereMeetPlane>()
        .where(
          (p) =>
              identical(p.sphere1, a) && identical(p.sphere2, b) ||
              identical(p.sphere1, b) && identical(p.sphere2, a),
        )
        .firstOrNull;
    if (shared != null &&
        input.objects.any(
          (o) => o is SphereMeetCircle && identical(o.plane, shared),
        )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    _first = null;
    if (shared != null) {
      return ToolCommitted(
        AddObjectCommand(SphereMeetCircle(id: newId(), plane: shared)),
      );
    }
    final plane = SphereMeetPlane(
      id: newId(),
      sphere1: a,
      sphere2: b,
      attributes: const ObjectAttributes(visible: false),
    );
    // The circle last: it is what the use was for, and what is said to
    // show nothing when the spheres are apart.
    return ToolCommitted(
      MacroCommand([
        AddObjectCommand(plane),
        AddObjectCommand(SphereMeetCircle(id: newId(), plane: plane)),
      ]),
    );
  }

  /// The meet of [line] with [solid] that the tap names and the
  /// construction does not hold yet: the one nearer the pointer along
  /// the line, else the other, else none.
  ///
  /// The pointer is read on the line where the canvas can say
  /// ([ToolInput.spaceParameterOn]); failing that, as the point of the
  /// active plane under it. A tap that names no point of the line takes
  /// the first meet that is missing.
  GeoPoint? _lineSolidMeet(ToolInput input, GeoLine line, GeoRoundSolid solid) {
    bool exists(int branch) => input.objects.any(
      (o) => switch (o) {
        LineSphereIntersectionPoint() =>
          identical(o.line, line) &&
              identical(o.sphere, solid) &&
              o.branch == branch,
        LineSolidIntersectionPoint() =>
          identical(o.line, line) &&
              identical(o.solid, solid) &&
              o.branch == branch,
        _ => false,
      },
    );
    var wanted = 0;
    final frame = line.spaceParameterFrame;
    final direction = frame?.direction.normalizedOrNull;
    final meets = frame == null || direction == null
        ? null
        : _meetsOf(solid, frame.origin, direction);
    if (meets != null) {
      var at = input.spaceParameterOn?.call(line);
      if (at == null && input.placed) {
        final ground = (input.plane?.frame ?? PlaneFrame.base).lift(
          input.position,
        );
        at = line.spaceParameterOf(ground);
      }
      if (at != null && (at - meets.$2).abs() < (at - meets.$1).abs()) {
        wanted = 1;
      }
    }
    if (exists(wanted)) {
      wanted = 1 - wanted;
      if (exists(wanted)) {
        return null;
      }
    }
    return solid is GeoSphere
        ? LineSphereIntersectionPoint(
            id: newId(),
            line: line,
            sphere: solid,
            branch: wanted,
          )
        : LineSolidIntersectionPoint(
            id: newId(),
            line: line,
            solid: solid,
            branch: wanted,
          );
  }

  /// Where the line meets [solid], as the points themselves read it.
  static (double, double)? _meetsOf(
    GeoRoundSolid solid,
    Vec3 origin,
    Vec3 direction,
  ) => solid is GeoSphere
      ? solid.sphere3?.meetLine(origin, direction)
      : switch (solid.shape) {
          final DiscSolidShape shape => shape.meetLine(origin, direction),
          _ => null,
        };

  /// Whether [objects] already holds the meet of the same two parents,
  /// in either order.
  bool _existingMeet(Iterable<GeoObject> objects, GeoObject meet) {
    final wanted = meet.parents;
    for (final object in objects) {
      if (object.runtimeType != meet.runtimeType) {
        continue;
      }
      final parents = object.parents;
      if (wanted.every((w) => parents.any((p) => identical(p, w)))) {
        return true;
      }
    }
    return false;
  }

  /// Whether a visible point in [objects] already occupies [candidate]'s
  /// branch of its curve pair (see the class doc).
  ///
  /// Two tests, because they cover different points. The **structural**
  /// one recognizes an [IntersectionPoint] already built on this pair at
  /// this branch: that *is* the same object by construction, so it dedups
  /// whether or not it currently has a position. The
  /// **positional** one classifies any other incident point by
  /// proximity, the same probe the tap itself uses — exact-position
  /// comparison would be an epsilon test against the same value computed
  /// along a different construction route.
  ///
  /// The structural test is what stops accumulation across a degeneracy
  /// (Phase 120c). Proximity can only speak for a point that has a
  /// position, so while the crossings are complex — mid-drag, or with
  /// the curves pulled apart — every tap on the pair looked unoccupied
  /// and stacked another point. The reported file had six on one conic
  /// pair, two *exact* duplicates among them (same parents, same branch —
  /// the same intersection object twice, which no later fix can separate
  /// because they are by construction the same point).
  ///
  /// It also spans **parent order**, for free: [candidate] holds its pair
  /// in canonical order whichever way round the two curves were tapped
  /// (Phase 120c), so a point built the other way round compares equal
  /// here. It did not always: the two orders number the same crossings
  /// differently, proximity papered over that while the crossing was
  /// real, and with it complex the reversed-order tap built a fresh
  /// duplicate — which is how the reported file came to hold points on
  /// *both* orderings of one conic pair.
  bool _existingIntersection(
    Iterable<GeoObject> objects,
    IntersectionPoint candidate,
    Absolute absolute,
  ) {
    final curve1 = candidate.curve1;
    final curve2 = candidate.curve2;
    for (final object in objects) {
      if (object is! GeoPoint || !object.attributes.visible) {
        continue;
      }
      if (object is IntersectionPoint &&
          identical(object.curve1, curve1) &&
          identical(object.curve2, curve2) &&
          object.branchIndex == candidate.branchIndex) {
        return true;
      }
      if (object.position != null &&
          structurallyIncident(curve1, object) &&
          structurallyIncident(curve2, object) &&
          nearestIntersectionBranch(
                curve1,
                curve2,
                object.position!,
                absolute: absolute,
              )?.index ==
              candidate.branchIndex) {
        return true;
      }
    }
    return false;
  }

  @override
  void reset() {
    _first = null;
  }
}
