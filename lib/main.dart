import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'application/export/png_exporter.dart';
import 'application/object_ids.dart';
import 'application/persistence/apply_document.dart';
import 'application/persistence/construction_codec.dart';
import 'application/persistence/document_keeper.dart';
import 'application/persistence/document_link.dart';
import 'application/persistence/document_store.dart';
import 'application/persistence/file_io.dart';
import 'application/persistence/link_arrival.dart';
import 'application/persistence/restore_document.dart';
import 'application/persistence/stored_document.dart';
import 'application/providers/active_plane_provider.dart';
import 'application/providers/arriving_link_provider.dart';
import 'application/providers/attribute_session_provider.dart';
import 'application/providers/box_select_provider.dart';
import 'application/providers/camera_glide_provider.dart';
import 'application/providers/command_stack_provider.dart';
import 'application/providers/construction_provider.dart';
import 'application/providers/document_settings_provider.dart';
import 'application/providers/experimental_prover_provider.dart';
import 'application/providers/opens_empty_provider.dart';
import 'application/providers/preferences_provider.dart';
import 'application/providers/proof_walk_provider.dart';
import 'application/providers/question_draft_provider.dart';
import 'application/providers/selection_provider.dart';
import 'application/providers/space_view_provider.dart';
import 'application/providers/startup_notice_provider.dart';
import 'application/providers/theme_provider.dart';
import 'application/providers/tool_provider.dart';
import 'application/providers/viewport_provider.dart';
import 'domain/commands/change_attributes_command.dart';
import 'domain/construction/construction.dart';
import 'domain/construction/geo_object.dart';
import 'domain/construction/objects/centroid.dart';
import 'domain/construction/objects/circumcenter.dart';
import 'domain/construction/objects/incenter.dart';
import 'domain/construction/objects/inscribed_circle.dart';
import 'domain/construction/objects/nine_point_circle.dart';
import 'domain/construction/objects/orthocenter.dart';
import 'domain/construction/objects/parallel_line.dart';
import 'domain/construction/objects/perpendicular_line.dart';
import 'domain/projective/tracing/trace_diagnostics.dart';
import 'domain/tools/angle_bisector_tool.dart';
import 'domain/tools/angle_by_size_tool.dart';
import 'domain/tools/angle_tool.dart';
import 'domain/tools/area_tool.dart';
import 'domain/tools/bifocal_conic_tool.dart';
import 'domain/tools/conic_tool.dart';
import 'domain/tools/delete_tool.dart';
import 'domain/tools/distance_tool.dart';
import 'domain/tools/equilateral_triangle_macro_tool.dart';
import 'domain/tools/fixed_angle_line_tool.dart';
import 'domain/tools/fixed_length_segment_tool.dart';
import 'domain/tools/fixed_radius_circle_tool.dart';
import 'domain/tools/focal_conic_tool.dart';
import 'domain/tools/harmonic_conjugate_tool.dart';
import 'domain/tools/intersection_tool.dart';
import 'domain/tools/isosceles_trapezium_macro_tool.dart';
import 'domain/tools/isosceles_triangle_macro_tool.dart';
import 'domain/tools/kite_macro_tool.dart';
import 'domain/tools/line_distance_tool.dart';
import 'domain/tools/locus_tool.dart';
import 'domain/tools/midpoint_tool.dart';
import 'domain/tools/name_points_tool.dart';
import 'domain/tools/parallelogram_macro_tool.dart';
import 'domain/tools/plane_tool.dart';
import 'domain/tools/point_and_line_tool.dart';
import 'domain/tools/point_and_plane_tool.dart';
import 'domain/tools/point_tool.dart';
import 'domain/tools/polar_line_tool.dart';
import 'domain/tools/polygon_tool.dart';
import 'domain/tools/radical_axis_tool.dart';
import 'domain/tools/random_shape_stamp_tool.dart';
import 'domain/tools/ratio_apollonius_circle_tool.dart';
import 'domain/tools/rectangle_macro_tool.dart';
import 'domain/tools/regular_polygon_macro_tool.dart';
import 'domain/tools/regular_solid_tool.dart';
import 'domain/tools/rhombus_macro_tool.dart';
import 'domain/tools/right_trapezium_macro_tool.dart';
import 'domain/tools/right_triangle_macro_tool.dart';
import 'domain/tools/round_solid_tool.dart';
import 'domain/tools/scaled_compass_circle_tool.dart';
import 'domain/tools/section_tool.dart';
import 'domain/tools/slope_tool.dart';
import 'domain/tools/solid_tool.dart';
import 'domain/tools/sphere_tool.dart';
import 'domain/tools/square_macro_tool.dart';
import 'domain/tools/stated_radius_circle_tool.dart';
import 'domain/tools/surface_area_tool.dart';
import 'domain/tools/tangent_tool.dart';
import 'domain/tools/text_tool.dart';
import 'domain/tools/three_point_tool.dart';
import 'domain/tools/tool.dart';
import 'domain/tools/transform_object_tool.dart';
import 'domain/tools/trapezium_macro_tool.dart';
import 'domain/tools/triangle_center_tool.dart';
import 'domain/tools/triangle_circle_tool.dart';
import 'domain/tools/two_point_tool.dart';
import 'domain/tools/visibility_tool.dart';
import 'domain/tools/volume_tool.dart';
import 'presentation/canvas/active_plane_chip.dart' show ScopeRefusalHint;
import 'presentation/canvas/canvas_viewport.dart';
import 'presentation/canvas/copy_style_hint.dart';
import 'presentation/canvas/fit_viewport.dart';
import 'presentation/canvas/geometry_canvas.dart';
import 'presentation/canvas/label_declutter.dart';
import 'presentation/canvas/label_obstacles.dart';
import 'presentation/canvas/lifted_point_hint.dart';
import 'presentation/canvas/name_points_hint.dart';
import 'presentation/canvas/region_pick_overlay.dart';
import 'presentation/canvas/space_view.dart';
import 'presentation/canvas/trace_stats_overlay.dart';
import 'presentation/canvas/view_controls.dart';
import 'presentation/panels/attributes_inspector.dart';
import 'presentation/panels/delete_selection.dart';
import 'presentation/panels/export_dialog.dart';
import 'presentation/panels/geometry_menu.dart';
import 'presentation/panels/intersection_report.dart';
import 'presentation/panels/object_tree_panel.dart';
import 'presentation/panels/proof_panel.dart';
import 'presentation/panels/question_builder_bar.dart';
import 'presentation/panels/toolbar.dart';
import 'presentation/shortcuts/app_shortcuts.dart';
import 'presentation/shortcuts/cheat_sheet.dart';
import 'presentation/shortcuts/shortcut_table.dart';
import 'presentation/theme/app_theme.dart';

/// True on Android/iOS builds — the targets with OS chrome to hide and
/// notches to avoid. Web stays false even in a phone browser: the
/// browser owns its chrome.
bool get isMobileTarget =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

Future<void> main() async {
  // Before the binding: a link has to be out of the address by the time
  // Flutter reads it for a route. Kept here until there is a container.
  final arrivals = <String>[];
  var arrive = arrivals.add;
  listenForLinks((payload) => arrive(payload));
  WidgetsFlutterBinding.ensureInitialized();
  _armTraceDiagnostics();
  if (isMobileTarget) {
    // Every canvas pixel counts on a phone: hide the OS status bar
    // (swipe from the edge peeks it back, then it re-hides).
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  // Loaded once here so settings providers can read stored values
  // synchronously (see preferences_provider.dart).
  final preferences = await SharedPreferences.getInstance();
  // Built here and not by a ProviderScope, so that the tab's construction
  // is on it before the first frame (intent 012).
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
  );
  arrive = container.read(arrivingLinkProvider.notifier).arrive;
  arrivals.forEach(arrive);
  final store = platformDocumentStore();
  restoreDocument(container, store);
  final keeper = DocumentKeeper(container, store);
  // A refresh inside the keeper's rest would lose the last change. Neither
  // event is certain to come in every browser, so both are listened for.
  AppLifecycleListener(onHide: keeper.flush);
  onPageLeft(keeper.flush);
  runApp(
    UncontrolledProviderScope(container: container, child: const MainApp()),
  );
}

