import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/commands/add_object_command.dart';
import '../../domain/commands/command.dart';
import '../../domain/commands/macro_command.dart';
import '../../domain/construction/geo_object.dart';
import '../../domain/construction/liftable.dart';
import '../../domain/construction/object_naming.dart';
import '../../domain/construction/objects/point_on_object.dart';
import '../../domain/construction/objects/point_on_side.dart';
import '../../domain/construction/objects/point_on_sphere.dart';
import '../../domain/math/vec2.dart';
import '../../domain/math/vec3.dart';
import '../../domain/tools/drag_session.dart';
import '../../domain/tools/lift_session.dart';
import '../../domain/tools/plane_scope.dart';
import '../../domain/tools/side_slide_session.dart';
import '../../domain/tools/space_slide_session.dart';
import '../../domain/tools/sphere_slide_session.dart';
import '../../domain/tools/tool.dart';
import '../object_ids.dart';
import 'active_plane_provider.dart';
import 'command_stack_provider.dart';
import 'construction_provider.dart';
import 'selection_provider.dart';
import 'space_view_provider.dart';

part 'tool_provider.g.dart';

/// Snapshot handle for the active tool, mirroring `ConstructionState`'s
/// pattern: tools mutate in place as they collect inputs, so [revision]
/// gives watchers a value that *does* change when the tool's in-progress
/// state does (repaint input previews).
///
/// [tool] is null when no construction tool is active — the canvas is in
/// move/select mode (the default; Phase 7 builds selection on it).
class ActiveToolState {
  const ActiveToolState(this.tool, this.revision);

  final Tool? tool;
  final int revision;

  @override
  bool operator ==(Object other) =>
      other is ActiveToolState &&
      identical(other.tool, tool) &&
      other.revision == revision;

  @override
  int get hashCode => Object.hash(identityHashCode(tool), revision);
}

/// The active construction tool and the funnel for canvas input.
///
/// The canvas delivers every hit-tested tap to [handleInput]; a command
/// committed by the tool is executed on the command stack here, so the
/// presentation layer never handles commands itself.
@Riverpod(keepAlive: true, name: 'toolProvider')
class ToolNotifier extends _$ToolNotifier {
  /// The move/select-mode drag in progress, if any. Not part of [state]:
  /// preview frames repaint through the construction's own revision, so
  /// nothing needs to watch the session itself.
  DragSession? _drag;
  LiftSession? _lift;
  SpaceSlideSession? _slide;
  SphereSlideSession? _sphereSlide;
  SideSlideSession? _sideSlide;

  /// The active plane's say over what the active tool is handed, with
  /// the adapters the tool's collected inputs depend on (intent 004).
  final PlaneScope _scope = PlaneScope();

  /// What to say about the last tap, or null: why it went no further, or
  /// that what it built cannot be seen yet. For the canvas to show.
  ScopeRefusal? get lastRefusal => _lastRefusal;
  ScopeRefusal? _lastRefusal;

  /// The id to highlight for a collected input the tool reports: an
  /// adapter the tool was handed stands for its source.
  String previewSourceId(String id) => _scope.sourceIdOf(
    id,
    ref.read(constructionProvider).construction.objects,
  );

  /// The point the last tap took although a solid is in front of it, or
  /// null (intent 018): for the canvas to name and to ring until the next
  /// tap. The tap is not refused, since a back corner is often the one
  /// that is wanted; but two corners a few pixels apart look alike, and
  /// the wrong one used to go unnoticed until the figure was turned.
  GeoPoint? get tookHidden => _tookHidden;
  GeoPoint? _tookHidden;

  TraceFrameStats? _lastTraceStats;

  /// The most recent traced preview frame's step counts, retained past
  /// the gesture so the debug overlay can show what the last drag cost.
  /// Null until a traced frame has run. Read imperatively (like [_drag],
  /// this is not [state]): the overlay repaints on the construction's
  /// revision, which every preview frame bumps.
  TraceFrameStats? get lastTraceStats => _lastTraceStats;

