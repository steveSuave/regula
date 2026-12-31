import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/persistence/apply_document.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/document_settings_provider.dart';
import 'package:regula/application/providers/proof_highlight_provider.dart';
import 'package:regula/application/providers/space_view_provider.dart';
import 'package:regula/application/providers/viewport_provider.dart';
import 'package:regula/domain/commands/add_object_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/prover/predicate.dart';
import 'package:regula/domain/prover/proof_reading.dart';

void main() {
  test('replaces the whole document, and the undo history with it', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(commandStackProvider.notifier)
        .execute(AddObjectCommand(FreePoint(id: 'old', position: Vec2.zero)));
    expect(container.read(commandStackProvider).canUndo, isTrue);

    final next = Construction()
      ..add(FreePoint(id: 'new', position: const Vec2(1, 2)));
    const viewport = ViewportState(scale: 2, tilt: 0.5, panZ: 3);
    const settings = DocumentSettings(showGrid: true);
    applyDocument(
      container,
      construction: next,
      viewport: viewport,
      settings: settings,
      inSpace: true,
    );

    expect(container.read(constructionProvider).construction, same(next));
    expect(container.read(viewportProvider), viewport);
    expect(container.read(documentSettingsProvider), settings);
    expect(container.read(spaceViewProvider), isTrue);
    expect(container.read(commandStackProvider).canUndo, isFalse);
  });

  test('takes the statement being read off the figure', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container
        .read(proofHighlightProvider.notifier)
        .show(
          ProofReading(
            statement: Predicate(PredicateKind.coll, [
              for (final id in ['a', 'b', 'c'])
                FreePoint(id: id, position: Vec2.zero),
            ]),
          ),
        );

    applyDocument(
      container,
      construction: Construction(),
      viewport: const ViewportState(),
    );

    expect(container.read(proofHighlightProvider), isNull);
  });
}
