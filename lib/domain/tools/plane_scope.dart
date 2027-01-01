import '../commands/add_object_command.dart';
import '../commands/command.dart';
import '../commands/macro_command.dart';
import '../construction/geo_object.dart';
import '../construction/objects/chart_line.dart';
import '../construction/objects/chart_point.dart';
import '../construction/objects/section_corner.dart';
import '../construction/objects/segment.dart';
import '../construction/space_incidence.dart';
import 'plane_target.dart';
import 'point_resolution.dart';
import 'section_parts.dart';
import 'tool.dart';

export 'tool.dart' show ScopeRefusal;

/// What the scope made of one input: the input the tool should see, or
/// the reason the tap goes no further.
typedef ScopedInput = ({ToolInput? input, ScopeRefusal? refusal});

/// The active plane's say over what a tool is handed (intent 004,
/// milestone 2).
///
/// Every tool that predates space builds with the planar kernel, in one
/// plane's coordinates: its parents must all be on the same sheet. So
/// between the canvas and a [ToolScope.plane] tool sits this. For each
/// object under the tap it decides:
///
/// - on the active plane's sheet: the tool sees it as it is;
/// - elsewhere, but lying in the active plane by construction
///   (`liesIn`): the tool sees an adapter (`ChartPoint` / `ChartLine`)
///   that reads it in the plane's coordinates — an existing one for that
///   object and plane if there is one, else a new one, created here and
///   added to the construction by the same command that adds what the
///   tool builds;
/// - otherwise: refused. If it was the object the user tapped, the whole
///   tap is refused, with the reason, rather than quietly landing on the
///   plane behind it. A plane itself is never the object tapped: it is
///   the ground the tap falls on, and is passed over. So is a region of
///   space — a polygon over lifted points, a solid's faces.
///
/// No tool is changed for this, and none can build across sheets by
/// accident. A [ToolScope.space] tool is handed everything untouched, and
/// so is a [ToolScope.tapped] one, which builds nothing at all.
///
/// The scope holds the adapters a tool's collected inputs depend on
/// until the tool commits or resets, so it has the tool's lifetime: the
/// tool notifier keeps one beside the active tool.
class PlaneScope {
  final List<GeoObject> _pending = [];

