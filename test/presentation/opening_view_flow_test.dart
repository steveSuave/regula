import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/persistence/document_link.dart';
import 'package:regula/application/persistence/restore_document.dart';
import 'package:regula/application/persistence/stored_document.dart';
import 'package:regula/application/providers/arriving_link_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/document_settings_provider.dart';
import 'package:regula/application/providers/opens_empty_provider.dart';
import 'package:regula/application/providers/preferences_provider.dart';
import 'package:regula/application/providers/tool_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/document_kernel.dart';
import 'package:regula/domain/construction/objects/fixed_radius_circle.dart';
import 'package:regula/domain/construction/objects/fixed_radius_sphere.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/segment.dart';
import 'package:regula/domain/construction/objects/stated_radius_circle.dart';
import 'package:regula/domain/math/rational.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/fixed_length_segment_tool.dart';
import 'package:regula/domain/tools/fixed_radius_circle_tool.dart';
import 'package:regula/domain/tools/point_tool.dart';
import 'package:regula/domain/tools/sphere_tool.dart';
import 'package:regula/domain/tools/stated_radius_circle_tool.dart';
import 'package:regula/main.dart';
import 'package:regula/presentation/canvas/canvas_viewport.dart';
import 'package:regula/presentation/canvas/fit_viewport.dart';
import 'package:regula/presentation/canvas/geometry_canvas.dart';
import 'package:regula/presentation/canvas/grid_layout.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../memory_document_store.dart';
import '../wide_window.dart';

