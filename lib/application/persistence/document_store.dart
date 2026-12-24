/// Where a tab keeps its construction between page loads (intent 012):
/// `sessionStorage` on the web, nothing elsewhere.
///
/// A **conditional import, never a runtime check**, as
/// `event_loop_yield.dart` explains: the browser gate is what holds the
/// seam (`test/web/document_store_web_test.dart`).
library;

import 'document_store_none.dart'
    if (dart.library.js_interop) 'document_store_web.dart'
    as platform;

/// One slot of text. DECISIONS §"One slot per tab".
abstract interface class DocumentStore {
  /// What the slot holds, or null when it is empty or cannot be read.
  String? read();

  /// Throws when the store refuses (quota, private mode).
  void write(String text);

  void clear();

  /// Moves what the slot holds out of the way, so that the next [write]
  /// does not destroy it and the next [read] does not meet it.
  void setAside();
}

/// The store of the platform this runs on.
DocumentStore platformDocumentStore() => platform.createDocumentStore();

/// Calls [callback] when the page is being left, which on the web is the
/// last moment a refresh leaves for a write. Never called elsewhere.
void onPageLeft(void Function() callback) => platform.onPageLeft(callback);
