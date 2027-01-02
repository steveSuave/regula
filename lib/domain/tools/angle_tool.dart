import '../commands/add_object_command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/arc_angle.dart';
import '../construction/objects/dihedral_angle.dart';
import '../construction/objects/face_plane.dart';
import '../construction/objects/geo_sphere.dart';
import '../construction/objects/great_circle_arc.dart';
import '../construction/objects/line_angle.dart';
import '../construction/objects/line_plane_angle.dart';
import '../construction/objects/space_line_angle.dart';
import '../construction/objects/spherical_triangle.dart';
import '../construction/objects/vertex_angle.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import 'plane_target.dart';
import 'tool.dart';
import 'two_line_or_three_point_tool.dart';

/// The angle tool, its mode decided by the first tap (Phase 46, merging
/// the former vertex-angle and line-angle tools; planes since intent
/// 004, milestone 4).
///
/// - A first tap on a **point**, or on empty canvas, enters point mode:
///   arm, vertex, arm, a [VertexAngle]. That kind reads itself in its
///   sheet when the three points share one and in space when they do
///   not, so the tool does not ask.
/// - A first tap on a **line** waits for a second line or a plane. Two
///   lines of the active sheet give the [LineAngle] of the tapped wedge
///   (Phase 31), as they always did; two lines otherwise — an edge to a
///   lifted point, lines of two planes, skew lines — give a
///   [SpaceLineAngle]. A line and a plane give a [LinePlaneAngle].
/// - A first tap on a **plane or a face** waits for a line or a second
///   plane: a [LinePlaneAngle], or the [DihedralAngle] of the wedge the
///   two taps chose.
///
/// See [TwoLineOrThreePointTool] for the point and line mechanics.
///
/// **`ToolScope.space`**: the tool is handed whatever is under the tap,
/// untouched, and never refuses for the active plane's sake. It reaches
/// nothing through an adapter. The only thing it creates besides the
/// angle is a free point in the active plane, on a tap that hit
/// nothing, so it cannot build a planar object across sheets.
class AngleTool extends TwoLineOrThreePointTool implements ScopedTool {
  AngleTool({required super.newId});

  @override
  ToolScope get scope => ToolScope.space;

  /// The active plane of the tap being handled: what "the active sheet"
  /// means to [buildFromLines].
  GeoPlane? _active;

  /// The line held in line mode, mirrored from the base machine so a
  /// plane can be taken as its partner.
  GeoLine? _line;

  /// Whether every tap of the pair of lines being taken named a point
  /// of the active plane. A `LineAngle` reads its wedge from where its
  /// lines were tapped; with the plane seen edge-on there is no such
  /// place, and the pair is measured in space instead.
  bool _linesPlaced = true;

  /// The plane held in plane mode, where it was tapped, and whether
  /// this tool made it (a face not yet worked in).
  PlaneTarget? _plane;
  Vec3? _planeTap;

  /// The arc of a great circle held, waiting for a second that shares
  /// an end with it (intent 031).
  GreatCircleArc? _arc;

  @override
  bool get hasPartialInput =>
      _plane != null || _arc != null || super.hasPartialInput;

  @override
  List<String> get previewObjectIds => [
    if (_plane case (:final plane, isNew: _)) planeTargetHighlightId(plane),
    if (_arc case final arc?) arc.id,
    ...super.previewObjectIds,
  ];

  @override
  ToolResult onInput(ToolInput input) {
    _active = input.plane;
    if (_line == null) {
      _linesPlaced = true;
    }
    _linesPlaced = _linesPlaced && input.placed;
    if (_plane != null) {
      return _afterPlane(input);
    }
    if (_line != null) {
      return _afterLine(input);
    }
    if (_arc != null) {
      return _afterArc(input);
    }
    if (!super.hasPartialInput) {
      // On a sphere (intent 031): a tap inside a triangle is its angle
      // at the nearest corner, and a tap on an arc of a great circle
      // waits for a second arc that shares an end with it.
      if (input.hit case final SphericalTriangle inside) {
        return _cornerAngle(input, inside);
      }
      if (input.hit case final GreatCircleArc arc) {
        _arc = arc;
        return const ToolAccepted();
      }
      if (input.hit case final GeoLine hit) {
        _line = hit;
        return super.onInput(input);
      }
      final target = planeTargetOf(input, newId);
      if (target != null) {
        _plane = target;
        _planeTap = _tapOn(input, target.plane);
        return const ToolAccepted();
      }
    }
    return super.onInput(_groundSeenThrough(input));
  }

