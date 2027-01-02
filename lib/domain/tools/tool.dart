import '../commands/command.dart';
import '../construction/geo_object.dart';
import '../construction/kernel_frame.dart';
import '../construction/objects/free_point.dart';
import '../math/vec2.dart';
import '../math/vec3.dart';
import '../projective/absolute.dart';

/// One user input delivered to the active tool — a tap (or click) on the
/// canvas, already hit-tested by the presentation layer.
///
/// [position] is the tap in world coordinates. [hit] is the topmost object
/// under the tap (by the hit tester's priority order), or null over empty
/// canvas. Tools decide what a hit means: a point tool refuses to stack a
/// point on an existing one, a midpoint tool consumes the hit point as its
/// next parent.
///
/// [extraHits] carries the *other* objects within the hit threshold, in
/// the same (priority, distance) rank order, [hit] excluded — so point
/// resolution can notice a tap near the crossing of two curves even
/// though only one of them is topmost. [snapThreshold] is the hit
/// threshold in world units; intersection snapping never fires beyond it.
/// [objects] is the whole construction in insertion order, for tools that
/// must look beyond the tap — e.g. the transform tool reusing an
/// equivalent existing image instead of adding a duplicate.
/// [gridSnapStep] is the snap-to-grid spacing in world units (Phase 45),
/// 0 while snapping is off — the canvas supplies the same adaptive step
/// the grid draws at, and grid rounding is the resolution ladder's *last*
/// rung, so snapping to an existing point / curve / crossing always wins.
/// [viewExtent] is the visible world width (Phase 39), 0 when the caller
/// has no viewport — the locus tool bakes a line-host sampling window
/// from it. [text] carries dialog-entered content (Phase 58): the text
/// tool's canvas pre-gate collects the string *before* dispatching, so
/// the tool stays pure — a null [text] tells it the input wasn't meant
/// for it. The defaults (`const []`, `0`, `null`) make a bare
/// `ToolInput(pos, hit: x)` behave exactly as before the fields existed.
///
/// [absolute] is the **document's** geometry (Phase 126), read off
/// `Construction.kernel` by whoever builds the input. It lives here rather
/// than being reached for inside the tools because a tool is a pure
/// function of its input — and because what it decides is not cosmetic: a
/// tool that snaps to a crossing writes a `branchIndex`, which addresses
/// the candidate list *as filtered against the absolute* (Phase 125).
/// Building that address under the wrong geometry stores a number naming a
/// different crossing, which is the Phase 120c failure arriving through
/// the tool layer. The Euclidean default is what every document was before
/// this phase, and what a caller that means Euclidean should keep.
class ToolInput {
  const ToolInput(
    this.position, {
    this.hit,
    this.extraHits = const [],
    this.snapThreshold = 0,
    this.objects = const [],
    this.gridSnapStep = 0,
    this.viewExtent = 0,
    this.text,
    this.absolute = Absolute.euclidean,
    this.plane,
    this.spaceParameterOn,
    this.viewerSide = 1,
    this.faceUnder,
    this.spacePointOn,
    this.surfacePointOn,
    this.placed = true,
    this.hitBehindSolid = false,
    this.frame,
    this.seenThrough,
    this.viewDirection,
  });

  final Vec2 position;
  final GeoObject? hit;
  final List<GeoObject> extraHits;
  final double snapThreshold;
  final Iterable<GeoObject> objects;
  final double gridSnapStep;
  final double viewExtent;
  final String? text;
  final Absolute absolute;

  /// The active plane (intent 004, milestone 2): the plane [position] is
  /// a point of, in that plane's own coordinates, and the plane a new
  /// free point is placed in. Null is the base plane, which is every
  /// planar document and the default.
  final GeoPlane? plane;