  @override
  ActiveToolState build() {
    // A swapped-in construction (File > New / Open) invalidates any
    // objects a mid-collection tool holds — committing against the new
    // construction would add a child whose parents aren't in it.
    ref.listen(
      constructionProvider.select((ConstructionState s) => s.construction),
      (_, _) => resetInProgress(),
    );
    return const ActiveToolState(null, 0);
  }

  /// Makes [tool] the active tool (null returns to move/select). The
  /// outgoing tool's partially-collected input is discarded.
  ///
  /// A move/select drag still in progress is **committed** as its one
  /// start → end command when a real tool activates (Phase 30b): a
  /// keyboard tool switch a beat before the pointer lifts must not
  /// silently discard the move — a committed half-drag is one undo away,
  /// a rolled-back one is unrecoverable. Deactivating (null — `Esc`/`V`)
  /// keeps the rollback: Esc mid-drag is the deliberate abort gesture.
  void activate(Tool? tool) {
    if (tool != null) {
      endDrag();
    } else {
      _abandonDrag();
    }
    state.tool?.reset();
    _scope.reset();
    _lastRefusal = null;
    _tookHidden = null;
    if (tool is TakesSelection) {
      _offerSelection(tool);
    }
    state = ActiveToolState(tool, 0);
  }

  /// Hands [tool] the selection as it becomes the active tool (intent
  /// 027): the selected objects on the sheet the tool works in, the
  /// active plane's. One on another sheet, or of space, is only counted:
  /// the tool builds with one plane's kernel, and the active plane's
  /// scope, which adapts a tapped object, is not asked about a figure.
  ///
  /// A tool of space is offered the whole selection (intent 026): it
  /// builds from places in space, and no sheet is its own.
  void _offerSelection(TakesSelection tool) {
    final construction = ref.read(constructionProvider).construction;
    final plane = ref.read(spaceViewProvider)
        ? activePlaneOf(
            ref.read(activePlaneProvider),
            construction.objects,
            pending: ref.read(activePlaneProvider.notifier).pending,
          )
        : null;
    final sheet = plane == null ? Sheet.base : Sheet.of(plane);
    final Tool asTool = tool;
    final inSpace = asTool is ScopedTool && asTool.scope == ToolScope.space;
    final selected = <GeoObject>[];
    var elsewhere = 0;
    for (final id in ref.read(selectionProvider)) {
      final object = construction.byId(id);
      if (object == null || object.isInternal) {
        continue;
      }
      if (inSpace || object.sheet == sheet) {
        selected.add(object);
      } else {
        elsewhere++;
      }
    }
    tool.offerSelection(selected, elsewhere: elsewhere);
  }

  /// Drops what the active tool has collected and keeps the tool: the
  /// first stage of Esc and of undo (Phase 59), and the figure chip's ✕.
  /// A figure taken from the selection goes with the selection it came
  /// from (intent 027): its halo would otherwise still say that something
  /// is about to be transformed.
  void cancelPartialInput() {
    final tool = state.tool;
    if (tool is TakesSelection && tool.figureSize > 0) {
      ref.read(selectionProvider.notifier).clear();
    }
    resetInProgress();
  }

  /// Esc: back to move/select.
  void deactivate() => activate(null);

  /// Discards the active tool's partially-collected input (the tool stays
  /// active) and bumps the revision so input previews clear.
  ///
  /// Called whenever the construction may have changed under the tool —
  /// undo/redo, construction swap — since a collected object may no
  /// longer be in the graph and committing on top of it would throw.
  void resetInProgress() {
    _abandonDrag();
    final tool = state.tool;
    if (tool == null) {
      return;
    }
    tool.reset();
    _scope.reset();
    _lastRefusal = null;
    _tookHidden = null;
    state = ActiveToolState(tool, state.revision + 1);
  }

