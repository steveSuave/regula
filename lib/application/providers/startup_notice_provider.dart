import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../persistence/stored_document.dart';

part 'startup_notice_provider.g.dart';

/// What restoring the tab's document has to tell the user, waiting for a
/// screen to say it on: a copy that could not be read, or one whose
/// intersections had to be repaired. Null when there is nothing to say,
/// which is nearly always.
@Riverpod(keepAlive: true, name: 'startupNoticeProvider')
class StartupNoticeNotifier extends _$StartupNoticeNotifier {
  @override
  StoredDocumentRead? build() => null;

  void leave(StoredDocumentRead notice) => state = notice;

  /// Hands the notice over, once.
  StoredDocumentRead? take() {
    final notice = state;
    state = null;
    return notice;
  }
}