  /// For a line drawn from its space value (an edge to a lifted point),
  /// the parameter in its `spaceParameterFrame` of the point of it drawn
  /// nearest the tap, or null when the tap cannot name one — the line is
  /// seen end-on (intent 004, milestone 3). [position] cannot say this:
  /// it is a point of the active plane, and such a line is in none. Null
  /// outside the space view, where nothing is drawn from a space value
  /// that a tap could miss the plane of.
  final double? Function(GeoLine line)? spaceParameterOn;

  /// Which side of the active plane the viewer is on: +1 for the side
  /// its normal points to, −1 for the other (intent 004, milestone 3).
  /// A solid built on the plane rises on this side, towards whoever is
  /// building it. +1 outside the space view.
  final double viewerSide;

  /// The face of [solid] under the tap that is nearest the viewer, as
  /// an index into its `faces`, or null when the tap is over none
  /// (intent 004, milestone 4). A solid is one object and a hit says
  /// only that it was tapped; a measurement on a face must know which.
  /// Null outside the space view.
  final int? Function(GeoSolid solid)? faceUnder;

  /// The point of [plane], null being the base plane, under the tap, in
  /// space, or null when the plane is undefined or seen too nearly edge-on to pick (intent 004,
  /// milestone 4). [position] says this for the active plane only; a
  /// dihedral angle reads which side of their common line each of two
  /// planes was tapped on. Null outside the space view.
  final Vec3? Function(GeoPlane? plane)? spacePointOn;

  /// The point of [solid]'s surface under the tap that is nearest the
  /// viewer, in space, or null when the tap is over none of it (intent
  /// 021). A cut reads which side of its plane the solid was tapped on.
  /// Null outside the space view.
  final Vec3? Function(GeoSolid solid)? surfacePointOn;

  /// Whether the tap names a point of the active plane. False when that
  /// plane is seen so nearly edge-on that a pointer cannot pick a point
  /// of it (the Front view, for the base plane): [position] is then
  /// meaningless, and a tool may use only what is under the tap — an
  /// existing point, a line of space, a plane, a solid — and must make
  /// nothing from where the tap fell. Such a tap used to be dropped
  /// before any tool saw it, which left every tool dead in those views,
  /// the ones that need no point of the plane included.
  final bool placed;

  /// Whether [hit] is a point with a solid in front of it: the canvas's
  /// answer, by the rule that dashes a hidden edge (intent 018). No tool
  /// reads it, and what a tap takes does not depend on it. It is for the
  /// notifier, which says so when the tool took the point.
  final bool hitBehindSolid;

  /// What the tap was on, when the active plane's scope passed over it
  /// as if it were ground and it is not (intent 026): a solid, a sphere,
  /// the patch of a plane that is not the active one, a region over
  /// points of space, as the best-ranked thing under the pointer. Null
  /// for a tap on the ground being worked in, the active plane's patch
  /// or the face that is the active plane, and for a tap on anything a
  /// planar tool is handed or refused.
  ///
  /// A planar tool sees through all of these to the active plane, which
  /// is right for a tool that places things in that plane. A tool that
  /// acts on *the object tapped* reads this before it makes a point from
  /// a tap that found nothing: the user tapped something, and a point
  /// behind it would look as if the object had been taken.
  final GeoObject? seenThrough;

  /// This input with its hits replaced: what the active plane's scope
  /// hands a tool once it has decided which hits the tool may see.
  /// [seenThrough] is what it passed over to get there.
  ToolInput withHits(List<GeoObject> hits, {GeoObject? seenThrough}) =>
      ToolInput(
        position,
        hit: hits.firstOrNull,
        extraHits: hits.length > 1 ? hits.sublist(1) : const [],
        snapThreshold: snapThreshold,
        objects: objects,
        gridSnapStep: gridSnapStep,
        viewExtent: viewExtent,
        text: text,
        absolute: absolute,
        plane: plane,
        spaceParameterOn: spaceParameterOn,
        viewerSide: viewerSide,
        faceUnder: faceUnder,
        spacePointOn: spacePointOn,
        surfacePointOn: surfacePointOn,
        placed: placed,
        hitBehindSolid: hitBehindSolid,
        frame: frame,
        seenThrough: seenThrough ?? this.seenThrough,
        viewDirection: viewDirection,
      );