  /// The input [tool] should be given for [input], or a refusal.
  ScopedInput adapt(ToolInput tap, Tool tool, String Function() newId) {
    var input = tap;
    if (tool is ScopedTool && tool.scope == ToolScope.tapped) {
      return (input: input, refusal: null);
    }
    input = _adoptSectionParts(input, newId);
    // The active plane may be a face's plane that nothing has been
    // built in yet, and so not in the construction (intent 004,
    // milestone 3). It rides in the commit of the first thing that
    // needs it, ahead of any adapter into it.
    final active = input.plane;
    if (active != null &&
        !_pending.any((o) => identical(o, active)) &&
        !input.objects.any((o) => identical(o, active))) {
      _pending.insert(0, active);
    }
    if (tool is ScopedTool && tool.scope == ToolScope.space) {
      return (input: input, refusal: null);
    }
    final takesSpaceLines =
        tool is ScopedTool && tool.scope == ToolScope.planeAndSpaceLines;
    final plane = input.plane;
    final target = plane == null ? Sheet.base : Sheet.of(plane);
    final created = <GeoObject>[];
    final seen = <GeoObject>[];
    var first = true;
    // What the tap was on, when that is passed over below and is not
    // ground: said to the tool, which may have wanted the object.
    GeoObject? seenThrough;
    void passOver(GeoObject hit) {
      if (first && seen.isEmpty && !isGroundUnder(hit, input)) {
        seenThrough ??= hit;
      }
    }

    for (final hit in input.hits) {
      // A plane under the tap is where the tap lands, not what it is
      // on: a tool that builds in a plane does not take planes, and a
      // tap inside the active plane's own patch must not be refused for
      // having hit it.
      if (hit is GeoPlane) {
        passOver(hit);
        continue;
      }
      // So is a face over points of space: a region with no value in
      // any sheet, which no planar tool can build on and which is seen
      // through. The tap lands on the active plane behind it.
      if (hit is GeoPolygon && hit.polygonLoops.isEmpty) {
        passOver(hit);
        continue;
      }
      // And so is a solid: its faces are regions of space, and a tap
      // inside one lands on the active plane, which is that very face
      // when the face is what is being worked in. Refusing it made the
      // inside of every face dead to a planar tool, the active face's
      // own included (found 2026-11-29: a point could not be placed in
      // a face). A solid's corners and edges are objects of their own
      // and are still judged as such.
      // A sphere is a solid that can host a point (intent 022): the
      // Point tool is handed it, and decides by what is nearer the
      // viewer, its surface or the ground of the active plane.
      // So is a cone or a cylinder, on its side (intent 030).
      if (takesSpaceLines && hostsSurfacePoints(hit)) {
        seen.add(hit);
        first = false;
        continue;
      }
      if (hit is GeoSolid) {
        passOver(hit);
        continue;
      }
      // A corner of a section is a point where it is, and the Point
      // tool makes it there: it needs no plane to be one (intent 020).
      if (takesSpaceLines && hit is SectionCorner) {
        seen.add(hit);
        first = false;
        continue;
      }
      // So is a straight side of a section, for a point glued to it:
      // the Point tool reads the place along it off the screen, as on
      // a line of space, whatever plane is active.
      if (takesSpaceLines && hit.sheet != target && _isSectionSide(hit)) {
        seen.add(hit);
        first = false;
        continue;
      }
      // A line with no planar value is its own host for a glued point.
      if (takesSpaceLines && _drawnInSpace(hit)) {
        seen.add(hit);
        first = false;
        continue;
      }
      // On the active sheet is not enough: a point lifted off it, or an
      // edge to one, is on the sheet by structure and has no value in
      // it, and a planar tool can build nothing on that (intent 004,
      // milestone 3).
      final adapted = hit.sheet == target && _hasValueInSheet(hit)
          ? hit
          : _adapt(hit, plane, input.objects, created, newId);
      if (adapted != null) {
        seen.add(adapted);
      } else if (first) {
        return (input: null, refusal: ScopeRefusal.notInPlane);
      }
      first = false;
    }
    _pending.addAll(created);
    return (
      input: input.withHits(seen, seenThrough: seenThrough),
      refusal: null,
    );
  }

  /// [input] with each offered part of a section among its hits made
  /// an object (intent 020, `offeredSectionParts`): the point or the
  /// segment the scope already holds for that corner or side, or a new
  /// one with an id of its own, held here and added by the command of
  /// what the tool builds on it.
  ///
  /// The hit test has already ranked them as the points and segments
  /// they are. One rule is the scope's: a point of the figure in reach
  /// keeps the tap, and no corner is offered beside it.
  ToolInput _adoptSectionParts(ToolInput input, String Function() newId) {
    bool offered(GeoObject hit) =>
        hit.id == offeredSectionPartId &&
        !input.objects.any((object) => identical(object, hit));
    final hits = input.hits;
    if (!hits.any(offered)) {
      return input;
    }
    final pointThere = hits.any((hit) => hit is GeoPoint && !offered(hit));
    final seen = <GeoObject>[];
    for (final hit in hits) {
      if (!offered(hit)) {
        seen.add(hit);
        continue;
      }
      switch (hit) {
        case SectionCorner(:final section, :final name):
          if (pointThere) {
            continue;
          }
          var corner = sectionCornerOf(section, name, _pending);
          if (corner == null) {
            corner = SectionCorner(id: newId(), section: section, name: name);
            _pending.add(corner);
          }
          seen.add(corner);
        default:
          final named = sectionSideNamed(hit);
          if (named == null) {
            continue;
          }
          final (section, side) = named;
          var segment = sectionSideOf(section, side, _pending);
          if (segment == null) {
            segment = newSectionSide(section, side, newId);
            _pending
              ..add(segment.point1)
              ..add(segment.point2)
              ..add(segment);
          }
          seen.add(segment);
      }
    }
    return input.withHits(seen);
  }