  /// Point mode's input: a plane's patch, a face and a region of space
  /// are where the tap lands, not what it is on, as the active plane's
  /// scope has always had it for this tool.
  ToolInput _groundSeenThrough(ToolInput input) => input.withHits([
    for (final hit in input.hits)
      if (hit is! GeoPlane &&
          hit is! GeoSolid &&
          !(hit is GeoPolygon && hit.polygonLoops.isEmpty))
        hit,
  ]);

  /// Where on [sphere] the tap is, as a direction from its centre: on
  /// the side that faces the viewer.
  Vec3? _directionOn(ToolInput input, GeoSphere sphere) {
    final centre = sphere.sphere3?.centre;
    final under = input.surfacePointOn?.call(sphere);
    return centre == null || under == null ? null : under - centre;
  }

  /// The angle of [inside] at the corner nearest the tap. A triangle
  /// round the back of its sphere is tapped through the sphere: the
  /// place under the tap on the far side is then the one that is in it.
  ToolResult _cornerAngle(ToolInput input, SphericalTriangle inside) {
    final triangle = inside.triangle;
    var towards = _directionOn(input, inside.sphere);
    if (triangle == null || towards == null) {
      return const ToolIgnored();
    }
    final view = input.viewDirection;
    if (!triangle.contains(towards) && view != null) {
      towards = towards - view * (2 * towards.dot(view) / view.normSquared);
    }
    final corner = triangle.nearestCorner(towards);
    final (before, after) = inside.sidesAt(corner);
    return _arcAngle(input, before, after, inside.corners[corner]);
  }

  ToolResult _afterArc(ToolInput input) {
    final first = _arc!;
    final second = input.hit;
    if (second is! GreatCircleArc || identical(second, first)) {
      return const ToolIgnored();
    }
    final shared = [
      for (final end in [first.start, first.end])
        if (second.hasEnd(end)) end,
    ];
    if (shared.isEmpty) {
      return const ToolIgnored();
    }
    var vertex = shared.first;
    // Two arcs can share both ends: the one nearer the tap.
    final towards = _directionOn(input, first.sphere);
    final centre = first.sphere.sphere3?.centre;
    if (shared.length > 1 && towards != null && centre != null) {
      double nearness(GeoPoint end) {
        final at = end.spacePosition;
        return at == null
            ? double.negativeInfinity
            : (at - centre).dot(towards);
      }

      if (nearness(shared[1]) > nearness(shared[0])) {
        vertex = shared[1];
      }
    }
    return _arcAngle(input, first, second, vertex);
  }