  /// Starts a move/select-mode drag of [target], grabbed at [grabStart]
  /// (world). Returns whether a drag began — false with a tool active or
  /// for targets that don't drag — so the canvas knows whether to route
  /// the pan's remaining frames here or to its rubber band.
  ///
  /// [gridSnapStep] > 0 quantizes a single free point's drag to the grid
  /// (Phase 45); the canvas supplies the drawn grid's adaptive step while
  /// the document's snap toggle is on.
  bool startDrag(GeoObject target, Vec2 grabStart, {double gridSnapStep = 0}) {
    if (state.tool != null) {
      return false;
    }
    _abandonDrag();
    _drag = DragSession.start(
      ref.read(constructionProvider).construction,
      target,
      grabStart,
      gridSnapStep: gridSnapStep,
    );
    return _drag != null;
  }

  /// Starts a lift of [point]: a drag of its handle that changes its
  /// height above its plane (intent 004). False with a tool active,
  /// like [startDrag].
  bool startLift(Liftable point) {
    if (state.tool != null) {
      return false;
    }
    _abandonDrag();
    _lift = LiftSession(ref.read(constructionProvider).construction, point);
    return true;
  }

  /// Starts a slide of [point] along the line of space it is glued to
  /// (intent 004, milestone 3). False with a tool active, or when the
  /// point's host has a value in a sheet and [startDrag] is the way.
  bool startSpaceSlide(PointOnObject point) {
    if (state.tool != null) {
      return false;
    }
    _abandonDrag();
    _slide = SpaceSlideSession.start(
      ref.read(constructionProvider).construction,
      point,
    );
    return _slide != null;
  }

  /// Starts a drag of [point] over the sphere it is glued to (intent
  /// 022). False with a tool active, or while the point has no place.
  bool startSphereSlide(PointOnSphere point) {
    if (state.tool != null) {
      return false;
    }
    _abandonDrag();
    _sphereSlide = SphereSlideSession.start(
      ref.read(constructionProvider).construction,
      point,
    );
    return _sphereSlide != null;
  }

  /// Previews the point at the place of its sphere nearest [position].
  /// No-op when nothing is being moved over a sphere.
  void updateSphereSlide(Vec3 position) => _sphereSlide?.update(position);

  /// Starts a drag of [point] over the side of the cone or the cylinder
  /// it is glued to (intent 030). False with a tool active, or while the
  /// point has no place.
  bool startSideSlide(PointOnSide point) {
    if (state.tool != null) {
      return false;
    }
    _abandonDrag();
    _sideSlide = SideSlideSession.start(
      ref.read(constructionProvider).construction,
      point,
    );
    return _sideSlide != null;
  }

  /// Previews the point at [angle] and [along] of its side, keeping the
  /// one that is null. No-op when nothing is being moved over a side.
  void updateSideSlide({double? angle, double? along}) =>
      _sideSlide?.update(angle: angle, along: along);

  /// The slide in progress, for the canvas to read its start parameter.
  SpaceSlideSession? get spaceSlide => _slide;

  /// Previews the slide at [parameter]. No-op when nothing slides.
  void updateSpaceSlide(double parameter) => _slide?.update(parameter);

  /// The lift in progress, for the canvas to read its start height.
  LiftSession? get lift => _lift;

  /// Previews the lift at [height]. No-op when nothing is being lifted.
  void updateLift(double height) => _lift?.update(height);

  /// Previews the drag at [pointer] (world). No-op when nothing drags.
  void updateDrag(Vec2 pointer) {
    _drag?.update(pointer);
    _lastTraceStats = _drag?.traceStats ?? _lastTraceStats;
  }

  /// Ends the drag: the session's preview is rolled back and its single
  /// start → end command executed (none when the pointer never moved).
  void endDrag() {
    final command =
        _drag?.end() ??
        _lift?.end() ??
        _slide?.end() ??
        _sphereSlide?.end() ??
        _sideSlide?.end();
    // One session is live at a time. Whatever else is here is dropped
    // through its cancel, so that no session keeps its hold on the arcs
    // (intent 031); an ended session's cancel does nothing.
    _abandonDrag();
    if (command != null) {
      ref.read(commandStackProvider.notifier).execute(command);
    }
  }

