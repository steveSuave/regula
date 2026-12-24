import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/document_keeper.dart';
import 'package:regula/application/persistence/stored_document.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/document_settings_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';

import '../../memory_document_store.dart';

void main() {
  void keeping(
    void Function(
      FakeAsync async,
      ProviderContainer container,
      MemoryDocumentStore store,
      DocumentKeeper keeper,
    )
    body,
  ) => fakeAsync((async) {
    final container = ProviderContainer();
    final store = MemoryDocumentStore();
    final keeper = DocumentKeeper(container, store);
    body(async, container, store, keeper);
    keeper.dispose();
    container.dispose();
  });

  void pan(ProviderContainer container) =>
      container.read(viewportProvider.notifier).panBy(const Vec2(1, 0));

  test('nothing is written until something changes', () {
    keeping((async, container, store, keeper) {
      async.elapse(const Duration(seconds: 5));
      keeper.flush();
      expect(store.attempts, 0);
    });
  });

  test('a run of changes is one write, a rest after the last of them', () {
    keeping((async, container, store, keeper) {
      for (var frame = 0; frame < 200; frame++) {
        pan(container);
        async.elapse(const Duration(milliseconds: 16));
      }
      expect(store.attempts, 0);
      async.elapse(DocumentKeeper.rest);
      expect(store.attempts, 1);
      final read = readStoredDocument(store.text!) as StoredDocument;
      expect(read.viewport.pan, const Vec2(200, 0));
      async.elapse(const Duration(seconds: 5));
      expect(store.attempts, 1);
    });
  });

  test('each of the four parts of a document is listened to', () {
    keeping((async, container, store, keeper) {
      final changes = <void Function()>[
        () => container
            .read(constructionProvider)
            .construction
            .add(FreePoint(id: 'a', position: Vec2.zero)),
        () => pan(container),
        () => container.read(documentSettingsProvider.notifier).toggleGrid(),
        () => container.read(spaceViewProvider.notifier).set(true),
      ];
      for (final (i, change) in changes.indexed) {
        change();
        async.elapse(DocumentKeeper.rest);
        expect(store.attempts, i + 1);
      }
    });
  });

  test('flush writes at once, and only what is waiting', () {
    keeping((async, container, store, keeper) {
      pan(container);
      keeper.flush();
      expect(store.attempts, 1);
      keeper.flush();
      async.elapse(const Duration(seconds: 1));
      expect(store.attempts, 1);
    });
  });

  test('a store that refuses is tried once, and left with no old figure', () {
    keeping((async, container, store, keeper) {
      store
        ..text = 'older'
        ..refuses = true;
      pan(container);
      async.elapse(DocumentKeeper.rest);
      pan(container);
      async.elapse(DocumentKeeper.rest);
      keeper.flush();
      expect(store.attempts, 1);
      expect(store.text, isNull);
    });
  });
}
