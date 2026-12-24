import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/startup_notice_provider.dart';
import 'apply_document.dart';
import 'document_store.dart';
import 'stored_document.dart';

/// Puts the tab's stored construction on screen, if it has one. Called
/// before the first frame, so nobody sees an empty canvas fill up.
///
/// A copy that cannot be read is set aside and the app starts empty; the
/// next load does not meet it again. What there is to say about either is
/// left in [startupNoticeProvider], since nothing can show it yet.
void restoreDocument(ProviderContainer container, DocumentStore store) {
  final text = store.read();
  if (text == null) {
    return;
  }
  switch (readStoredDocument(text)) {
    case final StoredDocument stored:
      applyDocument(
        container,
        construction: stored.decoded.construction,
        viewport: stored.viewport,
        settings: stored.decoded.settings,
        inSpace: stored.inSpace,
      );
      if (stored.decoded.hasIntersectionReport) {
        container.read(startupNoticeProvider.notifier).leave(stored);
      }
    case final UnreadableDocument unreadable:
      try {
        store.setAside();
      } on Object {
        // The notice still holds the text.
      }
      container.read(startupNoticeProvider.notifier).leave(unreadable);
  }
}