  GeoObject? _adapt(
    GeoObject hit,
    GeoPlane? plane,
    Iterable<GeoObject> objects,
    List<GeoObject> created,
    String Function() newId,
  ) {
    if (plane == null || !liesIn(hit, plane)) {
      return null;
    }
    final existing = adapterOf(hit, plane, [
      ...objects,
      ..._pending,
      ...created,
    ]);
    if (existing != null) {
      return existing;
    }
    final adapter = switch (hit) {
      GeoPoint() => ChartPoint(id: newId(), source: hit, plane: plane),
      GeoLine() => ChartLine(id: newId(), source: hit, plane: plane),
      _ => null,
    };
    if (adapter != null) {
      created.add(adapter);
    }
    return adapter;
  }

  /// [command] with the adapters it depends on added first, in one
  /// macro: what the tool committed, made whole. Clears the scope.
  static bool _hasValueInSheet(GeoObject object) => switch (object) {
    GeoPoint() => object.projPoint != null,
    GeoLine() => object.projLine != null,
    _ => true,
  };

  static bool _isSectionSide(GeoObject object) =>
      object is Segment &&
      object.line != null &&
      object.point1 is SectionCorner &&
      (object.point1 as SectionCorner).name.place == SectionCornerPlace.sideEnd;

  static bool _drawnInSpace(GeoObject object) =>
      object is GeoLine && object.line == null && object.hasSpaceExtent;

  Command commit(Command command) {
    final needed = <GeoObject>{};
    // What the command adds itself is not added again: a corner of a
    // section that the tool took as its new point.
    final added = <GeoObject>{};
    void need(GeoObject object) {
      for (final parent in object.parents) {
        if (_pending.any((a) => identical(a, parent))) {
          needed.add(parent);
        }
        need(parent);
      }
    }

    void walk(Command c) {
      switch (c) {
        case AddObjectCommand(:final object):
          added.add(object);
          need(object);
        case MacroCommand(:final commands):
          commands.forEach(walk);
        default:
          break;
      }
    }

    walk(command);
    final adapters = [
      for (final adapter in _pending)
        if (needed.contains(adapter) && !added.contains(adapter))
          AddObjectCommand(adapter),
    ];
    _pending.clear();
    return adapters.isEmpty ? command : MacroCommand([...adapters, command]);
  }

  /// Forgets the adapters held for a tool that reset or went away.
  void reset() => _pending.clear();

  /// The id to highlight for a tool's collected input [id]: the source's
  /// when it is an adapter's, whether the adapter is still waiting for
  /// the tool to commit or is one of [objects] and was handed out again.
  String sourceIdOf(String id, [Iterable<GeoObject> objects = const []]) {
    for (final object in _pending.followedBy(objects)) {
      if (object.id == id) {
        return adaptedBy(object).id;
      }
    }
    return id;
  }
}

/// The object the user sees where [object] is: an adapter's source, and
/// anything else itself.
GeoObject adaptedBy(GeoObject object) => switch (object) {
  ChartPoint(:final source) => source,
  ChartLine(:final source) => source,
  _ => object,
};

/// The adapter that already reads [source] in [plane] among [objects],
/// or null. One adapter per object and plane is enough for any number of
/// constructions, and it is what lets two tools agree that they were
/// handed the same point.
GeoObject? adapterOf(
  GeoObject source,
  GeoPlane plane,
  Iterable<GeoObject> objects,
) {
  for (final object in objects) {
    final matches = switch (object) {
      ChartPoint(source: final s, plane: final p) =>
        identical(s, source) && identical(p, plane),
      ChartLine(source: final s, plane: final p) =>
        identical(s, source) && identical(p, plane),
      _ => false,
    };
    if (matches) {
      return object;
    }
  }
  return null;
}
