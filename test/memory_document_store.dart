import 'package:regula/application/persistence/document_store.dart';

/// A tab's `sessionStorage`, held in memory. It outlives the containers a
/// test builds over it, as the browser's outlives a page load.
class MemoryDocumentStore implements DocumentStore {
  MemoryDocumentStore([this.text]);

  String? text;
  String? aside;
  int attempts = 0;

  /// Makes every write fail the way a full or blocked store does.
  bool refuses = false;

  @override
  String? read() => text;

  @override
  void write(String text) {
    attempts++;
    if (refuses) {
      throw StateError('QuotaExceededError');
    }
    this.text = text;
  }

  @override
  void clear() => text = null;

  @override
  void setAside() {
    aside = text;
    text = null;
  }
}
