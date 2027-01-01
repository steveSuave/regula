import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers/active_plane_provider.dart';
import '../../application/providers/attribute_session_provider.dart';
import '../../application/providers/box_select_provider.dart';
import '../../application/providers/camera_glide_provider.dart';
import '../../application/providers/command_stack_provider.dart';
import '../../application/providers/construction_provider.dart';
import '../../application/providers/document_settings_provider.dart';
import '../../application/providers/orbit_hint_provider.dart';
import '../../application/providers/proof_highlight_provider.dart';
import '../../application/providers/question_draft_provider.dart';
import '../../application/providers/selection_provider.dart';
import '../../application/providers/space_view_provider.dart';
import '../../application/providers/tool_provider.dart';
import '../../application/providers/viewport_provider.dart';
import '../../domain/commands/change_attributes_command.dart';
import '../../domain/construction/construction.dart';
import '../../domain/construction/free_point_ancestors.dart';
import '../../domain/construction/geo_object.dart';
import '../../domain/construction/liftable.dart';
import '../../domain/construction/objects/compass_circle.dart';
import '../../domain/construction/objects/expression_text.dart';
import '../../domain/construction/objects/fixed_radius_circle.dart';
import '../../domain/construction/objects/fixed_radius_sphere.dart';
import '../../domain/construction/objects/free_point.dart';
import '../../domain/construction/objects/geo_sphere.dart';
import '../../domain/construction/objects/point_on_object.dart';
import '../../domain/construction/objects/point_on_side.dart';
import '../../domain/construction/objects/point_on_sphere.dart';
import '../../domain/construction/objects/segment.dart';
import '../../domain/construction/objects/sphere_meet_circle.dart';
import '../../domain/construction/objects/stated_radius_circle.dart';
import '../../domain/construction/text_evaluator.dart';
import '../../domain/construction/text_template.dart';
import '../../domain/math/round_shape.dart';
import '../../domain/math/vec2.dart';
import '../../domain/math/vec3.dart';
import '../../domain/projective/space/plane_frame.dart';
import '../../domain/tools/attribute_session.dart';
import '../../domain/tools/delete_tool.dart';
import '../../domain/tools/fixed_length_segment_tool.dart';
import '../../domain/tools/fixed_radius_circle_tool.dart';
import '../../domain/tools/section_parts.dart';
import '../../domain/tools/sphere_tool.dart';
import '../../domain/tools/stated_radius_circle_tool.dart';
import '../../domain/tools/text_tool.dart';
import '../../domain/tools/tool.dart';
import '../../domain/tools/visibility_tool.dart';
import '../panels/delete_selection.dart';
import '../panels/toolbar.dart' show askTextContent;
import '../theme/app_theme.dart';
import 'canvas_hit_tester.dart';
import 'canvas_viewport.dart';
import 'fit_viewport.dart';
import 'geometry_painter.dart';
import 'grid_layout.dart';
import 'hiders.dart';
import 'label_layout.dart';
import 'lift_handle.dart';
import 'marker_handle.dart';
import 'proof_marks_painter.dart';
import 'screen_figure.dart';
import 'space_hit_tester.dart';
import 'space_view.dart';
import 'twist_gate.dart';

/// The drawing surface: hosts the [GeometryPainter] and turns taps into
/// [ToolInput]s for the active tool — or, with no tool active
/// (move/select mode), into selection changes: tap selects the hit
/// object, shift-tap toggles it — as does a long-press, the shift
/// equivalent for touch — tapping empty canvas clears, and a drag
/// from empty canvas rubber-bands everything wholly inside (shift adds
/// to the selection instead of replacing it).
///
/// Viewport navigation works with any tool: scroll wheel / trackpad
/// scroll zooms about the cursor, pinch zooms about the fingers'
/// focal point, and a two-finger or space-held drag pans. Once a
/// gesture navigates the viewport it stays navigation until every
/// pointer lifts, so lifting one pinch finger keeps panning instead of
/// suddenly rubber-banding.
///
/// In the **space view** (intent 004) the one-pointer drag that would
/// open the rubber band, or that an active tool would ignore, turns the
/// camera about the figure instead: horizontal travel is the azimuth,
/// vertical travel the tilt. Taps and object drags resolve on the base
/// plane under the pointer, and do nothing while that plane is too close
/// to edge-on to be picked. The Select button gives the next drag back to
/// the rubber band (`boxSelectProvider`).
class GeometryCanvas extends ConsumerStatefulWidget {
  const GeometryCanvas({super.key});

  /// Hit-test radius in logical pixels, converted to world units per
  /// tap so it feels the same at every zoom level. Pointer-kind based
  /// (Phase 25): a fingertip is less precise than a cursor, so touch
  /// doubles the radius — kind-gated rather than platform-gated, so a
  /// touch-screen laptop and an iPad with a mouse both do the right
  /// thing. The converted threshold flows on into `ToolInput.snapThreshold`,
  /// the Phase 20 point ladder and the random-stamp radius.
  static const double hitThresholdPx = 8;
  static const double touchHitThresholdPx = 16;

  /// The hit radius for [kind]; null (no pointer information) reads as
  /// mouse-like.
  static double hitThresholdFor(PointerDeviceKind? kind) =>
      kind == PointerDeviceKind.touch ? touchHitThresholdPx : hitThresholdPx;

  /// How far (logical px) a dragged label's offset may stray from its
  /// object's anchor — "an appropriate place around its parent".
  static const double labelOffsetMaxPx = 40;

  /// Slack (logical px) around the label's text rect when grabbing it.
  static const double labelGrabSlackPx = 2;

  /// Exponential zoom rate per scrolled pixel: factor = e^(−dy · rate),
  /// so one mouse-wheel notch (~100 px) zooms ~22 % and scrolling is
  /// exactly reversible (+dy then −dy lands back on the same scale).
  static const double scrollZoomPerPixel = 0.002;

  /// Rotation per scrolled pixel for Alt/Option + scroll (Phase 43b):
  /// one mouse-wheel notch (~100 px) turns ~17°, a trackpad two-finger
  /// swipe rotates continuously. Linear and unclamped — rotation has no
  /// bounds to pin, unlike zoom.
  static const double scrollRotatePerPixel = 0.003;

  /// Wheel streams have no end event, so the touch snap-back's trigger
  /// is mirrored in time instead: this long after the last Alt+scroll
  /// rotate, the view settles (normalize, and snap level when within
  /// [TwistGate.snapThreshold]).
  static const Duration wheelRotateSettleDelay = Duration(milliseconds: 250);

  /// Camera turn per logical pixel of an orbit drag: half a degree, so a
  /// thumb's travel across a phone (≈ 360 px) is a half turn.
  static const double orbitRadiansPerPixel = math.pi / 360;

  /// How long the camera takes to be shown moving to a chosen view.
  static const Duration glideDuration = Duration(milliseconds: 250);

  @override
  ConsumerState<GeometryCanvas> createState() => _GeometryCanvasState();
}