  /// Rolls back and drops the drag without a command (pan cancel).
  void cancelDrag() => _abandonDrag();

  /// Cancel with a session-may-be-stale guard: also reached via
  /// [resetInProgress] during undo/redo and construction swaps, where the
  /// session's points may already be gone (the session skips those).
  void _abandonDrag() {
    _drag?.cancel();
    _drag = null;
    _lift?.cancel();
    _lift = null;
    _slide?.cancel();
    _slide = null;
    _sphereSlide?.cancel();
    _sphereSlide = null;
    _sideSlide?.cancel();
    _sideSlide = null;
  }

  /// Routes one canvas input to the active tool and returns its verdict.
  ///
  /// [ToolCommitted] commands are executed on the command stack. Any
  /// result that changed the tool's state ([ToolAccepted], or
  /// [ToolCommitted]'s self-reset) bumps [ActiveToolState.revision] so
  /// preview watchers repaint. With no active tool the input is
  /// [ToolIgnored] — a tap in move/select mode is selection's business
  /// (Phase 7), not ours.
  ToolResult handleInput(ToolInput input) {
    final tool = state.tool;
    if (tool == null) {
      return const ToolIgnored();
    }
    final hadMessage = _lastRefusal != null || _tookHidden != null;
    _tookHidden = null;
    // A tap that names no point of the active plane, because the plane
    // is seen edge-on (`ToolInput.placed`): a tool that builds in that
    // plane can do nothing with it, and says why. A tool of space is
    // handed it, and may take what is under the pointer.
    if (!input.placed &&
        (tool is! ScopedTool || tool.scope == ToolScope.plane)) {
      _lastRefusal = ScopeRefusal.planeEdgeOn;
      state = ActiveToolState(tool, state.revision + 1);
      return const ToolIgnored();
    }
    // The active plane decides what the tool may see: an object from
    // elsewhere comes in through an adapter if it lies in the plane, and
    // not at all if it does not (`PlaneScope`).
    final scoped = _scope.adapt(input, tool, newObjectId);
    final seen = scoped.input;
    if (seen == null) {
      _lastRefusal = scoped.refusal;
      state = ActiveToolState(tool, state.revision + 1);
      return const ToolIgnored();
    }
    _lastRefusal = null;
    final result = tool.onInput(seen);
    // A tool that only acts on what is tapped builds nothing: whatever it
    // makes of a tap can be seen on the object.
    final builds = !(tool is ScopedTool && tool.scope == ToolScope.tapped);
    final hidden = switch (input.hit) {
      final GeoPoint point when builds && input.hitBehindSolid => point,
      _ => null,
    };
    switch (result) {
      case ToolCommitted(:final command):
        final whole = _scope.commit(command);
        _autoNameNewObjects(whole);
        ref.read(commandStackProvider.notifier).execute(whole);
        // A tool that hands its result to the selection steps aside for
        // it: the point a solid rose to is selected, with its lift
        // handle, which is offered only with no tool active.
        final handOver = tool is HandsOverSelection
            ? tool.takeSelection()
            : null;
        // So does a tool that has transformed a figure: the image is the
        // selection, to be styled, hidden or transformed again, and no
        // tap after it means the same transform (intent 027).
        final figureResult = tool is TakesSelection
            ? tool.takeFigureResult()
            : null;
        if (handOver != null) {
          activate(null);
          ref.read(selectionProvider.notifier).select(handOver);
        } else if (figureResult != null) {
          activate(null);
          ref.read(selectionProvider.notifier).selectMany(figureResult);
        } else {
          _lastRefusal = _unseen(whole);
          if (hidden != null && _buildsOn(whole, hidden)) {
            _tookHidden = hidden;
          }
          state = ActiveToolState(tool, state.revision + 1);
        }
        return ToolCommitted(whole);
      case ToolAccepted():
        if (hidden != null &&
            tool is ToolInputPreview &&
            tool.previewObjectIds.map(previewSourceId).contains(hidden.id)) {
          _tookHidden = hidden;
        }
        state = ActiveToolState(tool, state.revision + 1);
      case ToolRefused(:final reason):
        _lastRefusal = reason;
        state = ActiveToolState(tool, state.revision + 1);
      case ToolIgnored(:final why):
        final inSpace = builds && ref.read(spaceViewProvider);
        _lastRefusal =
            // The tool's own reason first: it knows what it was given.
            (inSpace ? why : null) ??
            // An unplaced tap the tool could do nothing with wanted a
            // point of the plane: the same reason, said the same way.
            (builds && !input.placed ? ScopeRefusal.planeEdgeOn : null) ??
            // The object the user tapped, and not what the scope left of
            // it. An empty tap stays silent.
            (inSpace && input.hit != null ? ScopeRefusal.notUsable : null);
        if (hadMessage || _lastRefusal != null) {
          state = ActiveToolState(tool, state.revision + 1);
        }
    }
    return result;
  }