/// Intent 025, stage 1: an empty sheet opens with the origin in the middle
/// and the axes marked in ones; a document that has a view keeps it.
void main() {
  final page = Uri.parse('https://example.test/regula/');
  const kept = ViewportState(pan: Vec2(700, -300), scale: 2);
  late ProviderContainer container;

  /// What `main()` does, in its order, over [store].
  Future<void> load(
    WidgetTester tester,
    MemoryDocumentStore store, {
    String? arriving,
  }) async {
    useWideTestWindow(tester);
    SharedPreferences.setMockInitialValues(const {});
    final preferences = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        pageAddressProvider.overrideWithValue(page),
      ],
    );
    addTearDown(container.dispose);
    if (arriving != null) {
      container.read(arrivingLinkProvider.notifier).arrive(arriving);
    }
    restoreDocument(container, store);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  String stored(
    Construction construction, {
    ViewportState viewport = kept,
    bool inSpace = false,
  }) => encodeStoredDocument(
    construction,
    viewport: viewport,
    settings: const DocumentSettings(),
    inSpace: inSpace,
  );

  Construction onePoint() =>
      Construction()..add(FreePoint(id: 'a', position: const Vec2(774, -324)));

  ViewportState view() => container.read(viewportProvider);

  Size canvas(WidgetTester tester) =>
      tester.getSize(find.byType(GeometryCanvas));

  void expectOpeningView(WidgetTester tester) {
    expect(view(), openingView(canvas(tester)));
    expect(view().scale, 50);
    final origin = CanvasViewport(view()).worldToScreen(Vec2.zero);
    expect(
      (origin - canvas(tester).center(Offset.zero)).distance,
      lessThan(1e-9),
    );
  }

  test('at the opening scale the grid is drawn in ones', () {
    expect(gridStep(openingScale), 1);
  });

  testWidgets('a tab with nothing stored opens on the origin, in ones', (
    tester,
  ) async {
    await load(tester, MemoryDocumentStore());
    expectOpeningView(tester);
  });

  testWidgets('an empty sheet the tab was keeping opens the same way', (
    tester,
  ) async {
    await load(tester, MemoryDocumentStore(stored(Construction())));
    expectOpeningView(tester);
  });

  testWidgets('a stored text that cannot be read starts an empty sheet', (
    tester,
  ) async {
    await load(tester, MemoryDocumentStore('not a document'));
    expectOpeningView(tester);
  });

  testWidgets('a construction the tab was keeping opens where it was left', (
    tester,
  ) async {
    await load(tester, MemoryDocumentStore(stored(onePoint())));
    expect(view(), kept);
  });

  testWidgets('an empty hyperbolic sheet keeps its framing', (tester) async {
    final hyperbolic = Construction(
      kernel: const DocumentKernel(metric: FundamentalConic.hyperbolic),
    );
    await load(tester, MemoryDocumentStore(stored(hyperbolic)));
    expect(view(), kept);
  });

  testWidgets('a link opens with the view it carries', (tester) async {
    final link = await tester.runAsync(
      () => encodeDocumentLink(
        encodeDocument(onePoint(), viewport: kept),
        page: page,
      ),
    );
    await load(
      tester,
      MemoryDocumentStore(),
      arriving: linkPayload(Uri.parse(link!).fragment),
    );
    expect(container.read(constructionProvider).construction.length, 1);
    expect(view(), kept);
  });

  testWidgets('the opening view is taken once: a container nothing was '
      'restored on is left at the bare default', (tester) async {
    useWideTestWindow(tester);
    SharedPreferences.setMockInitialValues(const {});
    final preferences = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(view(), const ViewportState());
    expect(container.read(opensEmptyProvider), isFalse);
  });

  testWidgets('Reset in a hyperbolic document frames its absolute', (
    tester,
  ) async {
    final hyperbolic = Construction(
      kernel: const DocumentKernel(metric: FundamentalConic.hyperbolic),
    )..add(FreePoint(id: 'a', position: const Vec2(0.2, 0.1)));
    await load(tester, MemoryDocumentStore(stored(hyperbolic)));
    await tester.tap(find.byTooltip('Reset view (origin in the middle)'));
    await tester.pump();
    expect(view(), fittedToAbsolute(hyperbolic.kernel, canvas(tester)));
  });

  group('an untouched empty sheet follows its canvas', () {
    Future<void> resize(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
    }

    testWidgets('the origin stays in the middle when the canvas changes '
        'size', (tester) async {
      await load(tester, MemoryDocumentStore());
      final before = canvas(tester);
      await resize(tester, const Size(1500, 900));
      expect(canvas(tester), isNot(before));
      expectOpeningView(tester);
    });

    testWidgets('after File > New too', (tester) async {
      await load(tester, MemoryDocumentStore(stored(onePoint())));
      await tester.tap(find.byTooltip('File: new, open, save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expectOpeningView(tester);
      await resize(tester, const Size(1500, 900));
      expectOpeningView(tester);
    });

    testWidgets('a view the user has moved is theirs', (tester) async {
      await load(tester, MemoryDocumentStore());
      container.read(viewportProvider.notifier).panBy(const Vec2(1, 0));
      final moved = view();
      await resize(tester, const Size(1500, 900));
      expect(view(), moved);
      // And it is not taken back when the view happens to return.
      container.read(viewportProvider.notifier).panBy(const Vec2(-1, 0));
      final back = view();
      await resize(tester, const Size(1280, 800));
      await resize(tester, const Size(1400, 900));
      expect(view(), back);
    });

    testWidgets('a sheet with something on it keeps its view', (tester) async {
      await load(tester, MemoryDocumentStore());
      final opening = view();
      container
          .read(commandStackProvider.notifier)
          .execute(
            AddObjectCommand(FreePoint(id: 'p', position: const Vec2(1, 1))),
          );
      await tester.pump();
      await resize(tester, const Size(1500, 900));
      expect(view(), opening);
    });

    testWidgets('a restored construction keeps its view', (tester) async {
      await load(tester, MemoryDocumentStore(stored(onePoint())));
      await resize(tester, const Size(1500, 900));
      expect(view(), kept);
    });
  });

  group('a typed size is visible when it is made', () {
    var made = 0;
    String id() => 'n${made++}';

    Future<void> tapCanvas(WidgetTester tester, [Offset? at]) async {
      final box = tester.getRect(find.byType(GeometryCanvas));
      await tester.tapAt(box.topLeft + (at ?? box.size.center(Offset.zero)));
      await tester.pump();
    }

    Future<FixedRadiusCircle> drawCircle(
      WidgetTester tester,
      double radius,
    ) async {
      container
          .read(toolProvider.notifier)
          .activate(FixedRadiusCircleTool(newId: id, radius: radius));
      await tapCanvas(tester);
      return container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<FixedRadiusCircle>()
          .last;
    }

    void expectCentred(WidgetTester tester, Vec2 world, double extent) {
      final size = canvas(tester);
      expect(view().scale * extent, closeTo(size.shortestSide / 2, 1e-9));
      final shown = CanvasViewport(view()).worldToScreen(world);
      expect((shown - size.center(Offset.zero)).distance, lessThan(1e-6));
    }

    testWidgets('on an empty sheet radii of 2, 3 and 4 leave the view, and '
        'are circles', (tester) async {
      await load(tester, MemoryDocumentStore());
      final opening = view();
      for (final radius in [2.0, 3.0, 4.0]) {
        await drawCircle(tester, radius);
        expect(view(), opening, reason: 'radius $radius');
        expect(radius * view().scale, greaterThan(typedSizeMinPx));
      }
    });

    testWidgets('on an empty sheet a radius of 200 brings the view to it, '
        'and undo leaves the view', (tester) async {
      await load(tester, MemoryDocumentStore());
      final circle = await drawCircle(tester, 200);
      expectCentred(tester, circle.center.position!, 400);
      final shown = view();

      container.read(commandStackProvider.notifier).undo();
      await tester.pump();
      expect(container.read(constructionProvider).construction.isEmpty, isTrue);
      expect(view(), shown);
    });

    testWidgets('in an old document at 1 pixel per unit a radius of 2 is '
        'brought up where it stands', (tester) async {
      await load(
        tester,
        MemoryDocumentStore(
          stored(onePoint(), viewport: const ViewportState()),
        ),
      );
      final circle = await drawCircle(tester, 2);
      final centre = circle.center.position!;
      expect(centre.x, greaterThan(100));
      expectCentred(tester, centre, 4);
    });

    testWidgets('a circle with a stated radius follows the same rule', (
      tester,
    ) async {
      await load(
        tester,
        MemoryDocumentStore(
          stored(onePoint(), viewport: const ViewportState()),
        ),
      );
      container
          .read(toolProvider.notifier)
          .activate(
            StatedRadiusCircleTool(newId: id, radius: Rational.whole(3)),
          );
      await tapCanvas(tester);
      final circle = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<StatedRadiusCircle>()
          .single;
      expectCentred(tester, circle.center.position!, 6);
    });

    testWidgets('a sphere of typed radius too (intent 019)', (tester) async {
      await load(tester, MemoryDocumentStore());
      container
          .read(toolProvider.notifier)
          .activate(FixedRadiusSphereTool(newId: id, radius: 200));
      await tapCanvas(tester);
      final sphere = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<FixedRadiusSphere>()
          .single;
      expectCentred(tester, sphere.centre.position!, 400);
    });

    testWidgets('a segment of typed length follows it by its length', (
      tester,
    ) async {
      await load(
        tester,
        MemoryDocumentStore(
          stored(onePoint(), viewport: const ViewportState()),
        ),
      );
      container
          .read(toolProvider.notifier)
          .activate(FixedLengthSegmentTool(newId: id, length: 5));
      await tapCanvas(tester, const Offset(300, 300));
      expect(view(), const ViewportState(), reason: 'one tap makes nothing');
      await tapCanvas(tester, const Offset(500, 300));
      final segment = container
          .read(constructionProvider)
          .construction
          .objects
          .whereType<Segment>()
          .single;
      final from = segment.point1.position!;
      final to = segment.point2.position!;
      expect(from.distanceTo(to), closeTo(5, 1e-9));
      expectCentred(tester, (from + to) / 2, 5);
    });

    testWidgets('a point placed with no typed size moves nothing', (
      tester,
    ) async {
      await load(
        tester,
        MemoryDocumentStore(
          stored(onePoint(), viewport: const ViewportState()),
        ),
      );
      container.read(toolProvider.notifier).activate(PointTool(newId: id));
      await tapCanvas(tester);
      expect(view(), const ViewportState());
    });
  });
}