  /// The direction the viewer looks along, away from them, as a unit
  /// vector of space (intent 026): straight down in the plan view. A
  /// turn about a line is asked for as the viewer sees it, and this says
  /// which way round that is. Null where an input is built by hand.
  final Vec3? viewDirection;

  /// The frame of the construction the tool is working in (intent 025),
  /// or null where there is none to speak of: a test driving a tool over
  /// a figure built by hand at the world's origin.
  final KernelFrame? frame;

  /// A new free point at [position], [position] of this input by default,
  /// in the active [plane].
  ///
  /// **Every free point a tool makes is made here.** The point takes the
  /// construction's [frame] at once, so what the tool builds on it before
  /// anything is added, a preview or the rest of a macro, is written
  /// beside the same origin as the figure it is built into.
  FreePoint freePoint({
    required String id,
    Vec2? position,
    double height = 0,
  }) => FreePoint(
    id: id,
    position: position ?? this.position,
    height: height,
    plane: plane,
    frame: frame,
  );

  /// Every in-threshold candidate, best first: [hit] (when non-null)
  /// followed by [extraHits].
  List<GeoObject> get hits => [?hit, ...extraHits];
}

/// What a tool did with one input; see [Tool.onInput].
sealed class ToolResult {
  const ToolResult();
}

/// The input was consumed but the tool needs more before it can build
/// anything (e.g. the first point of a two-point line). The tool's
/// in-progress state changed — preview watchers should repaint.
class ToolAccepted extends ToolResult {
  const ToolAccepted();
}

/// The input completed the tool's collection: execute [command] via the
/// command stack to realise the construction step. The tool has already
/// reset itself and is ready to collect the next round of inputs.
class ToolCommitted extends ToolResult {
  const ToolCommitted(this.command);

  final Command command;
}

/// The input was refused, and the user should be told why: a tool that
/// decides for itself what the active plane admits (the solids, whose
/// base must lie in it) answers this where a planar tool is refused by
/// the plane's scope before it is asked. Nothing changed.
class ToolRefused extends ToolResult {
  const ToolRefused(this.reason);

  final ScopeRefusal reason;
}

/// What to say about a tap that did not do what it looked like it would:
/// it was refused, or ignored, or built something that cannot be seen.
enum ScopeRefusal {
  /// The tapped object is not in the active plane by construction.
  notInPlane,

  /// The tap needed a point of the active plane, and the plane is seen
  /// edge-on: there is no such point under a pointer.
  planeEdgeOn,

  /// A cone or a cylinder was offered a base that is not a whole circle
  /// lying in a plane: an arc, a sector, a conic that is no circle
  /// (intent 004, milestone 5).
  notAWholeCircle,

  // The rest are reasons a tap was ignored (intent 018), said in the 3D
  // view only: see [ToolIgnored.why].

  /// Intersection was given two things it has no answer for: two round
  /// solids that are not both spheres, a circle and its own plane.
  cannotCombine,

  /// Intersection was given two lines that no plane holds by
  /// construction: skew, for all the figure says.
  noCommonPlane,

  /// What the tap would build is in the figure already.
  alreadyThere,

  /// Area was given something with no area it reads: a sphere, the side
  /// of a cone, a line.
  notAnArea,

  /// Section was given neither a plane nor a solid to begin with.
  wantsPlaneAndSolid,

  /// Section holds a solid, and the tap found no plane.
  wantsPlane,

  /// Rotate about a line holds what to turn, and the tap found no line.
  wantsLine,

  /// Rotate about a point was pointed at a solid, a sphere or a plane.
  /// [transformInPlane], for the transform whose twin in space is a turn
  /// about a line.
  rotateInPlane,

