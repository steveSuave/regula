import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/persistence/document_keeper.dart';
import 'package:regula/application/persistence/document_store.dart';
import 'package:regula/application/persistence/restore_document.dart';
import 'package:regula/application/persistence/stored_document.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/document_settings_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/startup_notice_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/main.dart';

import '../editor_container.dart';
import '../memory_document_store.dart';
import '../wide_window.dart';

class _SavingPicker extends FilePickerPlatform {
  Uint8List? savedBytes;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    void Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    savedBytes = bytes;
    return Uri.file(fileName);
  }
}

/// Intent 012, stage 1: a page load is a new container over the same store.
void main() {
  late ProviderContainer container;
  DocumentKeeper? keeper;

  /// What `main()` does, in its order. The keeper of the load before is
  /// gone, as its page is.
  Future<void> load(WidgetTester tester, DocumentStore store) async {
    useWideTestWindow(tester);
    keeper?.dispose();
    await tester.pumpWidget(const SizedBox());
    container = await editorContainer();
    restoreDocument(container, store);
    keeper = DocumentKeeper(container, store);
    addTearDown(keeper!.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
  }

  void draw(String id) => container
      .read(commandStackProvider.notifier)
      .execute(
        AddObjectCommand(FreePoint(id: id, position: const Vec2(100, -100))),
      );

  List<String> ids() => [
    for (final o in container.read(constructionProvider).construction.objects)
      o.id,
  ];

  testWidgets('a refresh brings back the figure, settings and camera', (
    tester,
  ) async {
    final store = MemoryDocumentStore();
    await load(tester, store);
    draw('a');
    draw('b');
    container.read(documentSettingsProvider.notifier).toggleGrid();
    const camera = ViewportState(
      pan: Vec2(5, 6),
      scale: 2,
      rotation: 0.3,
      tilt: 1.1,
      panZ: 4,
    );
    container.read(spaceViewProvider.notifier).set(true);
    container.read(viewportProvider.notifier).set(camera);
    await tester.pump(DocumentKeeper.rest);

    // Its first frame is the figure: nothing is pumped after the load.
    await load(tester, store);
    expect(ids(), ['a', 'b']);
    expect(container.read(viewportProvider), camera);
    expect(container.read(spaceViewProvider), isTrue);
    expect(container.read(documentSettingsProvider).showGrid, isTrue);
    expect(container.read(commandStackProvider).canUndo, isFalse);
    await tester.pump();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('File > New is what the next refresh brings back', (
    tester,
  ) async {
    final store = MemoryDocumentStore();
    await load(tester, store);
    draw('a');
    await tester.pump(DocumentKeeper.rest);
    await tester.tap(find.byIcon(Icons.folder_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await tester.pump(DocumentKeeper.rest);

    await load(tester, store);
    expect(ids(), isEmpty);
  });

  testWidgets('a copy that cannot be read is said once, and can be had', (
    tester,
  ) async {
    final picker = _SavingPicker();
    FilePickerPlatform.instance = picker;
    final store = MemoryDocumentStore('{"regula":1,"docu');
    await load(tester, store);
    expect(ids(), isEmpty);
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be read'), findsOneWidget);
    expect(store.aside, '{"regula":1,"docu');

    await tester.tap(find.text('Download it'));
    await tester.pumpAndSettle();
    expect(utf8.decode(picker.savedBytes!), '{"regula":1,"docu');

    await load(tester, store);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a copy with stacked crossings reports the repair', (
    tester,
  ) async {
    // Two intersection points given one address, as an old build could.
    final file = jsonDecode(
      File('test/fixtures/inter2.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final objects = (file['objects'] as List).cast<Map<String, dynamic>>();
    final crossing = objects.firstWhere(
      (o) => (o['type'] as String).toLowerCase().contains('intersection'),
    );
    objects.insert(objects.indexOf(crossing) + 1, {
      ...crossing,
      'id': 'stacked',
    });
    final store = MemoryDocumentStore(
      jsonEncode({'regula': 1, 'document': file}),
    );
    await load(tester, store);
    expect(container.read(startupNoticeProvider), isNull);
    await tester.pump();
    expect(find.textContaining('Opened with a repair'), findsOneWidget);
    expect(readStoredDocument(store.text!), isA<StoredDocument>());
  });

  testWidgets('with no store the app starts empty and says nothing', (
    tester,
  ) async {
    await load(tester, platformDocumentStore());
    draw('a');
    await tester.pump(DocumentKeeper.rest);
    await load(tester, platformDocumentStore());
    await tester.pump();
    expect(ids(), isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });
}
