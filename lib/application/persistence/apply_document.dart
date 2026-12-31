import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/construction/construction.dart';
import '../providers/construction_provider.dart';
import '../providers/document_settings_provider.dart';
import '../providers/proof_highlight_provider.dart';
import '../providers/prover_provider.dart';
import '../providers/space_view_provider.dart';
import '../providers/viewport_provider.dart';

/// Puts a document on screen in place of the one that is there: File > New,
/// File > Open, and the restore of a tab's own copy.
///
/// The undo history starts empty, because the command stack is rebuilt with
/// the construction instance. [viewport] is taken as it is: whether a
/// document of space opens at a preset or where its camera was is the
/// caller's to say, and [inSpace] has to agree with it (off means tilt 0,
/// see `SpaceViewNotifier`).
void applyDocument(
  ProviderContainer container, {
  required Construction construction,
  required ViewportState viewport,
  DocumentSettings settings = const DocumentSettings(),
  bool inSpace = false,
}) {
  container.read(constructionProvider.notifier).replace(construction);
  container.read(spaceViewProvider.notifier).set(inSpace);
  container.read(viewportProvider.notifier).set(viewport);
  container.read(documentSettingsProvider.notifier).set(settings);
  // The prover's held engine is about the document that just went away;
  // without this the panel shows its facts marked stale, and *Keep going*
  // would extend a run about a construction that no longer exists
  // (Phase 156).
  container.read(proverProvider.notifier).clear();
  // And the statement drawn on the figure is one of that document's. The
  // panel clears it when a proof it has open goes away, but a statement
  // lit from the goal list is no walk's to clear, and its marks stayed
  // on the next figure.
  container.read(proofHighlightProvider.notifier).clear();
}