  /// Section holds a plane, and the tap found no solid.
  wantsSolid,

  /// The tool has no use for the object tapped, and no more to say.
  notUsable,

  /// A transform that works in the active plane was pointed at a solid,
  /// a sphere or a plane (intent 026): it takes none of them, and makes
  /// no point behind one.
  transformInPlane,

  /// A tool waiting for a point was pointed at a solid, a sphere or a
  /// plane: it makes no point behind one.
  wantsPoint,

  /// A transform of space was given something that has a value only in
  /// a plane and has none as the figure stands, a circle through points
  /// of two planes: there is no plane whose image it could be drawn in.
  staysInPlane,

  /// Tangent plane was given a sphere and no point that is on it by
  /// construction (intent 019).
  notOnSphere,

  /// Great-circle arc was given a point that is on no sphere by
  /// construction, or two points that share none (intent 031).
  notOneSphere,

  /// Generator was given something that is not the curved side of a cone
  /// or a cylinder, nor a point glued to one (intent 030).
  notOnSide,

  /// Sphere around or inside a solid was pointed at something that is no
  /// pyramid, no prism and no part of one (intent 019).
  wantsFlatSolid,

  /// The solid tapped has corners that are not on one sphere.
  noSphereAround,

  /// The solid tapped has faces that do not touch one sphere.
  noSphereInside,

  /// The tap built something that has no value as the figure stands: a
  /// section by a plane that misses the solid.
  nothingToShow,
}

/// The input is unusable in the tool's current state (e.g. a point tool
/// tapped an existing point). Nothing changed.
///
/// [why] is the tool's own reason, where it has a better one than "not
/// this" (intent 018). It is an offer and not a message: the notifier
/// says it in the 3D view, where a crowded figure makes a silent tap look
/// like a broken app, and drops it in 2D, where an ignored tap has always
/// been silent. A reason to be said everywhere is a [ToolRefused].
class ToolIgnored extends ToolResult {
  const ToolIgnored([this.why]);

  final ScopeRefusal? why;
}

/// A construction tool: collects hit-tested inputs one tap at a time and,
/// once it has enough, emits a [Command] — tools never mutate the
/// construction directly.
///
/// Tools may hold in-progress state between [onInput] calls; [reset]
/// discards it (tool switch, cancel). After returning [ToolCommitted] a
/// tool must be back in its initial state, ready to build the next object
/// of its kind.
///
/// Hover previews (`onHover` in the DECISIONS sketch) are deliberately absent
/// until the first tool needs them (Phase 6).
abstract interface class Tool {
  ToolResult onInput(ToolInput input);

  /// Whether the tool holds partially-collected input — i.e. [reset]
  /// would discard something. Drives two-stage cancel (Phase 59): Esc and
  /// undo consume the pending input first (tool stays active), and only
  /// act at app level — deactivate / pop the stack — when this is false.
  /// Single-shot tools are always false; progress state that isn't
  /// awaiting completion (a naming cursor) doesn't count.
  bool get hasPartialInput;

  /// Discards any partially-collected input. Must be safe to call at any
  /// time, including when nothing is collected.
  void reset();
}

/// Optional capability for multi-input tools: exposes the inputs
/// collected so far, so the canvas can render in-progress feedback.
/// Everything is read live — a collected existing point that moves (or
/// goes undefined and is skipped) is reflected on the next read.
///
/// An input that resolved to an *existing* object goes in
/// [previewObjectIds] and is haloed like a selection; position-only
/// inputs and not-yet-committed snap points (`IntersectionPoint` /
/// `PointOnObject` — those objects don't exist yet) go in
/// [previewPositions] and keep the dot+ring marker.
abstract interface class ToolInputPreview implements Tool {
  /// One position per collected input still worth marking; empty when the
  /// tool is idle.
  List<Vec2> get previewPositions;

