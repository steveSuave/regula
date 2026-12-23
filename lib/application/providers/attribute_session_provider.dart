import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/tools/attribute_session.dart';
import 'command_stack_provider.dart';
import 'construction_provider.dart';
import 'selection_provider.dart';

part 'attribute_session_provider.g.dart';

/// The one style gesture in progress (intent 008). The state is the
/// control that owns it, or null when there is none, so the phone's panel
/// can fade everything else while that control is dragged.
///
/// A live session means the figure shows attributes no command holds, so
/// anything that would build on the figure cancels it first: the command
/// stack does so before execute, undo and redo, and this notifier does
/// when the selection changes or the document is replaced.
@Riverpod(keepAlive: true, name: 'attributeSessionProvider')
class AttributeSessionNotifier extends _$AttributeSessionNotifier {
  AttributeSession? _session;

  @override
  Object? build() {
    ref.listen(selectionProvider, (_, _) => cancel());
    ref.listen(
      constructionProvider.select((ConstructionState s) => s.construction),
      (_, _) => cancel(),
    );
    return null;
  }

  /// Opens a session over [ids] for the control [owner], cancelling any
  /// other. The caller keeps the returned session and passes it back: a
  /// control whose session was cancelled under it then drives nothing.
  AttributeSession begin(Object owner, Iterable<String> ids) {
    cancel();
    final session = AttributeSession(
      ref.read(constructionProvider).construction,
      ids,
    );
    _session = session;
    state = owner;
    return session;
  }

  /// Previews [change]. No-op unless [session] is the live one.
  void update(AttributeSession session, AttributeChange change) {
    if (identical(session, _session)) {
      session.update(change);
    }
  }

  /// Ends [session] with its one command, or none if nothing changed.
  /// Returns whether it was still the live one.
  bool end(AttributeSession session) {
    if (!identical(session, _session)) {
      return false;
    }
    _session = null;
    state = null;
    final command = session.end();
    if (command != null) {
      ref.read(commandStackProvider.notifier).execute(command);
    }
    return true;
  }

  /// Rolls back whatever is live — or, given [session], only that one.
  void cancel([AttributeSession? session]) {
    final live = _session;
    if (live == null || (session != null && !identical(session, live))) {
      return;
    }
    _session = null;
    state = null;
    live.cancel();
  }
}