  /// The angle between two arcs at [vertex], once: the same two arcs at
  /// the same end are one angle, in either order.
  ToolResult _arcAngle(
    ToolInput input,
    GreatCircleArc arc1,
    GreatCircleArc arc2,
    GeoPoint vertex,
  ) {
    reset();
    if (input.objects.any(
      (o) =>
          o is ArcAngle &&
          identical(o.vertex, vertex) &&
          ((identical(o.arc1, arc1) && identical(o.arc2, arc2)) ||
              (identical(o.arc1, arc2) && identical(o.arc2, arc1))),
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    final angle = ArcAngle.at(
      id: newId(),
      arc1: arc1,
      arc2: arc2,
      vertex: vertex,
    );
    return angle == null
        ? const ToolIgnored()
        : ToolCommitted(AddObjectCommand(angle));
  }

  ToolResult _afterLine(ToolInput input) {
    final line = _line!;
    if (input.hit case final GeoLine second) {
      if (identical(second, line)) {
        return const ToolIgnored();
      }
      if (!_bothInActiveSheet(line, second) &&
          input.objects.any(
            (o) =>
                o is SpaceLineAngle &&
                ((identical(o.line1, line) && identical(o.line2, second)) ||
                    (identical(o.line1, second) && identical(o.line2, line))),
          )) {
        reset();
        return const ToolIgnored(ScopeRefusal.alreadyThere);
      }
      _line = null;
      return super.onInput(input);
    }
    final target = planeTargetOf(input, newId, takeActive: true);
    if (target == null) {
      return const ToolIgnored();
    }
    reset();
    return _linePlane(input, line, target);
  }

  ToolResult _afterPlane(ToolInput input) {
    final first = _plane!;
    if (input.hit case final GeoLine line) {
      reset();
      return _linePlane(input, line, first);
    }
    final second = planeTargetOf(
      input,
      newId,
      takeActive: true,
      held: [first.plane],
    );
    if (second == null || identical(second.plane, first.plane)) {
      return const ToolIgnored();
    }
    final firstTap = _planeTap;
    reset();
    final angle = DihedralAngle.near(
      id: newId(),
      plane1: first.plane,
      plane2: second.plane,
      towards1: firstTap,
      towards2: _tapOn(input, second.plane),
    );
    // The same wedge of the same two planes is one angle; the other
    // wedge of them is another. Taken in the other order the common
    // line runs the other way, so the same halves carry opposite signs.
    if (input.objects.any(
      (o) =>
          o is DihedralAngle &&
          ((identical(o.plane1, angle.plane1) &&
                  identical(o.plane2, angle.plane2) &&
                  o.side1 == angle.side1 &&
                  o.side2 == angle.side2) ||
              (identical(o.plane1, angle.plane2) &&
                  identical(o.plane2, angle.plane1) &&
                  o.side1 == -angle.side2 &&
                  o.side2 == -angle.side1)),
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    return _commit(angle, [first, second]);
  }

  ToolResult _linePlane(ToolInput input, GeoLine line, PlaneTarget target) {
    if (input.objects.any(
      (o) =>
          o is LinePlaneAngle &&
          identical(o.line, line) &&
          identical(o.plane, target.plane),
    )) {
      return const ToolIgnored(ScopeRefusal.alreadyThere);
    }
    return _commit(
      LinePlaneAngle(id: newId(), line: line, plane: target.plane),
      [target],
    );
  }

  /// One command: the planes of faces not yet worked in, then the angle
  /// that stands on them.
  ToolResult _commit(GeoObject angle, List<PlaneTarget> planes) {
    final made = [
      for (final target in planes)
        if (target.isNew) AddObjectCommand(target.plane),
    ];
    final add = AddObjectCommand(angle);
    return ToolCommitted(made.isEmpty ? add : MacroCommand([...made, add]));
  }

  /// Where a plane was tapped, for the side of a dihedral angle. A
  /// face has one side that matters, the one the solid is on, and
  /// answers null: its own centre is taken.
  Vec3? _tapOn(ToolInput input, GeoPlane plane) =>
      plane is FacePlane ? null : input.spacePointOn?.call(plane);

  bool _bothInActiveSheet(GeoLine line1, GeoLine line2) {
    final active = _active;
    final target = active == null ? Sheet.base : Sheet.of(active);
    bool inSheet(GeoLine line) => line.sheet == target && line.projLine != null;
    return _linesPlaced && inSheet(line1) && inSheet(line2);
  }

  @override
  GeoObject buildFromLines(
    String id,
    GeoLine line1,
    GeoLine line2,
    Vec2 tap1,
    Vec2 tap2,
  ) => _bothInActiveSheet(line1, line2)
      ? LineAngle.near(
          id: id,
          line1: line1,
          line2: line2,
          tap1: tap1,
          tap2: tap2,
        )
      : SpaceLineAngle(id: id, line1: line1, line2: line2);

  @override
  GeoObject buildFromPoints(
    String id,
    GeoPoint arm1,
    GeoPoint vertex,
    GeoPoint arm2,
  ) => VertexAngle(id: id, arm1: arm1, vertex: vertex, arm2: arm2);

  @override
  void reset() {
    _arc = null;
    _line = null;
    _plane = null;
    _planeTap = null;
    super.reset();
  }
}
