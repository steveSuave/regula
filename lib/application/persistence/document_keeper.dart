import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/construction_provider.dart';
import '../providers/document_settings_provider.dart';
import '../providers/space_view_provider.dart';
import '../providers/viewport_provider.dart';
import 'document_store.dart';
import 'stored_document.dart';

/// Writes the document on screen to a [DocumentStore] whenever it has been
/// still for [rest] (intent 012).
///
/// A drag, a pan or a pinch changes the document every frame. Each change
/// only restarts the timer, so nothing is encoded inside a gesture.
class DocumentKeeper {
  DocumentKeeper(this._container, this._store) {
    _subscriptions = [
      _container.listen(constructionProvider, (_, _) => _changed()),
      _container.listen(viewportProvider, (_, _) => _changed()),
      _container.listen(documentSettingsProvider, (_, _) => _changed()),
      _container.listen(spaceViewProvider, (_, _) => _changed()),
    ];
  }

  static const Duration rest = Duration(milliseconds: 300);

  final ProviderContainer _container;
  final DocumentStore _store;
  late final List<ProviderSubscription<Object?>> _subscriptions;
  Timer? _timer;
  bool _refused = false;

  void _changed() {
    if (_refused) {
      return;
    }
    _timer?.cancel();
    _timer = Timer(rest, _write);
  }

  /// Writes now what is waiting to be written, if anything is.
  void flush() {
    if (_timer?.isActive ?? false) {
      _write();
    }
  }

  void _write() {
    _timer?.cancel();
    final text = encodeStoredDocument(
      _container.read(constructionProvider).construction,
      viewport: _container.read(viewportProvider),
      settings: _container.read(documentSettingsProvider),
      inSpace: _container.read(spaceViewProvider),
    );
    try {
      _store.write(text);
    } on Object {
      // Full, or not allowed. The app goes on as if there were no store,
      // which includes not bringing back an older figure at a refresh.
      _refused = true;
      try {
        _store.clear();
      } on Object {
        // Then there was nothing in it either.
      }
    }
  }

  void dispose() {
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      subscription.close();
    }
  }
}
