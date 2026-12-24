import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/persistence/construction_codec.dart';
import 'package:regula/application/persistence/document_link.dart';
import 'package:regula/application/providers/arriving_link_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/preferences_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../wide_window.dart';

/// Intent 012, stage 2: the link, from the menu and from the address.
void main() {
  final page = Uri.parse('https://example.test/regula/');
  late ProviderContainer container;

  Future<void> pumpEditor(
    WidgetTester tester, {
    Uri? address,
    String? arriving,
  }) async {
    useWideTestWindow(tester);
    SharedPreferences.setMockInitialValues(const {});
    final preferences = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        pageAddressProvider.overrideWithValue(address),
      ],
    );
    addTearDown(container.dispose);
    if (arriving != null) {
      container.read(arrivingLinkProvider.notifier).arrive(arriving);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
  }

  Construction points(List<String> ids) {
    final construction = Construction();
    for (final (i, id) in ids.indexed) {
      construction.add(FreePoint(id: id, position: Vec2(100.0 * i, -100)));
    }
    return construction;
  }

  Future<String> payload(List<String> ids) async {
    final link = await encodeDocumentLink(
      encodeDocument(points(ids), viewport: const ViewportState(scale: 2)),
      page: page,
    );
    return linkPayload(Uri.parse(link!).fragment)!;
  }

  void draw(String id) => container
      .read(commandStackProvider.notifier)
      .execute(
        AddObjectCommand(FreePoint(id: id, position: const Vec2(50, -50))),
      );

  List<String> ids() => [
    for (final o in container.read(constructionProvider).construction.objects)
      o.id,
  ];

  void arrive(String payload) =>
      container.read(arrivingLinkProvider.notifier).arrive(payload);

  Future<void> copyLink(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.folder_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
  }

  void onClipboard(
    WidgetTester tester,
    Future<Object?> Function(MethodCall call) handler,
  ) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, handler);
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  testWidgets('a link the page was loaded with opens without a question', (
    tester,
  ) async {
    await pumpEditor(tester, arriving: await payload(['a', 'b']));
    await tester.pumpAndSettle();
    expect(ids(), ['a', 'b']);
    expect(container.read(viewportProvider).scale, 2);
    expect(container.read(commandStackProvider).canUndo, isFalse);
    expect(container.read(arrivingLinkProvider), isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('over work it asks, and either answer is kept to', (
    tester,
  ) async {
    await pumpEditor(tester);
    draw('mine');
    arrive(await payload(['a']));
    await tester.pumpAndSettle();
    expect(ids(), ['mine']);
    await tester.tap(find.text('Keep mine'));
    await tester.pumpAndSettle();
    expect(ids(), ['mine']);
    expect(container.read(commandStackProvider).canUndo, isTrue);

    arrive(await payload(['a']));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    expect(ids(), ['a']);
  });

  testWidgets('a second link waits for the answer about the first', (
    tester,
  ) async {
    await pumpEditor(tester);
    draw('mine');
    arrive(await payload(['a']));
    await tester.pumpAndSettle();
    arrive(await payload(['b']));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Keep mine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    expect(ids(), ['b']);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a broken link is said, and changes nothing', (tester) async {
    await pumpEditor(tester);
    draw('mine');
    arrive('abc');
    await tester.pumpAndSettle();
    expect(find.text('Could not open link'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(ids(), ['mine']);
  });

  testWidgets('File > Copy link copies one that opens as the figure', (
    tester,
  ) async {
    String? copied;
    onClipboard(tester, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    await pumpEditor(tester, address: page);
    draw('mine');
    await copyLink(tester);
    expect(find.textContaining('Link copied'), findsOneWidget);
    final decoded = await decodeLinkPayload(
      linkPayload(Uri.parse(copied!).fragment)!,
    );
    expect([for (final o in decoded.construction.objects) o.id], ['mine']);
  });

  testWidgets('a refused copy offers the link to copy by hand', (tester) async {
    var refuse = true;
    String? copied;
    onClipboard(tester, (call) async {
      if (call.method == 'Clipboard.setData') {
        if (refuse) {
          throw PlatformException(code: 'copy_fail');
        }
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    await pumpEditor(tester, address: page);
    draw('mine');
    await copyLink(tester);
    expect(find.text('Link to this construction'), findsOneWidget);
    refuse = false;
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, startsWith('https://example.test/regula/#c='));
  });

  testWidgets('too large a construction is refused, and told of Save', (
    tester,
  ) async {
    await pumpEditor(tester, address: page);
    final large = Construction();
    for (var i = 0; i < 2000; i++) {
      large.add(FreePoint(id: 'p$i', position: Vec2(i * 1.2345678, i * i / 7)));
    }
    container.read(constructionProvider.notifier).replace(large);
    await copyLink(tester);
    expect(find.textContaining('too large for a link'), findsOneWidget);
  });

  testWidgets('where there is no address there is no Copy link', (
    tester,
  ) async {
    await pumpEditor(tester);
    await tester.tap(find.byIcon(Icons.folder_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Copy link'), findsNothing);
  });
}
