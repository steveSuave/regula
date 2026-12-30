import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/persistence/document_link.dart';
import 'package:regula/application/persistence/restore_document.dart';
import 'package:regula/application/persistence/stored_document.dart';
import 'package:regula/application/providers/arriving_link_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/document_settings_provider.dart';
import 'package:regula/application/providers/opens_empty_provider.dart';
import 'package:regula/application/providers/preferences_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/document_kernel.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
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
}