  /// Ids of existing objects consumed as inputs so far; empty when the
  /// tool is idle.
  List<String> get previewObjectIds;
}

/// A tool of space that may hold a new point with no place in any sheet
/// (intent 032): a point of a sphere, a point glued to a line of space.
/// [ToolInputPreview.previewPositions] cannot say where it is, and a tap
/// that was taken must be seen to have been.
abstract interface class SpacePointPreview implements ToolInputPreview {
  /// Where each such point is, in space; empty when the tool holds none.
  List<Vec3> get previewSpacePositions;
}

/// The places [SpacePointPreview.previewSpacePositions] answers for
/// [points]: those that are new and have no planar position.
List<Vec3> spaceOnlyPositions(
  Iterable<({GeoPoint point, bool isNew})> points,
) => [
  for (final (:point, :isNew) in points)
    if (isNew && point.position == null) ?point.spacePosition,
];

/// What a tool wants of objects that are not on the active plane's sheet
/// (intent 004, milestone 2).
enum ToolScope {
  /// The tool builds in the active plane with the planar kernel. An
  /// object from elsewhere reaches it only if it lies in the plane by
  /// construction, and then through an adapter; anything else is
  /// refused. Every tool that predates space is this, and it is the
  /// default.
  plane,

  /// The tool builds from space values and takes whatever is tapped:
  /// segment, line, ray, midpoint and parallel, which need no plane, and
  /// the tools that build planes and what planes give.
  space,

  /// A [plane] tool that also takes a line drawn from its space value
  /// as it is: the Point tool, whose glued point lives on its host and
  /// needs no plane (intent 004, milestone 3). It is handed a sphere
  /// too, which hosts a point as such a line does (intent 022).
  planeAndSpaceLines,

  /// The tool acts on the object tapped and builds nothing, so no plane
  /// has a say: hide, delete, name, copy a style (intent 010). It is
  /// handed the tap as it is, like [space]; unlike a tool of space it
  /// never wants a point of the plane, so a tap it can do nothing with
  /// is not the plane's fault and is not explained by it.
  tapped,
}

/// Optional capability: a tool whose commit leaves something for the
/// selection, and steps aside for it. A solid pulled up from its base
/// hands over the point it rose to, whose lift handle is how its height
/// is set (intent 004, milestone 3).
abstract interface class HandsOverSelection implements Tool {
  /// The id to select after the commit just made, once; null when that
  /// commit leaves nothing to select.
  String? takeSelection();
}

/// Optional capability: a tool that acts on the selection as a whole when
/// there is one, and on what is tapped when there is none (intent 027).
///
/// The notifier offers the selection once, as the tool becomes the active
/// one. The tool keeps of it what it can use, as its **figure**, and its
/// first tap is then already what comes after the object. What it is
/// about to act on is the tool's to say ([figureSize], [leftOut]), so
/// that a selection made long ago does not act unannounced. [Tool.reset]
/// drops the figure.
abstract interface class TakesSelection implements Tool {
  /// Offers [selected], the selected objects on the sheet the tool works
  /// in, in any order. [elsewhere] is how many more are selected that the
  /// tool cannot be given at all: on another sheet, or of space.
  void offerSelection(List<GeoObject> selected, {int elsewhere = 0});

  /// How many of the selected objects the tool will act on; 0 when it
  /// holds no figure and works by taps.
  int get figureSize;

  /// How many of the selected objects it has no use for. 0 with no
  /// figure.
  int get leftOut;

  /// The ids to select after the commit just made, once: what the tool
  /// made of its figure. Null when that commit was not of a figure. A
  /// tool that answers steps aside for the selection, like
  /// [HandsOverSelection].
  Set<String>? takeFigureResult();
}

/// Optional capability: a tool that says which [ToolScope] it is. A tool
/// that does not is [ToolScope.plane].
abstract interface class ScopedTool implements Tool {
  ToolScope get scope;
}