class _GeometryCanvasState extends ConsumerState<GeometryCanvas>
    with TickerProviderStateMixin {
  /// Drives the proof-step emphasis's pulse (M-P4). Handed to the
  /// painter as its `repaint` listenable, so a tick repaints the canvas
  /// without rebuilding this widget — an animation frame changes
  /// nothing the build method reads.
  ///
  /// Runs only while something is highlighted: an always-ticking
  /// controller would repaint the canvas forever for no visible reason,
  /// and this canvas is the app's most expensive paint.
  late final AnimationController _highlightPulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  /// The glide being shown, and its clock. Only the painter is given the
  /// cameras in between: every handler below reads the destination.
  CameraGlide? _glide;
  late final AnimationController _glideClock;

  @override
  void initState() {
    super.initState();
    // Here and not lazily: most sessions never glide, and `dispose`
    // must not be what creates it.
    _glideClock =
        AnimationController(vsync: this, duration: GeometryCanvas.glideDuration)
          ..addListener(() => setState(() {}))
          ..addStatusListener((status) {
            if (status.isCompleted) {
              _glide = null;
            }
          });
  }

  void _startGlide(CameraGlide glide) {
    // iOS says "reduce motion"; Android and the web say both.
    if (MediaQuery.disableAnimationsOf(context) ||
        View.of(context)
            .platformDispatcher
            .accessibilityFeatures
            .reduceMotion) {
      _endGlide();
      return;
    }
    _glide = CameraGlide(
      // Asked for in mid-glide, it goes on from the camera on screen.
      from: _shownCamera(glide.from),
      to: glide.to,
      pivot: glide.pivot,
    );
    _glideClock.forward(from: 0);
  }

  void _endGlide() {
    if (_glide != null) {
      _glideClock.stop();
      setState(() => _glide = null);
    }
  }

  /// The camera to draw while the camera is at [camera].
  ViewportState _shownCamera(ViewportState camera) => switch (_glide) {
    null => camera,
    final glide => glideCamera(
      glide,
      Curves.easeInOut.transform(_glideClock.value),
    ),
  };

  /// Whether [tool] is the Show/Hide visibility variant, which turns on
  /// the hidden-object view: the painter dims them in and the tap hit
  /// test includes them. Tool-scoped state — it vanishes with the tool.
  static bool _revealsHidden(Tool? tool) =>
      tool is VisibilityTool && tool.revealsHidden;

  /// The snap-to-grid step in world units — the same adaptive step the
  /// Phase 36 grid draws at, so snapped points land on drawn crossings —
  /// or 0 while the document's snap toggle is off. `gridStep` lives in
  /// presentation; passing the resolved number keeps `domain/` clean of
  /// this layer (the `snapThreshold` precedent).
  double _gridSnapStep(CanvasViewport viewport) =>
      ref.read(documentSettingsProvider).snapToGrid
      ? gridStep(viewport.state.scale)
      : 0;

  /// In-progress rubber band, in screen coordinates; null when no band
  /// is being dragged. Local widget state — nothing outside the canvas
  /// cares until the band commits to the selection on release.
  /// [_bandAnchor] is the drag's start corner: a `Rect` normalizes its
  /// corners away, so it can't serve as the fixed one on its own.
  Rect? _band;
  Offset? _bandAnchor;

  /// Baseline of an in-progress viewport-navigation gesture (pinch,
  /// two-finger pan, space-drag); null while the gesture is a tap, band
  /// or object drag instead. Updates are computed *from the baseline*
  /// (not incrementally), so per-frame float error can't accumulate.
  _NavBaseline? _nav;

  /// True from the first navigation start until every pointer lifts:
  /// the recognizer restarts on finger add/remove, and a latched gesture
  /// must resume navigating, not fall back to band/drag.
  bool _navLatched = false;

  /// Where the gesture's first pointer went down, recorded by the
  /// [Listener]. The scale recognizer only reports the focal point at
  /// *acceptance* (past the ~18 px slop), but the band must anchor and
  /// the object-drag must hit-test where the pointer actually landed.
  Offset? _firstDown;
  int _downPointers = 0;

  /// Device kind of the gesture's first pointer — decides the hit
  /// threshold for drags, whose recognizer details don't carry a kind.
  PointerDeviceKind? _firstDownKind;

  /// Active trackpad pan-zoom pointers (native desktop; the web engine
  /// never synthesizes them). A pan-zoom carries real rotation data, so
  /// while one is active the twist gate mounts like it does for touch.
  int _panZoomPointers = 0;

  /// Pending end-of-wheel-rotation settle (Phase 43b): rescheduled on
  /// every Alt+scroll rotate event, cancelled when a navigation gesture
  /// takes over.
  Timer? _wheelRotateSettle;

  /// In-progress label drag; null when none. Like the band, this is
  /// local widget state — the construction is untouched until the one
  /// [ChangeAttributesCommand] commits on release (cancel just drops it).
  _LabelDrag? _labelDrag;

  /// In-progress orbit of the space view's camera; null when none.
  /// Computed from the baseline each frame, like [_nav].
  _OrbitBaseline? _orbit;

  /// The height of the object being dragged above the base plane: where
  /// the pointer is read during the drag. 0 for anything unlifted.
  double _dragHeight = 0;

  /// The view of the plane the dragged object's free points lie in, or
  /// null for the base plane.
  PlaneViewport? _dragView;

  /// The lift gesture in progress: the handle as it was grabbed, where
  /// the pointer went down, and the point's height then.
  ({LiftHandle handle, Offset start, double startHeight})? _lift;

  /// The resizing of an angle's marker in progress: the handle as it was
  /// grabbed, where the pointer went down, and the style session the
  /// preview runs in (intent 008).
  ({MarkerHandle handle, Offset start, AttributeSession session})? _marker;

  /// A slide of a point along an edge of space in progress: the edge's
  /// screen travel per unit of parameter and the pointer and parameter
  /// at the grab (intent 004, milestone 3).
  ({Offset perUnit, Offset start, double startParameter})? _slide;

  /// A drag of a point over its sphere in progress (intent 022): the
  /// sphere, the side of it the point was grabbed on, and how far on the
  /// screen the point was from the pointer then, which it stays.
  ({GeoSphere sphere, bool near, Offset lead})? _sphereSlide;

  /// A point being moved over the side of its cone or cylinder (intent
  /// 030): the solid, whether the point was grabbed on the part that
  /// faces the viewer, and how far the point was drawn from the pointer.
  ({GeoRoundSolid solid, bool facing, Offset lead})? _sideSlide;

  @override
  Widget build(BuildContext context) {
    final constructionState = ref.watch(constructionProvider);
    // The plane the tools work in, for the painter: a plane of the
    // construction, or a face's plane that is not in it yet.
    final activeNow = ref.watch(spaceViewProvider)
        ? activePlaneOf(
            ref.watch(activePlaneProvider),
            constructionState.construction.objects,
            pending: ref.read(activePlaneProvider.notifier).pending,
          )
        : null;
    final viewport = CanvasViewport(ref.watch(viewportProvider));
    ref.listen(cameraGlideProvider, (_, glide) {
      if (glide != null) {
        _startGlide(glide);
      }
    });
    // Whatever moved the camera since — a scroll, Fit, a new document —
    // is where it is now.
    if (_glide case final glide? when glide.to != viewport.state) {
      _glide = null;
      _glideClock.stop();
    }
    // The tool revision bumps on every accepted input, so in-progress
    // markers rebuild as the user collects.
    final tool = ref.watch(toolProvider).tool;
    // The pulse runs exactly while a proof step is being read. Driving
    // it here rather than in a listener keeps it a function of the
    // watched state — there is no order in which the controller and the
    // painter can disagree about whether anything is highlighted.
    final proofReading = ref.watch(proofHighlightProvider);
    // A point the prover invented is in no construction, so nothing else
    // moves it with its parents. This build runs on every drag frame.
    proofReading?.refreshDetached(
      (object) =>
          identical(constructionState.construction.byId(object.id), object),
    );
    final highlightedIds = proofReading?.statementPointIds ?? const <String>{};
    final canvasColors = Theme.of(context).extension<CanvasColors>();
    if (proofReading == null) {
      _highlightPulse.stop();
    } else if (!_highlightPulse.isAnimating) {
      _highlightPulse.repeat(reverse: true);
    }

    return Listener(
      onPointerDown: _handlePointerDown,
      onPointerUp: _handlePointerLift,
      onPointerCancel: _handlePointerCancelled,
      onPointerPanZoomStart: (_) => _panZoomPointers += 1,
      onPointerPanZoomEnd: (_) =>
          _panZoomPointers = math.max(0, _panZoomPointers - 1),
      onPointerSignal: _handlePointerSignal,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Default .start drag behavior: the band/drag anchor comes from
        // the Listener's _firstDown (the recognizer never reports the
        // pre-slop down position), and .start keeps details.scale
        // baselined at acceptance so a pinch can't open with a jump.
        onTapUp: (details) =>
            _handleTap(ref, viewport, details.localPosition, details.kind),
        // Long-press = the touch shift-click: toggles the hit object in
        // the selection set (the Phase 26 convention). Registered only in
        // move/select mode — with a tool active the recognizer must not
        // enter the arena, or a slow tap mid-collection would be
        // swallowed instead of reaching onTapUp. Nor while the next drag
        // is a box: a finger that rests before it moves is still drawing.
        onLongPressStart: tool == null && !ref.watch(boxSelectProvider)
            ? (details) => _handleLongPress(viewport, details.localPosition)
            : null,
        onScaleStart: (details) => _scaleStart(viewport, details),
        onScaleUpdate: (details) => _scaleUpdate(viewport, details),
        onScaleEnd: (details) => _scaleEnd(viewport, details),
        child: CustomPaint(
          painter: GeometryPainter(
            construction: constructionState.construction,
            viewport: CanvasViewport(_shownCamera(viewport.state)),
            revision: constructionState.revision,
            defaultColor: Theme.of(context).colorScheme.primary,
            selectionColor: Theme.of(context).colorScheme.tertiary,
            selectedIds: ref.watch(selectionProvider),
            highlightedIds: highlightedIds,
            highlightColor: canvasColors?.absolute ?? const Color(0xFFB26A00),
            proofReading: proofReading,
            proofMarkStyle: proofReading == null
                ? null
                : ProofMarkStyle(
                    first: canvasColors?.absolute ?? const Color(0xFFB26A00),
                    second:
                        canvasColors?.proofSecond ?? const Color(0xFFAD1457),
                    backing: Theme.of(context).scaffoldBackgroundColor,
                  ),
            proofCitedColor: Theme.of(context).colorScheme.onSurfaceVariant,
            highlightPulse: _highlightPulse,
            previewMarkers: tool is ToolInputPreview
                ? tool.previewPositions
                : const [],
            previewSpaceMarkers: tool is SpacePointPreview
                ? tool.previewSpacePositions
                : const [],
            // An adapter the tool was handed stands for its source, which
            // is the object the user tapped and the one to halo.
            // And the point the last tap took from behind a solid, also
            // when that tap finished what was being built.
            previewObjectIds: {
              if (tool is ToolInputPreview)
                for (final id in tool.previewObjectIds)
                  ref.read(toolProvider.notifier).previewSourceId(id),
              ?ref.read(toolProvider.notifier).tookHidden?.id,
            },
            labelDragPreview: switch (_labelDrag) {
              null => null,
              final drag => (id: drag.id, offset: drag.offset),
            },
            showHidden: _revealsHidden(tool),
            liftHandleEnabled: _liftOffered(
              tool,
              constructionState.construction,
            ),
            markerHandleEnabled: tool == null,
            activePlaneId: activeNow?.id,
            activePlane: activeNow,
            showAxes: ref.watch(documentSettingsProvider).showAxes,
            showGrid: ref.watch(documentSettingsProvider).showGrid,
            // Theme-less hosts (bare-widget tests) keep the painter's
            // built-in light colors.
            axisColor:
                Theme.of(context).extension<CanvasColors>()?.axis ??
                const Color(0xFF757575),
            gridColor:
                Theme.of(context).extension<CanvasColors>()?.grid ??
                const Color(0xFFE3E6EA),
            absoluteColor:
                Theme.of(context).extension<CanvasColors>()?.absolute ??
                const Color(0xFFB26A00),
            absoluteOutsideColor:
                Theme.of(context).extension<CanvasColors>()?.absoluteOutside ??
                const Color(0x40B26A00),
          ),
          foregroundPainter: _MarqueePainter(
            band: _band,
            color: Theme.of(context).colorScheme.tertiary,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  /// Figma-style pointer-signal mapping (decided in Phase 14, see DECISIONS):
  /// plain scroll = pan (a trackpad two-finger swipe pans naturally),
  /// pinch = zoom about the cursor (the web engine synthesizes a
  /// [PointerScaleEvent] from a browser pinch's ctrl-flagged wheel event),
  /// and a *physical* `Ctrl`/`Cmd` + scroll = zoom too, so mouse users
  /// keep a wheel zoom. Registered through the [PointerSignalResolver] so
  /// a scrollable ancestor and the canvas can't both consume one event.
  void _handlePointerSignal(PointerSignalEvent event) {
    switch (event) {
      case PointerScaleEvent():
        GestureBinding.instance.pointerSignalResolver.register(event, (event) {
          final pinch = event as PointerScaleEvent;
          final viewport = CanvasViewport(ref.read(viewportProvider));
          ref
              .read(viewportProvider.notifier)
              .set(viewport.zoomedAbout(pinch.localPosition, pinch.scale));
        });
      case PointerScrollEvent():
        GestureBinding.instance.pointerSignalResolver.register(event, (event) {
          final scroll = event as PointerScrollEvent;
          final viewport = CanvasViewport(ref.read(viewportProvider));
          final keyboard = HardwareKeyboard.instance;
          if (keyboard.isAltPressed) {
            // Alt/Option + scroll rotates about the cursor (Phase 43b) —
            // the desktop stand-in for the touch twist, since browsers
            // never expose a trackpad rotate gesture. Scroll-up turns
            // counterclockwise, mirroring scroll-up-zooms-in. (Shift
            // can't be the modifier: browsers turn Shift+wheel into
            // horizontal deltas.)
            final under = viewport.spaceUnder(scroll.localPosition);
            ref
                .read(viewportProvider.notifier)
                .set(
                  CanvasViewport.pinning(
                    world: Vec2(under.x, under.y),
                    worldZ: under.z,
                    focal: scroll.localPosition,
                    scale: viewport.state.scale,
                    rotation:
                        viewport.state.rotation -
                        scroll.scrollDelta.dy *
                            GeometryCanvas.scrollRotatePerPixel,
                    tilt: viewport.state.tilt,
                  ),
                );
            _scheduleWheelRotateSettle(scroll.localPosition);
          } else if (keyboard.isControlPressed || keyboard.isMetaPressed) {
            final factor = math.exp(
              -scroll.scrollDelta.dy * GeometryCanvas.scrollZoomPerPixel,
            );
            ref
                .read(viewportProvider.notifier)
                .set(viewport.zoomedAbout(scroll.localPosition, factor));
          } else {
            // Content moves *against* the scroll delta (pannedByScreen is
            // content-follows) — wheel-down scrolls the canvas up like a
            // document, and a natural-scrolling trackpad's content follows
            // the fingers.
            ref
                .read(viewportProvider.notifier)
                .set(viewport.pannedByScreen(-scroll.scrollDelta));
          }
        });
      default:
        return;
    }
  }

  bool get _spaceHeld => HardwareKeyboard.instance.logicalKeysPressed.contains(
    LogicalKeyboardKey.space,
  );

  @override
  void dispose() {
    _wheelRotateSettle?.cancel();
    _highlightPulse.dispose();
    _glideClock.dispose();
    super.dispose();
  }

  void _scheduleWheelRotateSettle(Offset focal) {
    _wheelRotateSettle?.cancel();
    _wheelRotateSettle = Timer(GeometryCanvas.wheelRotateSettleDelay, () {
      if (mounted) {
        _settleRotationAbout(focal);
      }
    });
  }

  void _handlePointerDown(PointerDownEvent event) {
    // The press means what is under it at the camera it will act on.
    _endGlide();
    _downPointers += 1;
    if (_downPointers == 1) {
      // A first pointer is a new gesture. The recognizer does not say so
      // when the last finger of a pinch lifts without having moved: it had
      // ended with the other finger, and never started again.
      _navLatched = false;
      _firstDown = event.localPosition;
      _firstDownKind = event.kind;
    }
  }

  void _handlePointerLift(PointerUpEvent event) {
    _downPointers = math.max(0, _downPointers - 1);
    if (_downPointers == 0) {
      _firstDown = null;
    }
  }

  /// The system revoked the pointer (palm rejection, an OS gesture, a
  /// route change). The scale recognizer folds this into a plain end,
  /// so the rollback has to happen here: a cancelled gesture must never
  /// commit its band or drag. The recognizer's trailing onEnd then finds
  /// nothing left to commit, which is exactly right.
  void _handlePointerCancelled(PointerCancelEvent event) {
    _downPointers = math.max(0, _downPointers - 1);
    if (_downPointers == 0) {
      _firstDown = null;
    }
    _panCancel();
  }

  /// One scale gesture per pointer configuration: the recognizer ends and
  /// restarts whenever a finger is added or removed, so [details] has a
  /// stable pointerCount. Two fingers or a held space bar navigate the
  /// viewport; a plain single pointer is the Phase 7 band/drag.
  void _scaleStart(CanvasViewport viewport, ScaleStartDetails details) {
    if (details.pointerCount >= 2 || _navLatched || _spaceHeld) {
      _navLatched = true;
      // A pending wheel-rotation settle must not fire mid-gesture and
      // fight the baseline solve.
      _wheelRotateSettle?.cancel();
      final current = CanvasViewport(ref.read(viewportProvider));
      _nav = _NavBaseline(
        startScale: current.state.scale,
        startRotation: current.state.rotation,
        startTilt: current.state.tilt,
        fixedWorld: current.spaceUnder(details.localFocalPoint),
        // Twist mounts for gestures that carry real rotation data:
        // touch (Phase 43) and native trackpad pan-zoom (Phase 43b —
        // macOS folds the trackpad rotate gesture into PointerPanZoom).
        // Two *mouse* pointers stay inert.
        twist: _firstDownKind == PointerDeviceKind.touch || _panZoomPointers > 0
            ? TwistGate()
            : null,
      );
      return;
    }
    // Anchor at the recorded down position, not the acceptance focal —
    // otherwise the band's fixed corner (and the drag's hit test) sit
    // ~18 px of slop away from where the user grabbed.
    _panStart(viewport, _firstDown ?? details.localFocalPoint);
  }

  void _scaleUpdate(CanvasViewport viewport, ScaleUpdateDetails details) {
    final nav = _nav;
    if (nav == null) {
      _panUpdate(viewport, details.localFocalPoint);
      return;
    }
    // Zoom, pan and twist in one solve: the world point under the
    // baseline focal stays glued to the (possibly moving) focal.
    // details.scale == 1 for a single-pointer space-drag, which reduces
    // this to a pure pan. The recognizer reports rotation
    // positive-clockwise (screen y-down); the view state is
    // positive-counterclockwise, hence the negation.
    nav.lastFocal = details.localFocalPoint;
    ref
        .read(viewportProvider.notifier)
        .set(
          CanvasViewport.pinning(
            world: Vec2(nav.fixedWorld.x, nav.fixedWorld.y),
            worldZ: nav.fixedWorld.z,
            focal: details.localFocalPoint,
            scale: nav.startScale * details.scale,
            rotation:
                nav.startRotation - (nav.twist?.applied(details.rotation) ?? 0),
            tilt: nav.startTilt,
          ),
        );
  }

  /// pointerCount > 0 means fingers are still down — the recognizer is
  /// reconfiguring (a finger joined or left), not finishing. A band or
  /// drag interrupted that way is cancelled, never committed: the user
  /// pivoted to navigation, and committing a half-band would surprise.
  void _scaleEnd(CanvasViewport viewport, ScaleEndDetails details) {
    final nav = _nav;
    if (nav != null) {
      _nav = null;
      if (details.pointerCount == 0) {
        _navLatched = false;
        _settleRotationAbout(nav.lastFocal);
      }
      return;
    }
    if (details.pointerCount > 0) {
      _panCancel();
      return;
    }
    _panEnd(viewport);
  }

  /// End-of-rotation settle, shared by the touch twist (on gesture end)
  /// and Alt+scroll (after the wheel quiet period): normalize the view
  /// angle and snap a nearly-level state back to exactly 0 — about
  /// [focal], so the content pivots in place instead of swinging around
  /// the canvas origin.
  void _settleRotationAbout(Offset? focal) {
    final current = ref.read(viewportProvider);
    final settled = TwistGate.settled(current.rotation);
    if (settled == current.rotation) {
      return;
    }
    final viewport = CanvasViewport(current);
    if (viewport.isTilted) {
      ref
          .read(viewportProvider.notifier)
          .set(
            viewport.orbitedAbout(
              viewport.spaceUnder(focal ?? Offset.zero),
              rotation: settled,
              tilt: current.tilt,
            ),
          );
      return;
    }
    ref
        .read(viewportProvider.notifier)
        .set(
          focal == null
              ? ViewportState(
                  pan: current.pan,
                  scale: current.scale,
                  rotation: settled,
                )
              : CanvasViewport.pinning(
                  world: viewport.screenToWorld(focal),
                  focal: focal,
                  scale: current.scale,
                  rotation: settled,
                ),
        );
  }

  /// A drag in move/select mode: starting over a label moves the label,
  /// starting over an object moves it (the drag session lives in
  /// `toolProvider`), starting over empty canvas opens a rubber band.
  /// With a tool active the pan is ignored.
  ///
  /// In the space view the two exits that do nothing useful to a turned
  /// figure — the ignored pan and the rubber band — start an orbit. A box
  /// there is asked for with the Select button (intent 018), and then it
  /// starts wherever the pointer went down: planes and solids leave little
  /// of the canvas empty.
  void _panStart(CanvasViewport viewport, Offset screen) {
    if (ref.read(boxSelectProvider)) {
      _startBand(screen);
      return;
    }
    final spaceView = ref.read(spaceViewProvider);
    if (ref.read(toolProvider).tool != null) {
      if (spaceView) {
        _startOrbit(screen);
      }
      return;
    }
    final construction = ref.read(constructionProvider).construction;
    // The lift handle first: it floats off its point, over whatever is
    // behind it, and it is what the user reached for.
    final handle = _liftHandleAt(viewport, screen);
    if (handle != null) {
      final point = construction.byId(handle.pointId);
      if (point is Liftable &&
          ref.read(toolProvider.notifier).startLift(point)) {
        _lift = (handle: handle, start: screen, startHeight: point.height);
      }
      return;
    }
    // The marker handle next, for the same reason: labels, points and
    // lines run close by it.
    final marker = _markerHandleAt(viewport, screen);
    if (marker != null) {
      _marker = (
        handle: marker,
        start: screen,
        session: ref.read(attributeSessionProvider.notifier).begin(
          MarkerHandle,
          [marker.angleId],
        ),
      );
      return;
    }
    // Null while the base plane is too close to edge-on to pick: then
    // nothing on it can be grabbed, and the drag falls through to orbit.
    final world = viewport.pickBasePlane(screen);
    // Labels first — a label deliberately floats *off* its geometry, so
    // the geometry hit test below can never reach it. Reverse insertion
    // order picks the topmost of overlapping labels, like the painter's
    // z-order.
    for (final object in construction.objects.toList().reversed) {
      final rect = labelScreenRect(object, viewport);
      if (rect == null ||
          !rect.inflate(GeometryCanvas.labelGrabSlackPx).contains(screen)) {
        continue;
      }
      // A text's label *is* its body: grabbing it anywhere moves the
      // world anchor (free placement, no radial clamp) instead of the
      // caption offset — captions ride another object's anchor, a text
      // owns its own.
      if (object is GeoText) {
        if (world != null) {
          ref.read(toolProvider.notifier).startDrag(object, world);
        }
        return;
      }
      setState(() {
        _labelDrag = _LabelDrag(
          id: object.id,
          grab: screen,
          startOffset: Offset(
            object.attributes.labelDx,
            object.attributes.labelDy,
          ),
        );
      });
      return;
    }
    // With the space view on, the base plane seen edge-on stops nothing
    // but picks *on the base plane*: a point in another plane is still
    // there to be grabbed, and its drag reads its own plane.
    final hit = world == null && !spaceView
        ? null
        : _hitsAt(
            construction,
            viewport,
            screen,
            world ?? Vec2.zero,
            _firstDownKind,
          ).firstOrNull;
    if (hit is PointOnObject && hit.onSpaceLine) {
      // A point glued to an edge of space slides along the edge as it
      // is drawn (intent 004, milestone 3): the pointer's travel along
      // the edge's screen image is the change in its parameter. Read
      // against the image as it was when grabbed, like the lift.
      final host = hit.curve;
      final axis = host is GeoLine ? spaceLineScreenAxis(viewport, host) : null;
      final notifier = ref.read(toolProvider.notifier);
      if (axis != null && notifier.startSpaceSlide(hit)) {
        _slide = (
          perUnit: axis.perUnit,
          start: screen,
          startParameter: notifier.spaceSlide!.startParameter,
        );
        return;
      }
      // Seen end-on: the drag turns the camera, as for an edge-on plane.
    } else if (hit is PointOnSphere) {
      // A point glued to a sphere moves over it, on the side it is on
      // (intent 022). Ahead of the general drag, which would carry the
      // sphere's own points: this one is not moved by moving them.
      final ball = hit.sphere.sphere3;
      final at = hit.spacePosition;
      if (ball != null &&
          at != null &&
          ref.read(toolProvider.notifier).startSphereSlide(hit)) {
        _sphereSlide = (
          sphere: hit.sphere,
          near: (at - ball.centre).dot(viewport.towardsViewer) >= 0,
          lead: viewport.spaceToScreen(at) - screen,
        );
        return;
      }
    } else if (hit is PointOnSide) {
      // A point glued to the side of a cone or a cylinder moves over it,
      // on the part it is on (intent 030). Ahead of the general drag,
      // which would carry the solid's own points.
      final shape = hit.shape;
      final at = hit.spacePosition;
      if (shape != null &&
          at != null &&
          ref.read(toolProvider.notifier).startSideSlide(hit)) {
        _sideSlide = (
          solid: hit.solid,
          facing:
              shape
                  .sideNormal(hit.parameter.angle)
                  .dot(viewport.towardsViewer) >=
              0,
          lead: viewport.spaceToScreen(at) - screen,
        );
        return;
      }
    } else if (hit != null) {
      // A drag moves free points in the coordinates of their own plane
      // (intent 004, milestone 2), so the pointer is read on that plane
      // for the whole gesture — and at the point's height, for a lifted
      // point, which is dragged parallel to its plane. An object whose
      // free points lie in more than one plane has no such plane and
      // does not drag as a whole.
      final frame = _dragFrameFor(hit);
      if (frame == null) {
        return;
      }
      _dragView = identical(frame, PlaneFrame.base)
          ? null
          : PlaneViewport(viewport, frame);
      _dragHeight = hit is FreePoint ? hit.height : 0;
      final grab = (_dragView ?? viewport).pickBasePlane(
        screen,
        height: _dragHeight,
      );
      // May refuse (derived point): then the pan does nothing — starting
      // a band under an object the user visibly grabbed would surprise.
      if (grab != null) {
        ref
            .read(toolProvider.notifier)
            .startDrag(hit, grab, gridSnapStep: _gridSnapStep(viewport));
        return;
      }
      // The object's plane is seen edge-on: nothing in it can be moved
      // from here, and the drag turns the camera instead, which is how
      // the user gets to a view where it can.
    }
    if (spaceView) {
      _startOrbit(screen);
      return;
    }
    _startBand(screen);
  }

  void _startBand(Offset screen) => setState(() {
    _bandAnchor = screen;
    _band = Rect.fromPoints(screen, screen);
  });

  /// Whether the lift handle is offered: in the space view, with no tool
  /// active, in a Euclidean document (space is Euclidean; intent 004,
  /// milestone 2, requirement 17).
  bool _liftOffered(Tool? tool, Construction construction) =>
      tool == null &&
      construction.kernel.isDefault &&
      ref.read(spaceViewProvider);

  /// The lift handle under [screen], if one is offered and grabbed there.
  LiftHandle? _liftHandleAt(CanvasViewport viewport, Offset screen) {
    final construction = ref.read(constructionProvider).construction;
    if (!_liftOffered(ref.read(toolProvider).tool, construction)) {
      return null;
    }
    final handle = LiftHandle.forSelection(
      construction,
      ref.read(selectionProvider),
      viewport,
    );
    return handle != null && handle.grabs(screen) ? handle : null;
  }

  /// The marker handle under [screen], if one is offered and grabbed
  /// there: with no tool active, for a single selected angle.
  MarkerHandle? _markerHandleAt(CanvasViewport viewport, Offset screen) {
    if (ref.read(toolProvider).tool != null) {
      return null;
    }
    final handle = MarkerHandle.forSelection(
      ref.read(constructionProvider).construction,
      ref.read(selectionProvider),
      viewport,
    );
    return handle != null && handle.grabs(screen) ? handle : null;
  }

  /// The plane the tools work in: the active plane while the space view
  /// is on and that plane is still there and defined, else null — the
  /// base plane.
  GeoPlane? _activePlane(Construction construction) =>
      ref.read(spaceViewProvider)
      ? activePlaneOf(
          ref.read(activePlaneProvider),
          construction.objects,
          pending: ref.read(activePlaneProvider.notifier).pending,
        )
      : null;

  /// The coordinates a drag of [hit] moves its free points in: its own
  /// sheet's for a point, the common sheet of its free ancestors for
  /// anything else. Null when there is none — the ancestors lie in more
  /// than one plane, or the plane has collapsed.
  PlaneFrame? _dragFrameFor(GeoObject hit) {
    if (hit is GeoPoint) {
      return hit.sheet.exists ? hit.sheet.frame : PlaneFrame.base;
    }
    final sheets = {
      for (final point in freePointAncestors(
        hit is CompassCircle ? hit.center : hit,
      ))
        point.sheet,
    };
    return switch (sheets.length) {
      0 => PlaneFrame.base,
      1 => sheets.single.frame,
      _ => null,
    };
  }

  /// Every object under the pointer, best first.
  ///
  /// In the plan view this is the world-space test on the base-plane
  /// point [world], as it always was. In the space view the pointer is
  /// measured in pixels against each object's screen ink
  /// ([SpaceHitTester]): under a tilt a world radius is an ellipse on
  /// screen, and an object off the plane has no base-plane point at all.
  List<GeoObject> _hitsAt(
    Construction construction,
    CanvasViewport viewport,
    Offset screen,
    Vec2 world,
    PointerDeviceKind? kind, {
    bool includeHidden = false,
    List<GeoObject> offered = const [],
  }) {
    final thresholdPx = GeometryCanvas.hitThresholdFor(kind);
    // What a tool may take that is not an object yet (intent 020) is
    // tested beside the figure, last, as the latest made would be.
    final objects = offered.isEmpty
        ? construction.objects
        : [...construction.objects, ...offered];
    if (_measuredOnScreen(construction)) {
      return const SpaceHitTester().hitTestAll(
        objects,
        viewport,
        context.size ?? Size.zero,
        screen,
        thresholdPx,
        includeHidden: includeHidden,
      );
    }
    return const CanvasHitTester().hitTestAll(
      objects,
      world,
      viewport.hitRadius(thresholdPx),
      worldPerPx: viewport.screenToWorldLength(1),
      includeHidden: includeHidden,
    );
  }

  /// Whether taps and boxes are asked of what the screen shows, and not
  /// of base-plane coordinates: in the space view, and also with the view
  /// off while something is lifted. Seen from straight above it is still
  /// drawn, and must still be reachable.
  bool _measuredOnScreen(Construction construction) =>
      ref.read(spaceViewProvider) ||
      construction.objects.any((o) => o.isDefined && drawnInSpace(o));

  /// Opens an orbit at [screen] about the figure's centre, from the
  /// camera as it stands.
  void _startOrbit(Offset screen) {
    _wheelRotateSettle?.cancel();
    final current = CanvasViewport(ref.read(viewportProvider));
    _orbit = _OrbitBaseline(
      start: screen,
      camera: current,
      pivot: figurePivot(ref.read(constructionProvider).construction.objects),
    );
  }

  void _panUpdate(CanvasViewport viewport, Offset screen) {
    final orbit = _orbit;
    if (orbit != null) {
      // Dragging right carries the near side of the figure right, which
      // seen from above is a counterclockwise turn; dragging down brings
      // the top toward the viewer, a camera climbing to look from above.
      final travel = screen - orbit.start;
      ref
          .read(viewportProvider.notifier)
          .set(
            orbit.camera.orbitedAbout(
              orbit.pivot,
              rotation:
                  orbit.camera.state.rotation +
                  travel.dx * GeometryCanvas.orbitRadiansPerPixel,
              tilt:
                  (orbit.camera.state.tilt -
                          travel.dy * GeometryCanvas.orbitRadiansPerPixel)
                      .clamp(0.0, math.pi)
                      .toDouble(),
            ),
          );
      return;
    }
    final onSphere = _sphereSlide;
    if (onSphere != null) {
      // The pointer is a line along the view. Where it is over the
      // sphere the point is under it, on its own side; where it is not,
      // on the outline at the place nearest it (`Sphere3.pointUnder`).
      final at = onSphere.sphere.sphere3?.pointUnder(
        viewport.spaceUnder(screen + onSphere.lead),
        viewport.towardsViewer,
        near: onSphere.near,
      );
      if (at != null) {
        ref.read(toolProvider.notifier).updateSphereSlide(at);
      }
      return;
    }
    final onSide = _sideSlide;
    if (onSide != null) {
      // Under the pointer on the side, on its own part; past an end on
      // the rim, and off sideways on the outline
      // (`DiscSolidShape.sideUnder`).
      final at = switch (onSide.solid.shape) {
        final DiscSolidShape shape => shape.sideUnder(
          viewport.spaceUnder(screen + onSide.lead),
          viewport.towardsViewer,
          facing: onSide.facing,
        ),
        _ => null,
      };
      if (at != null) {
        ref
            .read(toolProvider.notifier)
            .updateSideSlide(angle: at.angle, along: at.along);
      }
      return;
    }
    final slide = _slide;
    if (slide != null) {
      final travel = screen - slide.start;
      ref
          .read(toolProvider.notifier)
          .updateSpaceSlide(
            slide.startParameter +
                (travel.dx * slide.perUnit.dx + travel.dy * slide.perUnit.dy) /
                    slide.perUnit.distanceSquared,
          );
      return;
    }
    final lift = _lift;
    if (lift != null) {
      // Measured from the gesture's start against the handle as it was
      // then: the axis and the pixels per unit do not change while the
      // camera is still, and the grip moving with the point must not
      // feed back into the reading.
      ref
          .read(toolProvider.notifier)
          .updateLift(
            lift.handle.heightAt(
              screen,
              start: lift.start,
              startHeight: lift.startHeight,
            ),
          );
      return;
    }
    final marker = _marker;
    if (marker != null) {
      // Against the handle as it was grabbed, like the lift.
      final radius = marker.handle.radiusAt(screen, start: marker.start);
      ref
          .read(attributeSessionProvider.notifier)
          .update(
            marker.session,
            (_, attributes) => attributes.copyWith(angleMarkerRadius: radius),
          );
      return;
    }
    final labelDrag = _labelDrag;
    if (labelDrag != null) {
      setState(() => _labelDrag = labelDrag.movedTo(screen));
      return;
    }
    final anchor = _bandAnchor;
    if (anchor != null) {
      setState(() => _band = Rect.fromPoints(anchor, screen));
      return;
    }
    final dragView = _dragView;
    if (dragView == null) {
      ref
          .read(toolProvider.notifier)
          .updateDrag(
            viewport.screenToWorld(viewport.footScreen(screen, _dragHeight)),
          );
      return;
    }
    // The plane was captured when the drag began; the camera does not
    // move during one, and the plane does not move under a drag of a
    // point that lies in it.
    final at = PlaneViewport(
      viewport,
      dragView.frame,
    ).pickBasePlane(screen, height: _dragHeight);
    if (at != null) {
      ref.read(toolProvider.notifier).updateDrag(at);
    }
  }

  /// End-of-orbit settle: the azimuth as a twist settles it, and a tilt
  /// within the same threshold of straight down, edge-on or straight up
  /// lands exactly there — so "back to the plan view" is reachable by
  /// hand, and a tilt of 1e-3 never leaves the planar painter switched
  /// off for a picture indistinguishable from it.
  void _settleOrbit(_OrbitBaseline orbit) {
    final current = ref.read(viewportProvider);
    var tilt = current.tilt;
    for (final rest in const [0.0, math.pi / 2, math.pi]) {
      if ((tilt - rest).abs() <= TwistGate.snapThreshold) {
        tilt = rest;
      }
    }
    final rotation = TwistGate.settled(current.rotation);
    if (tilt == current.tilt && rotation == current.rotation) {
      return;
    }
    ref
        .read(viewportProvider.notifier)
        .set(
          CanvasViewport(current)
              .orbitedAbout(orbit.pivot, rotation: rotation, tilt: tilt),
        );
  }

  void _panEnd(CanvasViewport viewport) {
    final orbit = _orbit;
    if (orbit != null) {
      _orbit = null;
      if (ref.read(viewportProvider) != orbit.camera.state) {
        ref.read(orbitHintProvider.notifier).learned();
      }
      _settleOrbit(orbit);
      return;
    }
    final marker = _marker;
    if (marker != null) {
      _marker = null;
      ref.read(attributeSessionProvider.notifier).end(marker.session);
      return;
    }
    final labelDrag = _labelDrag;
    if (labelDrag != null) {
      setState(() => _labelDrag = null);
      final object = ref
          .read(constructionProvider)
          .construction
          .byId(labelDrag.id);
      final offset = labelDrag.offset;
      if (object == null || offset == labelDrag.startOffset) {
        return;
      }
      ref
          .read(commandStackProvider.notifier)
          .execute(
            ChangeAttributesCommand({
              object.id: object.attributes.copyWith(
                labelDx: offset.dx,
                labelDy: offset.dy,
              ),
            }),
          );
      return;
    }
    final band = _band;
    if (band == null) {
      _lift = null;
      _slide = null;
      _sphereSlide = null;
      _sideSlide = null;
      ref.read(toolProvider.notifier).endDrag();
      return;
    }
    setState(() {
      _band = null;
      _bandAnchor = null;
    });
    ref.read(boxSelectProvider.notifier).off();
    final construction = ref.read(constructionProvider).construction;
    ref.read(selectionProvider.notifier).selectMany([
      for (final object in _objectsIn(construction, viewport, band)) object.id,
    ], additive: HardwareKeyboard.instance.isShiftPressed);
  }

  /// The objects a finished [band] takes: those drawn wholly inside it.
  List<GeoObject> _objectsIn(
    Construction construction,
    CanvasViewport viewport,
    Rect band,
  ) {
    if (_measuredOnScreen(construction)) {
      return const SpaceHitTester().objectsWithin(
        construction.objects,
        viewport,
        context.size ?? Size.zero,
        band,
      );
    }
    // Containment is a screen-space predicate (Phase 43): under view
    // rotation the band's screen rect maps to a rotated world quad, so
    // "inside the band" must be judged where the band actually is —
    // inclusive on all edges, like the world-rect test always was. The
    // band frame's +x direction lies at world angle −rotation.
    bool within(Vec2 world) {
      final screen = viewport.worldToScreen(world);
      return screen.dx >= band.left &&
          screen.dx <= band.right &&
          screen.dy >= band.top &&
          screen.dy <= band.bottom;
    }

    return const CanvasHitTester().objectsContainedIn(
      construction.objects,
      within,
      cardinalAngle: -viewport.state.rotation,
    );
  }

  /// Which side of the active plane the camera is on: +1 for the side
  /// its normal points to. A solid rises on this side.
  static double _viewerSide(CanvasViewport viewport, GeoPlane? active) {
    final frame = active == null ? PlaneFrame.base : active.frame;
    if (frame == null) {
      return 1;
    }
    return viewport.depthOf(frame.origin + frame.normal) >=
            viewport.depthOf(frame.origin)
        ? 1
        : -1;
  }

  void _panCancel() {
    // An interrupted orbit keeps the camera where it got to, like an
    // interrupted pinch: it is view state, and there is nothing to undo.
    _orbit = null;
    _lift = null;
    _slide = null;
    _sphereSlide = null;
    _sideSlide = null;
    final marker = _marker;
    if (marker != null) {
      _marker = null;
      ref.read(attributeSessionProvider.notifier).cancel(marker.session);
    }
    ref.read(toolProvider.notifier).cancelDrag();
    setState(() {
      _band = null;
      _bandAnchor = null;
      _labelDrag = null;
    });
  }

  /// Long-press in move/select mode: toggles the topmost hit object in
  /// the selection — the multi-select path for pointers without a shift
  /// key. An empty-canvas long-press does nothing: clearing is the plain
  /// tap's job, and an accidental hold must not drop a built-up
  /// selection. Trade-off, documented here on purpose: while the
  /// recognizer is registered, holding still past the long-press timeout
  /// before dragging toggles instead of starting the object drag / band —
  /// drags that begin moving within the timeout are unaffected.
  void _handleLongPress(CanvasViewport viewport, Offset screen) {
    // A finger resting on the marker's grip before it drags must not
    // deselect the angle, which would take the grip away.
    if (_markerHandleAt(viewport, screen) != null) {
      return;
    }
    final world = viewport.pickBasePlane(screen);
    if (world == null && !ref.read(spaceViewProvider)) {
      return;
    }
    final construction = ref.read(constructionProvider).construction;
    final hit = _hitsAt(
      construction,
      viewport,
      screen,
      world ?? Vec2.zero,
      _firstDownKind,
    ).firstOrNull;
    if (hit == null) {
      return;
    }
    HapticFeedback.selectionClick();
    ref.read(selectionProvider.notifier).toggle(hit.id);
  }

  /// Brings the view to a circle or segment [tool] has just made with a
  /// typed size, when it came out as a dot or larger than the canvas
  /// (intent 025). [before] is what the construction held before the tap.
  /// The view is not part of the command: undo removes the object and
  /// leaves the view.
  void _showTypedSize(WidgetRef ref, Tool tool, Set<String> before) {
    final size = context.size;
    if (size == null) {
      return;
    }
    final made = ref
        .read(constructionProvider)
        .construction
        .objects
        .where((object) => !before.contains(object.id));
    Vec3? centre;
    double? measure;
    double? extent;
    if (tool is FixedLengthSegmentTool) {
      final segment = made.whereType<Segment>().firstOrNull;
      final from = segment?.point1.spacePosition;
      final to = segment?.point2.spacePosition;
      if (from != null && to != null) {
        centre = (from + to) / 2;
        measure = extent = from.distanceTo(to);
      }
    } else if (tool is FixedRadiusCircleTool ||
        tool is StatedRadiusCircleTool) {
      final circle = made.whereType<GeoCircle>().firstOrNull;
      final radius = circle?.circle?.radius;
      final at = switch (circle) {
        FixedRadiusCircle(:final center) => center.spacePosition,
        StatedRadiusCircle(:final center) => center.spacePosition,
        _ => null,
      };
      if (radius != null && at != null) {
        centre = at;
        measure = radius;
        extent = 2 * radius;
      }
    } else if (tool is FixedRadiusSphereTool) {
      final sphere = made.whereType<FixedRadiusSphere>().firstOrNull?.sphere3;
      if (sphere != null) {
        centre = sphere.centre;
        measure = sphere.radius;
        extent = 2 * sphere.radius;
      }
    }
    if (centre == null || measure == null || extent == null) {
      return;
    }
    final shown = viewShowingTypedSize(
      ref.read(viewportProvider),
      size,
      centre: centre,
      measure: measure,
      extent: extent,
    );
    if (shown != null) {
      ref.read(viewportProvider.notifier).set(shown);
    }
  }

  /// One Delete-tool tap: ask about the cascade first, then dispatch
  /// [input] through the normal tool funnel. The guards after the
  /// async gap keep a cancelled dialog — or a construction that lost
  /// the hit while the dialog was up — from putting an empty delete
  /// on the undo stack.
  Future<void> _tapDelete(WidgetRef ref, GeoObject hit, ToolInput input) async {
    if (!await confirmCascadeDelete(context, ref, [hit.id])) {
      return;
    }
    if (!mounted ||
        !ref.read(constructionProvider).construction.contains(hit.id)) {
      return;
    }
    ref.read(toolProvider.notifier).handleInput(input);
  }

  /// One text-tool tap: resolve the edit target (a hit text, or the
  /// topmost text whose label rect contains the tap — a text's body is
  /// its screen-sized label, draggable far from the world anchor), ask
  /// for content, then dispatch a *fresh* [ToolInput] through the tool
  /// funnel. The re-checks after the async gap keep a cancelled dialog —
  /// or a construction that lost the target while the dialog was up —
  /// from committing anything; the tool re-validates references itself
  /// and quietly ignores stale ones.
  Future<void> _tapText(
    WidgetRef ref,
    CanvasViewport viewport,
    Offset screen,
    ToolInput input,
  ) async {
    final construction = ref.read(constructionProvider).construction;
    var target = input.hit is GeoText ? input.hit as GeoText? : null;
    if (target == null) {
      for (final object in construction.objects.toList().reversed) {
        if (object is! GeoText) {
          continue;
        }
        final rect = labelScreenRect(object, viewport);
        if (rect != null &&
            rect.inflate(GeometryCanvas.labelGrabSlackPx).contains(screen)) {
          target = object;
          break;
        }
      }
    }
    String? validate(String content) {
      try {
        bindReferences(
          TextTemplate.parse(content).referenceNames,
          ref.read(constructionProvider).construction.objects,
        );
        return null;
      } on FormatException catch (e) {
        return e.message;
      }
    }

    final content = await askTextContent(
      context,
      initial: target is ExpressionText ? target.content : null,
      validate: validate,
    );
    if (content == null || !mounted) {
      return;
    }
    final fresh = ref.read(constructionProvider).construction;
    if (target != null && !fresh.contains(target.id)) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .handleInput(
          ToolInput(
            input.position,
            hit: target,
            objects: fresh.objects,
            text: content,
            absolute: fresh.kernel.absolute,
            frame: fresh.kernelFrame,
          ),
        );
  }

  /// Whether a solid is in front of [point] as the camera stands, by the
  /// rule the painter dashes an edge by (`hidersOf`).
  bool _isBehindSolid(
    Construction construction,
    CanvasViewport viewport,
    GeoPoint point,
  ) {
    final at = point.spacePosition;
    if (at == null) {
      return false;
    }
    final hiders = hidersOf(
      construction.objects,
      viewport,
      context.size ?? Size.zero,
    );
    final seenAt = viewport.spaceToScreen(at);
    final depth = viewport.depthOf(at);
    return hiders.all.any((hider) => hider.hides(seenAt, depth, hiders.margin));
  }

  void _handleTap(
    WidgetRef ref,
    CanvasViewport viewport,
    Offset screen,
    PointerDeviceKind? kind,
  ) {
    // A tap on the lift grip is not a tap on the canvas behind it: it
    // must not clear the selection that put the grip there. Nor is one on
    // the marker's.
    if (_liftHandleAt(viewport, screen) != null ||
        _markerHandleAt(viewport, screen) != null) {
      return;
    }
    // The base plane seen too close to edge-on cannot be picked: a tap
    // there would land tens of canvas widths away, so it lands nowhere.
    //
    // Read (not the build-time capture): the construction mutates between
    // rebuilds, and the hit test must see the tap-time state.
    final construction = ref.read(constructionProvider).construction;
    final tool = ref.read(toolProvider).tool;
    // A tool's tap lands in the active plane (intent 004, milestone 2),
    // in that plane's coordinates. A text is an annotation of the
    // document and stays on the base plane, and so does a tap with no
    // tool, which only selects.
    final active = tool == null || tool is TextTool
        ? null
        : _activePlane(construction);
    final activeView = active == null
        ? viewport
        : PlaneViewport(viewport, active.frame!);
    final picked = activeView.pickBasePlane(screen);
    // A tool's tap is a point of the active plane: seen edge-on there is
    // none, and the tap lands nowhere. A tap with no tool only selects,
    // and in the space view selecting is by what is drawn under the
    // pointer, not by a point of any plane — so a point can be selected,
    // and then lifted, in a view where its plane is a line.
    //
    // A tool's tap with no such point is still the tool's
    // (`ToolInput.placed`): a tool of space takes what is under the
    // pointer, and a tool that needed the point says why nothing
    // happened. Dropping the tap here left every tool dead in the Front
    // and Side views. A text has nowhere to go and is not asked for.
    if (picked == null &&
        (tool is TextTool || (tool == null && !ref.read(spaceViewProvider)))) {
      return;
    }
    final world = picked ?? Vec2.zero;
    final threshold = activeView.hitRadius(
      GeometryCanvas.hitThresholdFor(kind),
    );
    final hits = _hitsAt(
      construction,
      viewport,
      screen,
      world,
      kind,
      includeHidden: _revealsHidden(tool),
      // A tool that builds may build on a corner or a side of a section
      // (intent 020). One that only acts on what is tapped, and a tap
      // with no tool, see the figure as it is.
      offered:
          tool == null || (tool is ScopedTool && tool.scope == ToolScope.tapped)
          ? const []
          : offeredSectionParts(construction.objects),
    );
    final hit = hits.firstOrNull;
    if (tool != null) {
      // An active tool owns every tap — including ones it ignores, so a
      // stray tap mid-collection can't silently retarget the selection.
      final input = ToolInput(
        world,
        hit: hit,
        extraHits: hits.length > 1 ? hits.sublist(1) : const [],
        snapThreshold: threshold,
        objects: construction.objects,
        gridSnapStep: _gridSnapStep(viewport),
        viewExtent: viewport.screenToWorldLength(context.size?.width ?? 0),
        // The document's geometry, not a display setting: a tool that
        // snaps to a crossing writes a `branchIndex` into the file, and
        // that address is only meaningful against the absolute the
        // candidate list was filtered by (Phase 126).
        absolute: construction.kernel.absolute,
        frame: construction.kernelFrame,
        plane: active,
        spaceParameterOn: (line) =>
            spaceLineParameterAt(viewport, line, screen),
        viewerSide: _viewerSide(viewport, active),
        viewDirection: -viewport.towardsViewer,
        placed: picked != null,
        hitBehindSolid:
            hit is GeoPoint && _isBehindSolid(construction, viewport, hit),
        faceUnder: (solid) => screenInkOf(
          construction.objects,
          viewport,
          context.size ?? Size.zero,
          solid,
        ).faceAt(screen),
        surfacePointOn: (solid) => surfacePointUnder(
          construction.objects,
          viewport,
          context.size ?? Size.zero,
          solid,
          screen,
        ),
        spacePointOn: (plane) {
          final frame = plane == null ? PlaneFrame.base : plane.frame;
          final on = frame == null ? null : viewport.pickPlane(screen, frame);
          return on == null ? null : frame!.lift(on);
        },
      );
      if (tool is DeleteTool) {
        // Deleting cascades, and the cascade warning is a dialog — a
        // presentation concern the tool pipeline can't await. Pre-gate
        // here; the tool itself only ever emits the command.
        if (hit != null) {
          _tapDelete(ref, hit, input);
        }
        return;
      }
      if (tool is TextTool) {
        // The content dialog is a presentation concern too (the
        // DeleteTool precedent): collect the string here, then dispatch
        // a fresh ToolInput carrying it through the normal funnel.
        _tapText(ref, viewport, screen, input);
        return;
      }
      final before = {for (final object in construction.objects) object.id};
      final result = ref.read(toolProvider.notifier).handleInput(input);
      if (result is ToolCommitted) {
        _showTypedSize(ref, tool, before);
      }
      return;
    }
    // A measurement's body is its text, which is screen-sized and can be
    // dragged far from the world anchor the hit tester measures to — so
    // its label rect is checked before geometry, exactly like the label
    // drag in _panStart. Reverse insertion order picks the topmost of
    // overlapping texts. Other kinds keep label taps inert: their label
    // is a caption, not the object.
    var target = hit;
    for (final object in construction.objects.toList().reversed) {
      if (object is! GeoMeasurement && object is! GeoText) {
        continue;
      }
      final rect = labelScreenRect(object, viewport);
      if (rect != null &&
          rect.inflate(GeometryCanvas.labelGrabSlackPx).contains(screen)) {
        target = object;
        break;
      }
    }
    // A question being built takes the tap (Phase 160): the next slot
    // fills and the selection stays where it was — the slot carries the
    // order, and a selection that moved under every tap would re-target
    // the next tool invisibly. An empty tap still clears.
    if (target != null && ref.read(questionDraftProvider) != null) {
      ref.read(questionDraftProvider.notifier).tap(target);
      return;
    }
    final selection = ref.read(selectionProvider.notifier);
    if (target == null) {
      selection.clear();
    } else if (HardwareKeyboard.instance.isShiftPressed) {
      selection.toggle(target.id);
    } else {
      selection.select(target.id);
      // Tapping a plane is how it becomes the one the tools work in
      // (intent 004, milestone 2). Only a plain tap with no tool active:
      // a tap that belongs to a tool lands in the active plane and never
      // changes which plane that is, so it cannot mean two things where
      // patches overlap.
      if (target is GeoPlane && ref.read(spaceViewProvider)) {
        ref.read(activePlaneProvider.notifier).set(target.id);
      }
      // The circle two spheres meet in is the picture of the plane they
      // share, which is hidden: a tap on it is a tap on the plane
      // (intent 019).
      if (target is SphereMeetCircle && ref.read(spaceViewProvider)) {
        ref.read(activePlaneProvider.notifier).set(target.plane.id);
      }
      // A face of a solid is a plane to work in as well (milestone 3):
      // the one under the pointer nearest the viewer.
      if (target is GeoSolid && ref.read(spaceViewProvider)) {
        final face = screenInkOf(
          construction.objects,
          viewport,
          context.size ?? Size.zero,
          target,
        ).faceAt(screen);
        // A face in a sheet that exists (a cone's base, a cylinder's
        // near end) activates that sheet's plane, the base plane
        // included: what is drawn there next is drawn with the circle.
        final sheet = face == null ? null : target.faceSheet(face);
        if (sheet != null) {
          ref.read(activePlaneProvider.notifier).set(sheet.plane?.id);
        } else if (face != null) {
          ref
              .read(activePlaneProvider.notifier)
              .setFace(target, face, construction.objects);
        }
      }
    }
  }
}

/// One label drag: which label, where it was grabbed, and the offset it
/// started from. [movedTo] carries the pointer delta over to the offset,
/// clamped radially to [GeometryCanvas.labelOffsetMaxPx] so the label
/// stays around its parent's anchor.
class _LabelDrag {
  const _LabelDrag({
    required this.id,
    required this.grab,
    required this.startOffset,
    Offset? offset,
  }) : offset = offset ?? startOffset;

  final String id;
  final Offset grab;
  final Offset startOffset;
  final Offset offset;

  _LabelDrag movedTo(Offset screen) {
    var moved = startOffset + (screen - grab);
    final distance = moved.distance;
    if (distance > GeometryCanvas.labelOffsetMaxPx) {
      moved = moved * (GeometryCanvas.labelOffsetMaxPx / distance);
    }
    return _LabelDrag(
      id: id,
      grab: grab,
      startOffset: startOffset,
      offset: moved,
    );
  }
}

/// Reference frame of one viewport-navigation gesture: the scale and
/// rotation at gesture start, the world point under the starting focal
/// point, the twist gate (null while twisting is unavailable — non-touch
/// pointers), and the last focal seen — the pivot for the end-of-gesture
/// rotation settle.
class _NavBaseline {
  _NavBaseline({
    required this.startScale,
    required this.startRotation,
    required this.startTilt,
    required this.fixedWorld,
    this.twist,
  });

  final double startScale;
  final double startRotation;
  final double startTilt;
  final Vec3 fixedWorld;
  final TwistGate? twist;
  Offset? lastFocal;
}

/// Reference frame of one orbit: where the pointer went down, the camera
/// as it stood, and the point it turns about.
class _OrbitBaseline {
  const _OrbitBaseline({
    required this.start,
    required this.camera,
    required this.pivot,
  });

  final Offset start;
  final CanvasViewport camera;
  final Vec3 pivot;
}

/// The in-progress rubber band: a hairline outline over a translucent
/// fill, in screen coordinates (no viewport transform).
class _MarqueePainter extends CustomPainter {
  _MarqueePainter({required this.band, required this.color});

  final Rect? band;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final band = this.band;
    if (band == null) {
      return;
    }
    canvas.drawRect(band, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawRect(
      band,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_MarqueePainter oldDelegate) =>
      oldDelegate.band != band || oldDelegate.color != color;
}