/// Points the tracing recorder at the console in debug and profile
/// builds (Phase 117c).
///
/// Armed rather than opt-in because the reports that matter are the ones
/// nobody thought to ask for: a frame slow enough to feel, or a frame
/// still running. Both stream out on their own, so reproducing a freeze
/// in `flutter run -d chrome` and copying the console is the whole
/// procedure. Quiet otherwise — an ordinary frame prints nothing.
///
/// Profile as well as debug, deliberately: on the web those two are
/// different compilers, not different flag sets — debug is DDC and
/// profile is optimized dart2js — so "is this the kernel or is this the
/// debug compiler?" is answered by running the same reproduction in
/// both and comparing these numbers. Instrumentation that only existed
/// in debug could not ask the question.
///
/// Release builds leave it disarmed.
void _armTraceDiagnostics() {
  if (kReleaseMode) {
    return;
  }
  TraceDiagnostics.sink = (String line) =>
      developer.log(line, name: 'regula.trace');
  TraceDiagnostics.enabled = true;
  if (kIsWeb && kDebugMode) {
    // Said once, up front, because it cost two sessions of hunting a
    // freeze that was not there. `flutter run -d chrome` compiles with
    // DDC, and on the kernel's complex arithmetic DDC measures ~25x
    // optimized dart2js (benchmark/run_locus_docs.sh, on the documents
    // that prompted this): a locus sweep that is 4 ms in a profile
    // build is 100-180 ms here, which presents as an app that crawls
    // and then wedges. Nothing about that is the engine.
    developer.log(
      'debug web build (DDC): kernel math runs ~25x slower than a '
      'profile build, so a heavy construction can crawl or appear to '
      'hang here and be fine in production. Judge performance with '
      '`flutter run -d chrome --profile`.',
      name: 'regula.trace',
    );
  }
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'regula',
      // The corner DEBUG banner costs canvas pixels on a phone and says
      // nothing the user can act on.
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      home: const EditorScreen(),
    );
  }
}

