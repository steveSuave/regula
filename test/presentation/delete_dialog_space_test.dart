import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/geo_object.dart';
import 'package:regula/domain/construction/object_attributes.dart';
import 'package:regula/domain/construction/objects/chart_point.dart';
import 'package:regula/domain/construction/objects/circle_center_point.dart';
import 'package:regula/domain/construction/objects/cylinder.dart';
import 'package:regula/domain/construction/objects/face_plane.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/objects/point_on_object.dart';
import 'package:regula/domain/construction/objects/pyramid.dart';
import 'package:regula/domain/construction/objects/raised_point.dart';
import 'package:regula/domain/construction/objects/solid_end_circle.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/main.dart';

import '../editor_container.dart';
import '../wide_window.dart';

/// Intent 018, outcome 1: the delete dialog names what the user made,
/// and says nothing about the parts a solid brought with it.
void main() {
  late ProviderContainer container;

  Construction figure() => container.read(constructionProvider).construction;
  Set<String> ids() => {for (final object in figure().objects) object.id};

  Future<void> pumpEditor(WidgetTester tester, List<GeoObject> objects) async {
    useWideTestWindow(tester);
    container = await editorContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorScreen()),
      ),
    );
    objects.forEach(figure().add);
    await tester.pump();
  }

  Future<void> pressDelete(WidgetTester tester, String id) async {
    container.read(selectionProvider.notifier).select(id);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
  }

  Future<void> tapDelete(WidgetTester tester, String id) async {
    container.read(selectionProvider.notifier).select(id);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('hide-delete-group')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete objects'));
    await tester.pumpAndSettle();
  }

  /// The dialog's own words, or null when there is no dialog.
  String? dialogText(WidgetTester tester) {
    final dialog = find.byType(AlertDialog);
    if (dialog.evaluate().isEmpty) {
      return null;
    }
    return (tester.widget<AlertDialog>(dialog).content! as Text).data;
  }

  ObjectAttributes named(String name) => ObjectAttributes(name: name);

  /// What the Cylinder tool adds: a base, the point it rose to, the
  /// solid, its far end's plane and the circle drawn there.
  List<GeoObject> cylinder() {
    final o = FreePoint(
      id: 'o',
      position: const Vec2(200, -300),
      attributes: named('O'),
    );
    final rim = FreePoint(id: 'rim', position: const Vec2(260, -300));
    final base = CircleCenterPoint(
      id: 'base',
      center: o,
      onCircle: rim,
      attributes: named('c'),
    );
    final top = RaisedPoint(id: 'top', foot: o, height: 80);
    final solid = Cylinder(
      id: 'cyl',
      base: base,
      top: top,
      attributes: named('Barrel'),
    );
    final end = FacePlane(id: 'end', solid: solid, face: Cylinder.farEnd);
    return [
      o,
      rim,
      base,
      top,
      solid,
      end,
      SolidEndCircle(id: 'far', plane: end, attributes: named('d')),
    ];
  }

  for (final (how, delete) in [('key', pressDelete), ('tool', tapDelete)]) {
    testWidgets('a fresh cylinder goes without a question, whole, and one '
        'undo brings it back ($how)', (tester) async {
      await pumpEditor(tester, cylinder());
      final before = ids();

      await delete(tester, 'cyl');
      expect(dialogText(tester), isNull);
      expect(ids(), {'o', 'rim', 'base', 'top'});

      container.read(commandStackProvider.notifier).undo();
      await tester.pump();
      expect(ids(), before);
      expect(container.read(commandStackProvider).canUndo, isFalse);
    });
  }

  testWidgets('a point on the far circle is named, alone', (tester) async {
    final parts = cylinder();
    await pumpEditor(tester, [
      ...parts,
      PointOnObject(
        id: 'p',
        curve: parts.last as GeoCircle,
        parameter: 0.5,
        attributes: named('P'),
      ),
    ]);

    await pressDelete(tester, 'cyl');
    final text = dialogText(tester)!;
    expect(text, startsWith('This object depends'));
    expect(text, endsWith('\n\nP'));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(figure().contains('cyl'), isTrue);
    expect(container.read(commandStackProvider).canUndo, isFalse);
  });

  testWidgets('under a circle, the cylinder is named and its parts are '
      'not', (tester) async {
    await pumpEditor(tester, cylinder());
    await pressDelete(tester, 'base');
    final text = dialogText(tester)!;
    expect(text, startsWith('This object depends'));
    expect(text, endsWith('\n\nBarrel'));

    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect(ids(), {'o', 'rim', 'top'});
  });

  testWidgets('a pyramid with a face that was worked in: the plane and its '
      'adapters are not mentioned, what was drawn there is', (tester) async {
    FreePoint corner(String id, double x, double y, [double height = 0]) =>
        FreePoint(id: id, position: Vec2(x, y), height: height);
    final a = corner('a', 100, -300);
    final b = corner('b', 300, -300);
    final d = corner('d', 200, -150);
    final apex = corner('apex', 200, -250, 120);
    final solid = Pyramid(id: 'py', base: [a, b, d], apex: apex);
    final face = FacePlane(id: 'face', solid: solid, face: 1);
    final adapter = ChartPoint(id: 'adapter', source: apex, plane: face);
    await pumpEditor(tester, [a, b, d, apex, solid, face, adapter]);

    await pressDelete(tester, 'py');
    expect(dialogText(tester), isNull);
    expect(ids(), {'a', 'b', 'd', 'apex'});
    container.read(commandStackProvider.notifier).undo();
    await tester.pump();

    figure().add(
      FreePoint(
        id: 'q',
        position: const Vec2(20, 20),
        plane: face,
        attributes: named('Q'),
      ),
    );
    await tester.pump();
    await pressDelete(tester, 'py');
    expect(dialogText(tester), endsWith('\n\nQ'));
  });
}
