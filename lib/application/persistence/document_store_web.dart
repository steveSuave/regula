/// The web arm of `document_store.dart`.
library;

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'document_store.dart';

DocumentStore createDocumentStore() => const _SessionDocumentStore();

void onPageLeft(void Function() callback) =>
    web.window.addEventListener('pagehide', ((web.Event _) => callback()).toJS);

/// The tab's `sessionStorage`. The keys carry the app's name because the
/// origin is shared with every other project published on it.
///
/// Reading `window.sessionStorage` can itself throw (storage blocked), so
/// it is reached for on every call and never held.
class _SessionDocumentStore implements DocumentStore {
  const _SessionDocumentStore();

  static const _key = 'regula.document';
  static const _rejectedKey = 'regula.document.rejected';

  @override
  String? read() {
    try {
      return web.window.sessionStorage.getItem(_key);
    } on Object {
      return null;
    }
  }

  @override
  void write(String text) => web.window.sessionStorage.setItem(_key, text);

  @override
  void clear() => web.window.sessionStorage.removeItem(_key);

  @override
  void setAside() {
    final text = read();
    if (text == null) {
      return;
    }
    // Removed first: two copies at once may not fit.
    clear();
    web.window.sessionStorage.setItem(_rejectedKey, text);
  }
}