/// Canvas plus the app chrome: object tree, file menu, the
/// [GeometryToolbar] flyout groups, viewport buttons, theme toggle and
/// undo/redo. Tool builders live in `presentation/panels/toolbar.dart`;
/// the keyboard switch below reuses them so shortcuts and menu items
/// activate identical tools.
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  /// Object-tree visibility is ephemeral UI state (not undoable, not
  /// persisted), so it lives here rather than in a provider. Hidden by
  /// default: the tree is a secondary surface next to the canvas.
  bool _showObjectTree = false;

  /// Whether the `?` cheat-sheet overlay is up. Same ephemeral-UI
  /// reasoning as [_showObjectTree].
  bool _showCheatSheet = false;

  /// True while the export region-pick overlay owns the canvas. Ephemeral
  /// UI state like [_showCheatSheet]; while set, `_handleShortcut`
  /// swallows everything except Esc (which cancels back to the dialog).
  bool _pickingExportRegion = false;

  /// Whether the tracing debug overlay (Phase 116: per-drag-frame step
  /// counts) is up. Same ephemeral-UI reasoning as [_showObjectTree].
  bool _showTraceOverlay = false;

  /// Whether the style & properties panel is docked. Ephemeral UI state
  /// like [_showObjectTree], and hidden by default: it used to appear
  /// and disappear with the selection, which made a tap on the canvas
  /// resize the canvas.
  bool _showInspector = false;

  /// Whether the phone's proof sheet is up. The prover being on is the
  /// panel being open (intent 007), and on a phone the panel is a modal
  /// route, so this is what keeps a second sheet from stacking on it.
  bool _proofSheetOpen = false;

  /// Whether [_openArrivingLinks] is at work.
  bool _openingLinks = false;

  /// The last drag-selected export region (canvas screen coordinates) and
  /// the last-used export options — kept so the dialog reopens where the
  /// user left it, both after a region pick and across separate exports.
  Rect? _exportRegion;
  ExportOptions _exportOptions = const ExportOptions();

  /// The opening view this screen gave an empty sheet, while the sheet is
  /// still as it was opened; see [_followCanvas].
  ViewportState? _openedAt;

  /// Fit-to-viewport needs the canvas's laid-out size at tap time; the
  /// key reads it without threading sizes through providers.
  final GlobalKey _canvasKey = GlobalKey();

  /// Opens the compact-mode drawers from the overflow menu and the strip's
  /// style button — both live outside the Scaffold's own context.
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openEmptySheet();
      _showStartupNotice();
      _openArrivingLinks();
    });
    ref.listenManual(arrivingLinkProvider, (_, payload) {
      if (payload != null) {
        _openArrivingLinks();
      }
    });
  }

  /// Says what restoring the tab's construction left to say.
  void _showStartupNotice() {
    if (!mounted) {
      return;
    }
    switch (ref.read(startupNoticeProvider.notifier).take()) {
      case null:
        break;
      case StoredDocument(:final decoded):
        _reportRepair(decoded);
      case UnreadableDocument(:final text):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'The construction this tab was keeping could not be read.',
            ),
            // Long enough to be found: this is the only way to the copy.
            duration: const Duration(minutes: 1),
            showCloseIcon: true,
            action: SnackBarAction(
              label: 'Download it',
              onPressed: () => saveUnreadableDocument(text),
            ),
          ),
        );
    }
  }

  /// Where File > New puts the view: the opening view (intent 025).
  ViewportState _centeredViewport() {
    final size = _canvasKey.currentContext?.size;
    if (size == null) {
      return const ViewportState(scale: openingScale);
    }
    return openingView(size);
  }

  /// Gives a tab that starts empty the opening view. After the first
  /// frame, because the canvas has no size before it; `restoreDocument`
  /// says whether it is owed.
  void _openEmptySheet() {
    if (mounted && ref.read(opensEmptyProvider.notifier).take()) {
      _resetView();
      _openedAt = ref.read(viewportProvider);
    }
  }

  /// Keeps an untouched empty sheet's origin in the middle while the
  /// canvas changes size under it. The first frame is not always laid out
  /// at the size the page settles on (a phone's browser was seen giving
  /// 163 by 278 and then 400 by 752), and a window that is resized before
  /// anything is drawn should not leave the origin off to one side. It
  /// lets go at the first thing the user does to the view or the sheet.
  void _followCanvas() {
    final held = _openedAt;
    if (held == null || !mounted) {
      return;
    }
    final size = _canvasKey.currentContext?.size;
    if (ref.read(viewportProvider) != held ||
        !ref.read(constructionProvider).construction.isEmpty) {
      _openedAt = null;
    } else if (size != null) {
      final view = ref.read(spaceViewProvider)
          ? resetSpaceView(size)
          : openingView(size);
      if (view != held) {
        ref.read(viewportProvider.notifier).set(view);
        _openedAt = view;
      }
    }
  }

  Future<void> _newConstruction() async {
    final construction = ref.read(constructionProvider).construction;
    if (!construction.isEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('New construction'),
          content: const Text(
            'Discard the current construction? This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) {
        return;
      }
    }
    // A new document starts as the planar figure it is (intent 004).
    final viewport = _centeredViewport();
    applyDocument(
      ProviderScope.containerOf(context, listen: false),
      construction: Construction(),
      viewport: viewport,
    );
    _openedAt = viewport;
  }

  /// Tells the user what reading [decoded] had to repair, if anything.
  void _reportRepair(DecodedDocument decoded) {
    // The reader may have moved intersection points the file had
    // stacked on one crossing, and may have found some it could not
    // move. Both are invisible on the canvas — a re-pointed crossing
    // looks exactly like the one the user tapped — so they are said
    // out loud, in the same place a geometry switch says its own
    // re-addressing (Phase 126e). The kernel needs no separate apply:
    // it rides on `decoded.construction`, which the codec built with
    // it, and reading `decoded.kernel` here would be a second source.
    final repair = decodeRepairMessage(
      decoded,
      // Named rather than counted (Phase 131): the unrepairable half is
      // a defect the user has to *act* on, and "2 points are stacked"
      // is not something anyone can act on.
      names: {
        for (final object in decoded.construction.objects)
          object.id: object.attributes.name,
      },
    );
    if (repair != null) {
      showIntersectionReport(context, repair);
    }
  }

  Future<void> _openConstruction() async {
    try {
      final decoded = await openConstructionFile();
      if (decoded == null || !mounted) {
        return;
      }
      _showDecoded(decoded);
    } on FormatException catch (error) {
      await _showOpenError('Could not open file', error);
    }
  }

  /// Puts a document that came from outside, a file or a link, on screen.
  void _showDecoded(DecodedDocument decoded) {
    // The file carries no camera. A planar document opens in the
    // planar view; one with anything off the base plane opens in the
    // space view, tilted to the oblique preset about its figure, since
    // seen from straight above its heights are invisible.
    final inSpace = hasSpaceContent(decoded.construction.objects);
    applyDocument(
      ProviderScope.containerOf(context, listen: false),
      construction: decoded.construction,
      viewport: inSpace
          ? enterSpaceView(
              CanvasViewport(decoded.viewport),
              decoded.construction.objects,
            )
          : decoded.viewport,
      settings: decoded.settings,
      inSpace: inSpace,
    );
    _reportRepair(decoded);
  }

  Future<void> _showOpenError(String title, FormatException error) async {
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(error.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Opens the links that have reached this tab, one at a time: a second
  /// one may be pasted while the question about the first is up.
  Future<void> _openArrivingLinks() async {
    if (_openingLinks) {
      return;
    }
    _openingLinks = true;
    try {
      while (mounted) {
        final payload = ref.read(arrivingLinkProvider.notifier).take();
        if (payload == null) {
          return;
        }
        await _openLink(payload);
      }
    } finally {
      _openingLinks = false;
    }
  }

  Future<void> _openLink(String payload) async {
    try {
      // Read before the question, so that nobody is asked to give up a
      // construction for a link that turns out to be broken.
      final decoded = await decodeLinkPayload(payload);
      if (!mounted) {
        return;
      }
      if (!ref.read(constructionProvider).construction.isEmpty) {
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Open the link'),
            content: const Text(
              'Replace the construction in this tab with the one from the '
              'link? This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep mine'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Replace'),
              ),
            ],
          ),
        );
        if (replace != true || !mounted) {
          return;
        }
      }
      _showDecoded(decoded);
    } on FormatException catch (error) {
      await _showOpenError('Could not open link', error);
    }
  }

  /// File > Copy link.
  Future<void> _copyLink(Uri page) async {
    final link = await encodeDocumentLink(
      encodeDocument(
        ref.read(constructionProvider).construction,
        viewport: ref.read(viewportProvider),
        settings: ref.read(documentSettingsProvider),
      ),
      page: page,
    );
    if (!mounted) {
      return;
    }
    if (link == null) {
      _say(
        'This construction is too large for a link. Use File > Save and '
        'send the file.',
      );
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: link));
      if (mounted) {
        _say('Link copied. It holds the whole construction.');
      }
    } on Exception {
      // Some browsers only allow a copy in the very instant of a tap, and
      // making the link took longer. The button here is such a tap.
      if (mounted) {
        await _offerLink(link);
      }
    }
  }

  void _say(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _offerLink(String link) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Link to this construction'),
      content: SingleChildScrollView(child: SelectableText(link)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        TextButton(
          onPressed: () {
            unawaited(Clipboard.setData(ClipboardData(text: link)));
            Navigator.pop(context);
          },
          child: const Text('Copy'),
        ),
      ],
    ),
  );

  Future<void> _saveConstruction() => saveConstructionFile(
    ref.read(constructionProvider).construction,
    viewport: ref.read(viewportProvider),
    settings: ref.read(documentSettingsProvider),
  );

  /// Export flow: options dialog → (optionally a region-pick round trip
  /// via [_onExportRegionPicked]) → off-screen render → platform save.
  /// Read-only view work throughout — no `Command`, nothing undoable.
  Future<void> _exportPng() async {
    final size = _canvasKey.currentContext?.size;
    if (size == null) {
      return;
    }
    final objects = ref.read(constructionProvider).construction.objects;
    final settings = ref.read(documentSettingsProvider);
    final outcome = await showExportDialog(
      context,
      canvasSize: size,
      canFit: visibleWorldBounds(objects) != null,
      region: _exportRegion,
      initial: _exportOptions,
      hasBackgroundLayer: settings.showAxes || settings.showGrid,
    );
    if (outcome == null || !mounted) {
      return;
    }
    _exportOptions = outcome.options;
    switch (outcome) {
      case ExportRegionPickRequested():
        setState(() => _pickingExportRegion = true);
      case ExportConfirmed(:final options):
        await _runExport(options, size);
    }
  }

  void _onExportRegionPicked(Rect region) {
    setState(() {
      _pickingExportRegion = false;
      _exportRegion = region;
      _exportOptions = _exportOptions.copyWith(
        framing: ExportFramingChoice.region,
      );
    });
    _exportPng();
  }

  Future<void> _runExport(ExportOptions options, Size canvasSize) async {
    final construction = ref.read(constructionProvider).construction;
    final viewportState = ref.read(viewportProvider);
    final framing = switch (options.framing) {
      // Fit can be stale-selected against a construction that just went
      // empty; falling back beats surprising the user with an error.
      ExportFramingChoice.fitConstruction =>
        (ref.read(spaceViewProvider)
                ? fitConstructionFraming(
                    construction.objects,
                    canvasSize,
                    rotation: viewportState.rotation,
                    tilt: viewportState.tilt,
                  )
                : fitConstructionFraming(construction.objects, canvasSize)) ??
            currentViewFraming(viewportState, canvasSize),
      ExportFramingChoice.currentView => currentViewFraming(
        viewportState,
        canvasSize,
      ),
      ExportFramingChoice.region => regionFraming(
        viewportState,
        _exportRegion!,
      ),
    };
    final theme = Theme.of(context);
    // "As shown": the export renders the document's own toggles, gated
    // by the dialog's include checkbox.
    final settings = ref.read(documentSettingsProvider);
    final canvasColors = theme.extension<CanvasColors>();
    final bytes = await exportConstructionPng(
      construction,
      viewport: framing.viewport,
      logicalSize: framing.logicalSize,
      pixelRatio: options.scale.toDouble(),
      background: options.transparent ? null : theme.scaffoldBackgroundColor,
      defaultColor: theme.colorScheme.primary,
      showAxes: settings.showAxes && options.includeAxesGrid,
      showGrid: settings.showGrid && options.includeAxesGrid,
      axisColor: canvasColors?.axis ?? const Color(0xFF757575),
      gridColor: canvasColors?.grid ?? const Color(0xFFE3E6EA),
      absoluteColor: canvasColors?.absolute ?? const Color(0xFFB26A00),
      absoluteOutsideColor:
          canvasColors?.absoluteOutside ?? const Color(0x40B26A00),
    );
    await savePngBytes(bytes);
  }

  /// Frames the plane after a geometry switch (Phase 126).
  ///
  /// A hyperbolic document lives inside the unit circle, and the default
  /// scale is one pixel per world unit — so without this the whole plane
  /// is a two-pixel dot at the origin and the figure sits far outside it,
  /// which is where the mode looks like it does nothing. Euclidean and
  /// elliptic have no absolute to frame and leave the view alone: there
  /// is no privileged region in either, so moving the view would be
  /// arbitrary.
  void _frameAbsolute() {
    final size = _canvasKey.currentContext?.size;
    if (size == null) {
      return;
    }
    final framed = fittedToAbsolute(
      ref.read(constructionProvider).construction.kernel,
      size,
      rotation: ref.read(viewportProvider).rotation,
      tilt: ref.read(viewportProvider).tilt,
    );
    if (framed != null) {
      ref.read(viewportProvider.notifier).set(framed);
    }
  }

  void _fitConstruction() {
    final size = _canvasKey.currentContext?.size;
    if (size == null) {
      return;
    }
    final fitted = fittedViewport(
      ref.read(constructionProvider).construction.objects,
      size,
      // Fit frames, the compass levels (Phase 61): keep the view angle.
      rotation: ref.read(viewportProvider).rotation,
      tilt: ref.read(viewportProvider).tilt,
    );
    if (fitted != null) {
      ref.read(viewportProvider.notifier).set(fitted);
    }
  }

  /// Reset: the opening view, the origin in the middle of the canvas at
  /// [openingScale]. In the space view that is at the oblique preset,
  /// since the view stays a space view; and a hyperbolic document goes
  /// back to its absolute, which is where its plane is.
  void _resetView() {
    final size = _canvasKey.currentContext?.size;
    if (size == null) {
      return;
    }
    final inSpace = ref.read(spaceViewProvider);
    final framed = inSpace
        ? null
        : fittedToAbsolute(
            ref.read(constructionProvider).construction.kernel,
            size,
          );
    ref
        .read(viewportProvider.notifier)
        .set(framed ?? (inSpace ? resetSpaceView(size) : openingView(size)));
  }

  /// Activates a tool that builds in space (intent 004, milestone 2).
  /// Space is Euclidean, so in another geometry the shortcut does
  /// nothing; and a plane cannot be told from a parallelogram seen from
  /// straight above, so the space view comes on with the tool.
  void _activateSpaceTool(Tool Function() create) {
    if (!ref.read(constructionProvider).construction.kernel.isDefault) {
      return;
    }
    _enterSpaceView();
    ref.read(toolProvider.notifier).activate(create());
  }

  /// Turns the 3D view on if it is off.
  void _enterSpaceView() {
    if (!ref.read(spaceViewProvider)) {
      _toggleSpaceView();
    }
  }

  /// The 2D | 3D switch (intents 004, 009). On unlocks the camera and tilts it
  /// to the oblique view; off looks straight down again. Either way the
  /// figure stays where it was on screen.
  void _toggleSpaceView() {
    final on = !ref.read(spaceViewProvider);
    final current = CanvasViewport(ref.read(viewportProvider));
    final objects = ref.read(constructionProvider).construction.objects;
    ref.read(spaceViewProvider.notifier).set(on);
    if (!on) {
      // The planar view works in the base plane.
      ref.read(activePlaneProvider.notifier).set(null);
    }
    ref
        .read(cameraGlideProvider.notifier)
        .glideTo(
          on
              ? enterSpaceView(current, objects)
              : leaveSpaceView(current, objects),
          pivot: figurePivot(objects),
        );
  }

  void _applySpaceViewPreset(SpaceViewPreset preset) {
    final objects = ref.read(constructionProvider).construction.objects;
    ref
        .read(cameraGlideProvider.notifier)
        .glideTo(
          presetSpaceView(
            CanvasViewport(ref.read(viewportProvider)),
            objects,
            preset,
          ),
          pivot: figurePivot(objects),
        );
  }

  /// One-shot declutter (Phase 55): move every overlapped label to the
  /// clearest nearby spot — one batch [ChangeAttributesCommand], so one
  /// undo restores every label. Clean and manually-placed labels stay
  /// put; nothing to move is a silent no-op (no undo-stack noise).
  /// Shows the recorded trace diagnostics (Phase 117c) — the report the
  /// engine has been accumulating since launch — in a selectable,
  /// copyable dialog, and mirrors it to the console.
  ///
  /// The dialog exists because the console is not always reachable: on
  /// a wedged tab DevTools may be the only thing still responding, and
  /// on a merely-slow one the user should not have to open it at all.
  Future<void> _dumpTraceDiagnostics() async {
    final report = TraceDiagnostics.report();
    developer.log(report, name: 'regula.trace');
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Trace diagnostics'),
        content: SizedBox(
          width: 720,
          child: SingleChildScrollView(
            child: SelectableText(
              report,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              TraceDiagnostics.reset();
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: report)),
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _declutterLabels() {
    final size = _canvasKey.currentContext?.size;
    if (size == null) {
      return;
    }
    final construction = ref.read(constructionProvider).construction;
    final viewport = CanvasViewport(ref.read(viewportProvider));
    final scene = buildDeclutterScene(construction, viewport, size);
    final moved = declutterLabels(
      labels: scene.labels,
      rects: scene.rects,
      capsules: scene.capsules,
      canvas: Offset.zero & size,
      maxOffset: GeometryCanvas.labelOffsetMaxPx,
    );
    if (moved.isEmpty) {
      return;
    }
    ref
        .read(commandStackProvider.notifier)
        .execute(
          ChangeAttributesCommand({
            for (final entry in moved.entries)
              entry.key: construction
                  .byId(entry.key)!
                  .attributes
                  .copyWith(labelDx: entry.value.dx, labelDy: entry.value.dy),
          }),
        );
  }

  /// Zoom step per key press; scroll zoom is continuous, keys are not.
  static const double _keyZoomFactor = 1.2;

  /// Screen pixels per arrow-key viewport nudge.
  static const double _nudgeStep = 32;

  Offset? get _canvasCenter =>
      _canvasKey.currentContext?.size?.center(Offset.zero);

  void _zoomAboutCenter(double factor) {
    final center = _canvasCenter;
    if (center == null) {
      return;
    }
    final viewport = CanvasViewport(ref.read(viewportProvider));
    ref
        .read(viewportProvider.notifier)
        .set(viewport.zoomedAbout(center, factor));
  }

  /// Back to 100 %, which is the opening scale, keeping the world point
  /// at the canvas center fixed — unlike Reset, which also jumps the view
  /// back to the origin.
  void _zoomTo100() {
    final center = _canvasCenter;
    if (center == null) {
      return;
    }
    final viewport = CanvasViewport(ref.read(viewportProvider));
    ref
        .read(viewportProvider.notifier)
        .set(
          CanvasViewport.pinning(
            world: viewport.screenToWorld(center),
            focal: center,
            scale: openingScale,
            rotation: viewport.state.rotation,
          ),
        );
  }

  /// Arrow-key nudge with content semantics: pressing → moves the drawing
  /// right, matching the Phase 14 scroll mapping where every pan gesture
  /// moves content in the gesture's direction ([delta] is the *content*
  /// shift that [CanvasViewport.pannedByScreen] expects). Flipped from
  /// camera semantics in Session 21 — the trackpad pan made the old
  /// direction read as inverted.
  void _nudgeView(Offset delta) {
    final viewport = CanvasViewport(ref.read(viewportProvider));
    ref.read(viewportProvider.notifier).set(viewport.pannedByScreen(delta));
  }

  Future<void> _deleteSelectedObjects() {
    final construction = ref.read(constructionProvider).construction;
    final objects = [
      for (final id in ref.read(selectionProvider))
        if (construction.byId(id) case final GeoObject object) object,
    ];
    if (objects.isEmpty) {
      return Future.value();
    }
    return deleteSelectionWithConfirmation(context, ref, objects);
  }

  /// The hide/delete flyout's Delete item: activates the tap-driven
  /// [DeleteTool]. Activating with a selection deletes it first (same
  /// confirmation path as Del), then the tool stays active for
  /// tap-by-tap deleting — a cancelled dialog keeps delete mode, since
  /// that's what the press asked for. Activation goes first so a Phase
  /// 30b drag commit lands on the undo stack before the selection's
  /// delete. Leaving the mode follows the flyout precedent: double-click
  /// the group icon, Esc or `V`.
  void _activateDeleteTool() {
    ref.read(toolProvider.notifier).activate(const DeleteTool());
    _deleteSelectedObjects();
  }

  /// Hide (`H`): the current selection hides at once — one command,
  /// nothing on the stack when no selected object is visible — then the
  /// tool stays active for tap-by-tap hiding. The selection stays
  /// selected (Phase 7 precedent: the inspector/tree is the way back).
  /// Show/Hide (`Shift+H`) deliberately has no such on-activation
  /// action: toggling a mixed selection is ambiguous.
  void _activateHideTool() {
    ref.read(toolProvider.notifier).activate(VisibilityTool.hide());
    final construction = ref.read(constructionProvider).construction;
    final command = VisibilityTool.hideAll([
      for (final id in ref.read(selectionProvider))
        if (construction.byId(id) case final GeoObject object) object,
    ]);
    if (command != null) {
      ref.read(commandStackProvider.notifier).execute(command);
    }
  }

  /// Show/Hide (`Shift+H` and the hide/delete flyout): unlike Hide,
  /// deliberately no act-on-selection step — toggling a mixed selection
  /// is ambiguous.
  void _activateShowHideTool() {
    ref.read(toolProvider.notifier).activate(VisibilityTool.showHide());
  }

  Future<void> _activateSegmentRatioTool() async {
    final build = await askRatioBuilder(context);
    if (build == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(TwoPointTool(newId: newObjectId, build: build));
  }

  Future<void> _activateFocalConicTool() async {
    final eccentricity = await askEccentricity(context);
    if (eccentricity == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(
          FocalConicTool(newId: newObjectId, eccentricity: eccentricity),
        );
  }

  Future<void> _activateDilateTool() async {
    final ratio = await askDilationRatio(context);
    if (ratio == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(TransformObjectTool.dilate(newId: newObjectId, ratio: ratio));
  }

  Future<void> _activateRotateTool() async {
    final angle = await askRotationAngle(context);
    if (angle == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(TransformObjectTool.rotate(newId: newObjectId, angle: angle));
  }

  Future<void> _activateAngleBySizeTool() async {
    final angle = await askAngleSize(context);
    if (angle == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(AngleBySizeTool(newId: newObjectId, angle: angle));
  }

  Future<void> _activateNamePointsTool() async {
    final tool = await askNamePointsTool(context);
    if (tool == null) {
      return;
    }
    ref.read(toolProvider.notifier).activate(tool);
  }

  /// The dialog-then-activate shape of the constant tools (Phase 184):
  /// [ask] returns null on cancel or unusable input, and nothing happens.
  Future<void> _activateAfterAsking<T extends Object>(
    Future<T?> Function(BuildContext context) ask,
    Tool Function(T value) make,
  ) async {
    final value = await ask(context);
    if (value == null) {
      return;
    }
    ref.read(toolProvider.notifier).activate(make(value));
  }

  Future<void> _activateFixedRadiusCircleTool() async {
    final radius = await askCircleRadius(context);
    if (radius == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(FixedRadiusCircleTool(newId: newObjectId, radius: radius));
  }

  Future<void> _activateFixedLengthSegmentTool() async {
    final length = await askSegmentLength(context);
    if (length == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(FixedLengthSegmentTool(newId: newObjectId, length: length));
  }

  Future<void> _activateRegularPolygonTool() async {
    final sides = await askPolygonSideCount(context);
    if (sides == null) {
      return;
    }
    ref
        .read(toolProvider.notifier)
        .activate(
          RegularPolygonMacroTool(newId: newObjectId, sideCount: sides),
        );
  }

  /// The one undo entry point — the Ctrl/⌘ Z shortcut and the app-bar
  /// button both land here. Two-stage (Phase 59): pending tool input is
  /// consumed first; the stack pops only once the tool is idle.
  void _undo() {
    if (ref.read(toolProvider).tool?.hasPartialInput ?? false) {
      ref.read(toolProvider.notifier).resetInProgress();
    } else if (ref.read(commandStackProvider).canUndo) {
      ref.read(commandStackProvider.notifier).undo();
    }
  }

  /// The one exhaustive [AppAction] switch — a binding added to the
  /// table without behaviour here fails to compile.
  void _handleShortcut(AppAction action) {
    // The region-pick overlay owns the canvas: Esc cancels back to the
    // export dialog, every other shortcut is swallowed (activating a tool
    // or opening a file mid-pick would fight the overlay).
    if (_pickingExportRegion) {
      if (action == AppAction.cancelOrReturnToMoveSelect ||
          action == AppAction.returnToMoveSelect) {
        setState(() => _pickingExportRegion = false);
        _exportPng();
      }
      return;
    }
    // Any shortcut closes the cheat sheet. Esc *only* closes it — the
    // active tool survives, one Esc per surface — while a working
    // shortcut (it is a reference card, after all) also executes.
    if (_showCheatSheet && action != AppAction.toggleCheatSheet) {
      setState(() => _showCheatSheet = false);
      if (action == AppAction.cancelOrReturnToMoveSelect ||
          action == AppAction.returnToMoveSelect) {
        return;
      }
    }
    final tools = ref.read(toolProvider.notifier);
    // Two-stage cancel (Phase 59): while the active tool holds
    // partially-collected input, Esc and undo consume *that* first — the
    // tool stays active, the stack stays untouched — and only act at app
    // level on a second press. V stays a direct switch to move/select.
    final toolMidCollection =
        ref.read(toolProvider).tool?.hasPartialInput ?? false;
    switch (action) {
      case AppAction.cancelOrReturnToMoveSelect:
        // By name: with no tool active, deactivating tells nobody.
        ref.read(boxSelectProvider.notifier).off();
        if (toolMidCollection) {
          tools.resetInProgress();
        } else {
          tools.deactivate();
        }
      case AppAction.returnToMoveSelect:
        ref.read(boxSelectProvider.notifier).off();
        tools.deactivate();
      case AppAction.deleteSelection:
        _deleteSelectedObjects();
      case AppAction.undo:
        _undo();
      case AppAction.redo:
        if (ref.read(commandStackProvider).canRedo) {
          ref.read(commandStackProvider.notifier).redo();
        }
      case AppAction.selectAll:
        ref.read(selectionProvider.notifier).selectAll();
      case AppAction.saveFile:
        _saveConstruction();
      case AppAction.openFile:
        _openConstruction();
      case AppAction.newFile:
        _newConstruction();
      case AppAction.exportPng:
        _exportPng();
      case AppAction.toggleTheme:
        ref
            .read(themeModeProvider.notifier)
            .toggle(Theme.of(context).brightness);
      case AppAction.hideTool:
        _activateHideTool();
      case AppAction.showHideTool:
        _activateShowHideTool();
      case AppAction.toggleCheatSheet:
        setState(() => _showCheatSheet = !_showCheatSheet);
      case AppAction.zoomIn:
        _zoomAboutCenter(_keyZoomFactor);
      case AppAction.zoomOut:
        _zoomAboutCenter(1 / _keyZoomFactor);
      case AppAction.zoomTo100:
        _zoomTo100();
      case AppAction.fitView:
        _fitConstruction();
      case AppAction.declutterLabels:
        _declutterLabels();
      case AppAction.toggleAxes:
        ref.read(documentSettingsProvider.notifier).toggleAxes();
      case AppAction.toggleGrid:
        ref.read(documentSettingsProvider.notifier).toggleGrid();
      case AppAction.toggleSnapToGrid:
        ref.read(documentSettingsProvider.notifier).toggleSnapToGrid();
      case AppAction.toggleTraceOverlay:
        setState(() => _showTraceOverlay = !_showTraceOverlay);
      case AppAction.dumpTraceDiagnostics:
        _dumpTraceDiagnostics();
      case AppAction.nextProofStep:
        // Nothing with no proof open: the walk is null then.
        ref.read(proofWalkProvider.notifier).next();
      case AppAction.previousProofStep:
        ref.read(proofWalkProvider.notifier).previous();
      case AppAction.nudgeLeft:
        _nudgeView(const Offset(-_nudgeStep, 0));
      case AppAction.nudgeRight:
        _nudgeView(const Offset(_nudgeStep, 0));
      case AppAction.nudgeUp:
        _nudgeView(const Offset(0, -_nudgeStep));
      case AppAction.nudgeDown:
        _nudgeView(const Offset(0, _nudgeStep));
      case AppAction.pointTool:
        tools.activate(PointTool(newId: newObjectId));
      case AppAction.lineTool:
        tools.activate(
          TwoPointTool(
            newId: newObjectId,
            build: buildLine,
            scope: ToolScope.space,
          ),
        );
      case AppAction.segmentTool:
        tools.activate(
          TwoPointTool(
            newId: newObjectId,
            build: buildSegment,
            scope: ToolScope.space,
          ),
        );
      case AppAction.rayTool:
        tools.activate(
          TwoPointTool(
            newId: newObjectId,
            build: buildRay,
            scope: ToolScope.space,
          ),
        );
      case AppAction.circleTool:
        tools.activate(TwoPointTool(newId: newObjectId, build: buildCircle));
      case AppAction.diameterCircleTool:
        tools.activate(
          TwoPointTool(newId: newObjectId, build: buildDiameterCircle),
        );
      case AppAction.midpointTool:
        tools.activate(MidpointTool(newId: newObjectId));
      case AppAction.intersectionTool:
        tools.activate(IntersectionTool(newId: newObjectId));
      case AppAction.angleBisectorTool:
        tools.activate(AngleBisectorTool(newId: newObjectId));
      case AppAction.angleTool:
        tools.activate(AngleTool(newId: newObjectId));
      case AppAction.planeTool:
        _activateSpaceTool(() => PlaneTool(newId: newObjectId));
      case AppAction.sectionTool:
        _activateSpaceTool(() => SectionTool(newId: newObjectId));
      case AppAction.lineDistanceTool:
        _activateSpaceTool(() => LineDistanceTool(newId: newObjectId));
      case AppAction.sphereTool:
        _activateSpaceTool(() => SphereTool(newId: newObjectId));
      case AppAction.coneTool:
        _activateSpaceTool(() => ConeTool(newId: newObjectId));
      case AppAction.cylinderTool:
        _activateSpaceTool(() => CylinderTool(newId: newObjectId));
      case AppAction.volumeTool:
        _activateSpaceTool(() => VolumeTool(newId: newObjectId));
      case AppAction.surfaceAreaTool:
        _activateSpaceTool(() => SurfaceAreaTool(newId: newObjectId));
      case AppAction.pyramidTool:
        _activateSpaceTool(() => PyramidTool(newId: newObjectId));
      case AppAction.prismTool:
        _activateSpaceTool(() => PrismTool(newId: newObjectId));
      case AppAction.cubeTool:
        _activateSpaceTool(() => CubeTool(newId: newObjectId));
      case AppAction.regularTetrahedronTool:
        _activateSpaceTool(() => RegularTetrahedronTool(newId: newObjectId));
      case AppAction.perpendicularToPlaneTool:
        _activateSpaceTool(
          () => PointAndPlaneTool(
            newId: newObjectId,
            build: buildPerpendicularToPlane,
          ),
        );
      case AppAction.parallelPlaneTool:
        _activateSpaceTool(
          () =>
              PointAndPlaneTool(newId: newObjectId, build: buildParallelPlane),
        );
      case AppAction.perpendicularPlaneTool:
        _activateSpaceTool(
          () => PointAndLineTool(
            newId: newObjectId,
            build: buildPerpendicularPlane,
            scope: ToolScope.space,
          ),
        );
      case AppAction.perpendicularTool:
        tools.activate(
          PointAndLineTool(newId: newObjectId, build: PerpendicularLine.new),
        );
      case AppAction.parallelTool:
        tools.activate(
          PointAndLineTool(
            newId: newObjectId,
            build: ParallelLine.new,
            scope: ToolScope.space,
          ),
        );
      case AppAction.perpendicularBisectorTool:
        tools.activate(
          TwoPointTool(newId: newObjectId, build: buildPerpendicularBisector),
        );
      case AppAction.projectionTool:
        tools.activate(
          PointAndLineTool(newId: newObjectId, build: buildProjectionPoint),
        );
      case AppAction.harmonicConjugateTool:
        tools.activate(HarmonicConjugateTool(newId: newObjectId));
      case AppAction.tangentTool:
        tools.activate(TangentTool(newId: newObjectId));
      case AppAction.polarLineTool:
        tools.activate(PolarLineTool(newId: newObjectId));
      case AppAction.radicalAxisTool:
        tools.activate(RadicalAxisTool(newId: newObjectId));
      case AppAction.fixedRadiusCircleTool:
        _activateFixedRadiusCircleTool();
      case AppAction.fixedLengthSegmentTool:
        _activateFixedLengthSegmentTool();
      case AppAction.fixedAngleLineTool:
        _activateAfterAsking(
          askStatedAngle,
          (turn) => FixedAngleLineTool(newId: newObjectId, turn: turn),
        );
      case AppAction.statedRadiusCircleTool:
        _activateAfterAsking(
          askStatedRadius,
          (radius) =>
              StatedRadiusCircleTool(newId: newObjectId, radius: radius),
        );
      case AppAction.scaledCompassCircleTool:
        _activateAfterAsking(
          askCompassScale,
          (factor) =>
              ScaledCompassCircleTool(newId: newObjectId, factor: factor),
        );
      case AppAction.ratioApolloniusCircleTool:
        _activateAfterAsking(
          askApolloniusRatio,
          (ratio) =>
              RatioApolloniusCircleTool(newId: newObjectId, ratio: ratio),
        );
      case AppAction.distanceTool:
        tools.activate(DistanceTool(newId: newObjectId));
      case AppAction.areaTool:
        tools.activate(AreaTool(newId: newObjectId));
      case AppAction.slopeTool:
        tools.activate(SlopeTool(newId: newObjectId));
      case AppAction.locusTool:
        tools.activate(LocusTool(newId: newObjectId));
      case AppAction.compassTool:
        tools.activate(
          ThreePointTool(newId: newObjectId, build: buildCompassCircle),
        );
      case AppAction.centroidTool:
        tools.activate(
          TriangleCenterTool(newId: newObjectId, buildCenter: Centroid.new),
        );
      case AppAction.orthocenterTool:
        tools.activate(
          TriangleCenterTool(newId: newObjectId, buildCenter: Orthocenter.new),
        );
      case AppAction.incenterTool:
        tools.activate(
          TriangleCenterTool(newId: newObjectId, buildCenter: Incenter.new),
        );
      case AppAction.circumcenterTool:
        tools.activate(
          TriangleCenterTool(newId: newObjectId, buildCenter: Circumcenter.new),
        );
      case AppAction.threePointCircleTool:
        tools.activate(
          ThreePointTool(newId: newObjectId, build: buildThreePointCircle),
        );
      case AppAction.ninePointCircleTool:
        tools.activate(
          TriangleCircleTool(
            newId: newObjectId,
            buildCircle: NinePointCircle.new,
          ),
        );
      case AppAction.inscribedCircleTool:
        tools.activate(
          TriangleCircleTool(
            newId: newObjectId,
            buildCircle: InscribedCircle.new,
          ),
        );
      case AppAction.apolloniusCircleTool:
        tools.activate(
          ThreePointTool(newId: newObjectId, build: buildApolloniusCircle),
        );
      case AppAction.conicTool:
        tools.activate(ConicTool(newId: newObjectId));
      case AppAction.parabolaTool:
        tools.activate(FocalConicTool(newId: newObjectId));
      case AppAction.ellipseTool:
        tools.activate(BifocalConicTool(newId: newObjectId, difference: false));
      case AppAction.hyperbolaTool:
        tools.activate(BifocalConicTool(newId: newObjectId, difference: true));
      case AppAction.focalConicTool:
        _activateFocalConicTool();
      case AppAction.segmentRatioTool:
        _activateSegmentRatioTool();
      case AppAction.arcTool:
        tools.activate(ThreePointTool(newId: newObjectId, build: buildArc));
      case AppAction.sectorTool:
        tools.activate(ThreePointTool(newId: newObjectId, build: buildSector));
      case AppAction.circleSegmentTool:
        tools.activate(
          ThreePointTool(newId: newObjectId, build: buildCircleSegment),
        );
      case AppAction.reflectAboutLineTool:
        tools.activate(
          TransformObjectTool.reflectAboutLine(newId: newObjectId),
        );
      case AppAction.reflectAboutPointTool:
        tools.activate(
          TransformObjectTool.reflectAboutPoint(newId: newObjectId),
        );
      case AppAction.rotateAroundPointTool:
        _activateRotateTool();
      case AppAction.translateByVectorTool:
        tools.activate(TransformObjectTool.translate(newId: newObjectId));
      case AppAction.dilateTool:
        _activateDilateTool();
      case AppAction.angleBySizeTool:
        _activateAngleBySizeTool();
      case AppAction.namePointsTool:
        _activateNamePointsTool();
      case AppAction.textTool:
        tools.activate(TextTool(newId: newObjectId));
      case AppAction.polygonTool:
        tools.activate(PolygonTool(newId: newObjectId));
      case AppAction.squareMacroTool:
        tools.activate(SquareMacroTool(newId: newObjectId));
      case AppAction.parallelogramMacroTool:
        tools.activate(ParallelogramMacroTool(newId: newObjectId));
      case AppAction.trapeziumMacroTool:
        tools.activate(TrapeziumMacroTool(newId: newObjectId));
      case AppAction.rectangleMacroTool:
        tools.activate(RectangleMacroTool(newId: newObjectId));
      case AppAction.rhombusMacroTool:
        tools.activate(RhombusMacroTool(newId: newObjectId));
      case AppAction.kiteMacroTool:
        tools.activate(KiteMacroTool(newId: newObjectId));
      case AppAction.isoscelesTrapeziumMacroTool:
        tools.activate(IsoscelesTrapeziumMacroTool(newId: newObjectId));
      case AppAction.rightTrapeziumMacroTool:
        tools.activate(RightTrapeziumMacroTool(newId: newObjectId));
      case AppAction.equilateralTriangleMacroTool:
        tools.activate(EquilateralTriangleMacroTool(newId: newObjectId));
      case AppAction.isoscelesTriangleMacroTool:
        tools.activate(IsoscelesTriangleMacroTool(newId: newObjectId));
      case AppAction.rightTriangleMacroTool:
        tools.activate(RightTriangleMacroTool(newId: newObjectId));
      case AppAction.regularPolygonMacroTool:
        _activateRegularPolygonTool();
      case AppAction.randomTriangleStamp:
        tools.activate(
          RandomShapeStampTool(
            newId: newObjectId,
            minVertices: 3,
            maxVertices: 3,
          ),
        );
      case AppAction.randomQuadrilateralStamp:
        tools.activate(
          RandomShapeStampTool.convexQuadrilateral(newId: newObjectId),
        );
    }
  }

  /// Slim app-bar height for phones — visibly slimmer than the 56-px
  /// Material default while still fitting the standard 48-px icon-button
  /// touch targets. Canvas pixels matter most where the screen is
  /// smallest; the row's content is identical at every height.
  static const double _phoneBarHeight = 48;

  /// The proof sheet's three sizes, as fractions of the screen.
  ///
  /// Initial keeps the docked-panel intent — the figure stays visible
  /// and the proof is read alongside it. The minimum is a tuck rather
  /// than a dismissal: enough sheet left to grab and to read the header,
  /// so a reader can glance at the figure without losing the proof. The
  /// maximum stops short of the full screen so the scrim is still
  /// visible and tappable, which is how the sheet is closed.
  static const double _proofSheetInitial = 0.5;
  static const double _proofSheetMin = 0.25;
  static const double _proofSheetMax = 0.95;

  /// The app bar's one row — tree toggle, title, then the full action
  /// cluster through undo/redo. The same chrome shows at every window
  /// width (Phase 47, user feedback on the Phase 42 compact variant):
  /// when the row outgrows the window it scrolls horizontally in its
  /// entirety instead of re-arranging into a compact layout, so every
  /// affordance keeps one home. [IntrinsicWidth] over the min-width
  /// constraint sizes the row to max(content, bar), so the [Spacer]
  /// right-aligns the action cluster while it fits and is exactly
  /// zero-width once the row scrolls.
  Widget _appBarRow({
    required bool compactPanels,
    required bool hasSelection,
    required bool textLabelsActive,
    required bool hideDeleteActive,
    required UndoRedoState undoRedo,
    required bool toolMidCollection,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: IntrinsicWidth(
            child: Row(
              children: [
                // Always an explicit tree button (never Material's
                // auto-hamburger). What it opens follows the panel gate:
                // drawer under [compactPanels], docked-panel toggle
                // otherwise.
                if (compactPanels)
                  IconButton(
                    tooltip: 'Show object tree',
                    icon: const Icon(Icons.account_tree_outlined),
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  )
                else
                  IconButton(
                    tooltip: _showObjectTree
                        ? 'Hide object tree'
                        : 'Show object tree',
                    isSelected: _showObjectTree,
                    icon: const Icon(Icons.account_tree_outlined),
                    onPressed: () =>
                        setState(() => _showObjectTree = !_showObjectTree),
                  ),
                // Styled by the AppBar's DefaultTextStyle (titleLarge).
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('regula'),
                ),
                const Spacer(),
                PopupMenuButton<Future<void> Function()>(
                  tooltip: 'File: new, open, save',
                  popUpAnimationStyle: AnimationStyle.noAnimation,
                  icon: const Icon(Icons.folder_outlined),
                  onSelected: (action) => action(),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _newConstruction,
                      child: const Text('New'),
                    ),
                    PopupMenuItem(
                      value: _openConstruction,
                      child: const Text('Open…'),
                    ),
                    PopupMenuItem(
                      value: _saveConstruction,
                      child: const Text('Save…'),
                    ),
                    if (ref.read(pageAddressProvider) case final page?)
                      PopupMenuItem(
                        value: () => _copyLink(page),
                        child: const Text('Copy link'),
                      ),
                    PopupMenuItem(
                      value: _exportPng,
                      child: const Text('Export as PNG…'),
                    ),
                  ],
                ),
                GeometryToolbar(onSpaceTool: _enterSpaceView),
                _textLabelsGroup(active: textLabelsActive),
                IconButton(
                  tooltip: 'Fit construction to view',
                  icon: const Icon(Icons.fit_screen),
                  onPressed: _fitConstruction,
                ),
                IconButton(
                  tooltip: 'Reset view (origin in the middle)',
                  icon: const Icon(Icons.filter_center_focus),
                  onPressed: _resetView,
                ),
                _gridMenu(),
                // The prover has no button of its own: "Prover" in this
                // menu opens and closes its panel (intent 007).
                GeometryMenu(onFrameAbsolute: _frameAbsolute),
                IconButton(
                  tooltip: 'Keyboard shortcuts (?)',
                  isSelected: _showCheatSheet,
                  icon: const Icon(Icons.keyboard_outlined),
                  onPressed: () =>
                      setState(() => _showCheatSheet = !_showCheatSheet),
                ),
                IconButton(
                  tooltip: Theme.of(context).brightness == Brightness.dark
                      ? 'Switch to light theme'
                      : 'Switch to dark theme',
                  icon: Icon(
                    Theme.of(context).brightness == Brightness.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  onPressed: () => ref
                      .read(themeModeProvider.notifier)
                      .toggle(Theme.of(context).brightness),
                ),
                _hideDeleteGroup(active: hideDeleteActive),
                // Between delete and undo (user request), which puts it
                // with the buttons that act on the selection rather than
                // with the view chrome.
                //
                // Style & properties is a panel the user opens, not one
                // the selection opens for them: selecting something is
                // not asking to restyle it, and a panel that appeared on
                // every tap moved the canvas under the pointer
                // mid-gesture. The button is always here, for the same
                // reason the object tree's is — a toolbar whose buttons
                // come and go is a toolbar you cannot aim at — and the
                // panel says what to do when nothing is picked.
                IconButton(
                  tooltip: _showInspector
                      ? 'Hide style & properties'
                      : 'Style & properties',
                  isSelected: !compactPanels && _showInspector,
                  icon: const Icon(Icons.palette_outlined),
                  onPressed: () => compactPanels
                      ? _scaffoldKey.currentState?.openEndDrawer()
                      : setState(() => _showInspector = !_showInspector),
                ),
                IconButton(
                  tooltip: 'Undo',
                  icon: const Icon(Icons.undo),
                  // Enabled while a tool holds pending input even on an
                  // empty stack — the two-stage first press has work to do.
                  onPressed: undoRedo.canUndo || toolMidCollection
                      ? _undo
                      : null,
                ),
                IconButton(
                  tooltip: 'Redo',
                  icon: const Icon(Icons.redo),
                  onPressed: undoRedo.canRedo
                      ? () => ref.read(commandStackProvider.notifier).redo()
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Back to a level view: rotation to 0, the world point at the canvas
  /// center stays put, scale untouched.
  void _levelView() {
    final current = ref.read(viewportProvider);
    final center = _canvasCenter;
    if (current.tilt != 0) {
      // In a tilted space view "straighten" levels the azimuth and
      // leaves the tilt: the camera turns about what is at the centre.
      final viewport = CanvasViewport(current);
      ref
          .read(viewportProvider.notifier)
          .set(
            viewport.orbitedAbout(
              viewport.spaceUnder(center ?? Offset.zero),
              rotation: 0,
              tilt: current.tilt,
            ),
          );
      return;
    }
    ref
        .read(viewportProvider.notifier)
        .set(
          center == null
              ? ViewportState(pan: current.pan, scale: current.scale)
              : CanvasViewport.pinning(
                  world: CanvasViewport(current).screenToWorld(center),
                  focal: center,
                  scale: current.scale,
                ),
        );
  }

  /// Name-points and declutter as one text-and-labels flyout group (user
  /// request): both act on the drawing's text — one writes names, the
  /// other moves overlapped labels clear — and the group leaves room for
  /// the planned text and calculation tools. Built like
  /// [_hideDeleteGroup]: primary-tinted icon while the naming tool is
  /// active, rows with shortcut hints, double-click to deactivate.
  /// Declutter is a one-shot action, not a mode — its row fires
  /// immediately and never tints the icon.
  Widget _textLabelsGroup({required bool active}) {
    const idleTooltip =
        'Text & labels: text with calculations, name points, declutter';
    final button = PopupMenuButton<VoidCallback>(
      key: const ValueKey('text-labels-group'),
      tooltip: active ? '$idleTooltip — double-click to deselect' : idleTooltip,
      popUpAnimationStyle: AnimationStyle.noAnimation,
      icon: Icon(
        Icons.text_fields,
        color: active ? Theme.of(context).colorScheme.primary : null,
      ),
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: () => ref
              .read(toolProvider.notifier)
              .activate(TextTool(newId: newObjectId)),
          child: ToolMenuRow(
            label: 'Text… (wrap calculations in {braces})',
            display: shortcutDisplayFor(AppAction.textTool),
          ),
        ),
        PopupMenuItem(
          value: _activateNamePointsTool,
          child: ToolMenuRow(
            label: 'Name points in sequence…',
            display: shortcutDisplayFor(AppAction.namePointsTool),
          ),
        ),
        PopupMenuItem(
          value: _declutterLabels,
          child: ToolMenuRow(
            label: 'Declutter labels (move overlapped labels clear)',
            display: shortcutDisplayFor(AppAction.declutterLabels),
          ),
        ),
      ],
    );
    if (!active) {
      return button;
    }
    // Same reasoning as _ToolGroup: the double-tap recognizer is mounted
    // only while active, so it delays the menu-opening tap only then.
    return GestureDetector(
      onDoubleTap: () => ref.read(toolProvider.notifier).deactivate(),
      child: button,
    );
  }

  /// Hide, Show/Hide and Delete as one flyout group, visually matching
  /// the [GeometryToolbar] groups: primary-tinted icon while one of its
  /// tools is active, rows with shortcut hints, double-click to
  /// deactivate. It lives here rather than in the toolbar because Hide
  /// and Delete act on the current selection at activation, which the
  /// toolbar's pure tool factories don't do.
  Widget _hideDeleteGroup({required bool active}) {
    const idleTooltip =
        'Hide & delete: tap objects to hide, reveal or '
        'delete them';
    final button = PopupMenuButton<VoidCallback>(
      key: const ValueKey('hide-delete-group'),
      tooltip: active ? '$idleTooltip — double-click to deselect' : idleTooltip,
      popUpAnimationStyle: AnimationStyle.noAnimation,
      icon: Icon(
        Icons.delete_outline,
        color: active ? Theme.of(context).colorScheme.primary : null,
      ),
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _activateHideTool,
          child: ToolMenuRow(
            label: 'Hide objects',
            display: shortcutDisplayFor(AppAction.hideTool),
          ),
        ),
        PopupMenuItem(
          value: _activateShowHideTool,
          child: ToolMenuRow(
            label: 'Show or hide objects (hidden show dimmed)',
            display: shortcutDisplayFor(AppAction.showHideTool),
          ),
        ),
        PopupMenuItem(
          value: _activateDeleteTool,
          child: ToolMenuRow(
            label: 'Delete objects',
            display: shortcutDisplayFor(AppAction.deleteSelection),
          ),
        ),
      ],
    );
    if (!active) {
      return button;
    }
    // The toolbar's _ToolGroup reasoning: the double-tap recognizer is
    // mounted only while active, so it delays the menu-opening tap only
    // then.
    return GestureDetector(
      onDoubleTap: () => ref.read(toolProvider.notifier).deactivate(),
      child: button,
    );
  }

  /// The Phase 36 axes/grid popup: two checked items flipping the
  /// per-document `DocumentSettings` toggles — view chrome like the
  /// viewport buttons around it, not undoable, persisted per document.
  Widget _gridMenu() {
    final settings = ref.watch(documentSettingsProvider);
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Axes & grid',
      popUpAnimationStyle: AnimationStyle.noAnimation,
      icon: const Icon(Icons.grid_4x4),
      onSelected: (action) => action(),
      // The rows show their shortcuts like the tool flyouts do (Phase 17
      // discoverability, extended here on user request) — the cheat
      // sheet must not be the only place the grid keys appear.
      itemBuilder: (context) => [
        CheckedPopupMenuItem(
          checked: settings.showAxes,
          value: () => ref.read(documentSettingsProvider.notifier).toggleAxes(),
          child: ToolMenuRow(
            label: 'Show axes',
            display: shortcutDisplayFor(AppAction.toggleAxes),
          ),
        ),
        CheckedPopupMenuItem(
          checked: settings.showGrid,
          value: () => ref.read(documentSettingsProvider.notifier).toggleGrid(),
          child: ToolMenuRow(
            label: 'Show grid',
            display: shortcutDisplayFor(AppAction.toggleGrid),
          ),
        ),
        CheckedPopupMenuItem(
          checked: settings.snapToGrid,
          value: () =>
              ref.read(documentSettingsProvider.notifier).toggleSnapToGrid(),
          child: ToolMenuRow(
            label: 'Snap to grid',
            display: shortcutDisplayFor(AppAction.toggleSnapToGrid),
          ),
        ),
      ],
    );
  }

  /// The proof panel where there is no room to dock it. A sheet rather
  /// than a third drawer: the drawers are the object tree and the
  /// inspector, and the panel is read alongside the figure, not instead
  /// of it — so it opens at half the height and leaves the canvas
  /// visible.
  ///
  /// Half is the *initial* size and not the ceiling (Phase 154). The
  /// original bare [FractionallySizedBox] was right about the first
  /// impression and wrong about the maximum: a proof of any length was
  /// unreadable in half a phone, and there was no gesture that said
  /// "now I want the proof, not the figure".
  ///
  /// The two gestures divide cleanly, which is why the drag handle
  /// stays: dragging the *content* resizes the sheet between
  /// [_proofSheetMin] and [_proofSheetMax], and the handle or the scrim
  /// dismisses it. `shouldCloseOnMinExtent: false` is what keeps those
  /// separate — dragging the list all the way down tucks the sheet away
  /// rather than closing a proof the reader was in the middle of.
  ///
  /// The prover is on exactly while its panel is open (intent 007), so
  /// dismissing the sheet turns it off — except when the sheet closed
  /// itself to let a question be built on the figure, which reopens it
  /// once the question is asked or the builder is closed.
  void _openProofSheet() {
    if (_proofSheetOpen) return;
    _proofSheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      // Both required for a sheet taller than half: without it the route
      // constrains itself to half the screen and the maximum is
      // unreachable however the child is built.
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: _proofSheetInitial,
        minChildSize: _proofSheetMin,
        maxChildSize: _proofSheetMax,
        shouldCloseOnMinExtent: false,
        builder: (context, controller) =>
            ProofPanel(scrollController: controller),
      ),
    ).then((_) {
      _proofSheetOpen = false;
      if (!mounted) return;
      if (ref.read(questionDraftProvider) == null) {
        ref.read(experimentalProverProvider.notifier).set(false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final undoRedo = ref.watch(commandStackProvider);
    // One gate (DECISIONS "Unified scrollable app bar"): the Material compact
    // breakpoint decides only where the panels live (drawers vs docked).
    // The app bar itself is the same at every width — too-narrow windows
    // scroll it horizontally instead of re-arranging it.
    final screen = MediaQuery.sizeOf(context);
    final compactPanels = screen.shortestSide < 600;
    // Watched only with drawer panels: the app bar's style button
    // appears with the selection (it opens the inspector drawer, which
    // never auto-opens); a docked inspector is already visible.
    final hasSelection =
        compactPanels && ref.watch(selectionProvider).isNotEmpty;
    // Narrow selects: tool taps bump the provider's revision every input,
    // and the scaffold must not rebuild per tap.
    final textLabelsActive = ref.watch(
      toolProvider.select(
        (state) => state.tool is NamePointsTool || state.tool is TextTool,
      ),
    );
    // Presence only: the bar watches the draft itself.
    final buildingQuestion = ref.watch(
      questionDraftProvider.select((draft) => draft != null),
    );
    final hideDeleteActive = ref.watch(
      toolProvider.select(
        (state) => state.tool is DeleteTool || state.tool is VisibilityTool,
      ),
    );
    // Flips only when a tool arms/disarms, not per collected input, so
    // the scaffold still doesn't rebuild per tap.
    final toolMidCollection = ref.watch(
      toolProvider.select((state) => state.tool?.hasPartialInput ?? false),
    );
    // Every prover surface hangs off this one flag (intents 003, 007):
    // on is the panel open. Docked, that is just the build below; on a
    // phone the sheet is a route, opened here when the flag goes on and
    // again when a question the sheet stepped aside for is done with.
    // The flag's own notifier tears the prover down when it goes off,
    // before it closes the draft, so the second listener sees it off.
    final proverOn = ref.watch(experimentalProverProvider);
    ref.listen(experimentalProverProvider, (_, on) {
      if (on && compactPanels) _openProofSheet();
    });
    ref.listen(questionDraftProvider, (previous, next) {
      if (previous != null &&
          next == null &&
          compactPanels &&
          ref.read(experimentalProverProvider)) {
        _openProofSheet();
      }
    });
    // On a phone the style panel covers the figure, so while a slider is
    // dragged there the scrim and the panel's surface clear (intent 008).
    final styling =
        compactPanels &&
        ref.watch(attributeSessionProvider.select((owner) => owner != null));
    final drawerWidth = math.min(
      AttributesInspector.panelWidth,
      MediaQuery.sizeOf(context).width * 0.85,
    );

    return AppShortcuts(
      onAction: _handleShortcut,
      child: Scaffold(
        key: _scaffoldKey,
        // Edge swipes belong to the canvas — a drag starting at the
        // screen edge is usually a draw, not a panel request. The drawers
        // open from the hamburger, the overflow menu and the style
        // button only.
        drawerEnableOpenDragGesture: false,
        endDrawerEnableOpenDragGesture: false,
        drawerScrimColor: styling ? Colors.transparent : null,
        drawer: compactPanels
            ? Drawer(width: drawerWidth, child: const ObjectTreePanel())
            : null,
        endDrawer: compactPanels
            ? Drawer(
                width: drawerWidth,
                backgroundColor: styling ? Colors.transparent : null,
                elevation: styling ? 0 : null,
                child: const AttributesInspector(fadeWhileStyling: true),
              )
            : null,
        appBar: AppBar(
          // The whole bar is [_appBarRow] in the title slot; no leading
          // (a null leading with a drawer set would inject Material's
          // auto-hamburger — the row carries its own tree button).
          automaticallyImplyLeading: false,
          titleSpacing: 0,
          // Same row everywhere, but slimmer on phones (user feedback):
          // the height rides the panel gate, not a chrome gate.
          toolbarHeight: compactPanels ? _phoneBarHeight : null,
          title: _appBarRow(
            compactPanels: compactPanels,
            hasSelection: hasSelection,
            textLabelsActive: textLabelsActive,
            hideDeleteActive: hideDeleteActive,
            undoRedo: undoRedo,
            toolMidCollection: toolMidCollection,
          ),
          // Non-empty actions suppress the end-drawer button Material
          // injects when `endDrawer` is set — the inspector drawer opens
          // from the row's style button only.
          actions: const [SizedBox.shrink()],
        ),
        body: SafeArea(
          // A no-op except on notched mobile devices, where the
          // immersive mode set in main() leaves the display cutout to
          // avoid.
          left: isMobileTarget,
          top: isMobileTarget,
          right: isMobileTarget,
          bottom: isMobileTarget,
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!compactPanels && _showObjectTree)
                    const ObjectTreePanel(),
                  Expanded(
                    // Clicking the canvas pulls focus back to the shortcut
                    // layer: a focused name field commits (focus-loss
                    // commit) and stops suppressing the single-letter
                    // shortcuts.
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) => AppShortcuts.refocus(context),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              // Runs again when the canvas changes size.
                              if (_openedAt != null) {
                                WidgetsBinding.instance.addPostFrameCallback(
                                  (_) => _followCanvas(),
                                );
                              }
                              return GeometryCanvas(key: _canvasKey);
                            },
                          ),
                          const NamePointsHint(),
                          const CopyStyleHint(),
                          const LiftedPointHint(),
                          const ScopeRefusalHint(),
                          if (_showTraceOverlay) const TraceStatsOverlay(),
                          // Before the region-pick overlay, so an export
                          // pick owns the whole surface.
                          ViewControls(
                            compact: compactPanels,
                            onSpaceView: (_) => _toggleSpaceView(),
                            onView: _applySpaceViewPreset,
                            onStraighten: _levelView,
                          ),
                          // The question builder (Phase 160), along the
                          // canvas's bottom on every layout: it is
                          // filled by tapping the figure, which a
                          // phone's proof sheet would cover.
                          if (proverOn && buildingQuestion)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: const QuestionBuilderBar(),
                            ),
                          // Sits on top of (and exactly over) the canvas,
                          // so its local coordinates are canvas
                          // coordinates; opaque, so the canvas can't
                          // react to the pick drag.
                          if (_pickingExportRegion)
                            RegionPickOverlay(
                              onSelected: _onExportRegionPicked,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (proverOn && !compactPanels)
                    const SizedBox(
                      width: ProofPanel.panelWidth,
                      child: ProofPanel(),
                    ),
                  if (!compactPanels && _showInspector)
                    const AttributesInspector(),
                ],
              ),
              if (_showCheatSheet)
                ShortcutCheatSheet(
                  onDismiss: () => setState(() => _showCheatSheet = false),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
