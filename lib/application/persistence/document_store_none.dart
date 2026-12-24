/// The arm of `document_store.dart` for every platform but the web.
library;

import 'document_store.dart';

DocumentStore createDocumentStore() => const _NoDocumentStore();

void onPageLeft(void Function() callback) {}

/// Keeps nothing, so the app starts empty as it always has.
class _NoDocumentStore implements DocumentStore {
  const _NoDocumentStore();

  @override
  String? read() => null;

  @override
  void write(String text) {}

  @override
  void clear() {}

  @override
  void setAside() {}
}