  /// [ScopeRefusal.nothingToShow] when what [command] was for, the last
  /// object it added, has no value as the figure stands (intent 018): the
  /// undo stack has a step and the canvas shows nothing. In the 3D view
  /// only, like the reasons for an ignored tap.
  ScopeRefusal? _unseen(Command command) {
    var last = command;
    while (last is MacroCommand && last.commands.isNotEmpty) {
      last = last.commands.last;
    }
    return last is AddObjectCommand &&
            !last.object.isDefined &&
            ref.read(spaceViewProvider)
        ? ScopeRefusal.nothingToShow
        : null;
  }

  /// Whether something [command] adds stands on [point], directly or
  /// through an adapter of it.
  static bool _buildsOn(Command command, GeoPoint point) => switch (command) {
    AddObjectCommand(:final object) => object.parents.any(
      (parent) => identical(adaptedBy(parent), point),
    ),
    MacroCommand(:final commands) => commands.any((c) => _buildsOn(c, point)),
    _ => false,
  };

  /// Bakes auto-names into the objects [command] is about to add, before
  /// its first apply. This is the one funnel every tool-created
  /// `AddObjectCommand` passes through; since the command holds the object
  /// instance and redo re-adds it, a name set here survives undo/redo with
  /// no extra command state.
  ///
  /// Only unnamed, *visible* objects are named — hidden macro scaffolding
  /// burns no letters. Lines and circles are named but get
  /// `labelVisible: false`: the name shows in the tree/inspector, not on
  /// the canvas, until the user reveals it. Angles additionally get
  /// `showValue: true`, so a fresh angle reads as its measure (`47.3°`)
  /// rather than its name (user request), and a zero label offset — the
  /// bisector base (`labelBaseTopLeft`, Phase 63) already places the
  /// text past the arc, so the generic (6, −18) nudge would just skew it.
  void _autoNameNewObjects(Command command) {
    final construction = ref.read(constructionProvider).construction;
    final used = <String>{
      for (final object in construction.objects)
        if (object.attributes.name.isNotEmpty) object.attributes.name,
    };
    _nameObjectsIn(command, used);
  }

  void _nameObjectsIn(Command command, Set<String> used) {
    switch (command) {
      case AddObjectCommand(:final object)
          when object.attributes.name.isEmpty &&
              object.attributes.visible &&
              !object.isInternal:
        final name = nextAutoName(used, object);
        used.add(name);
        final hideLabel =
            object is GeoLine ||
            object is GeoCircle ||
            object is GeoPolygon ||
            object is GeoLocus ||
            object is GeoText ||
            object is GeoAngle;
        final isAngle = object is GeoAngle;
        object.attributes = object.attributes.copyWith(
          name: name,
          labelVisible: object.attributes.labelVisible && !hideLabel,
          showValue: object.attributes.showValue || isAngle,
          labelDx: isAngle ? 0 : object.attributes.labelDx,
          labelDy: isAngle ? 0 : object.attributes.labelDy,
        );
      case MacroCommand(:final commands):
        for (final child in commands) {
          _nameObjectsIn(child, used);
        }
      default:
        break;
    }
  }
}
