import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/attribute_session_provider.dart';
import 'package:regula/application/providers/command_stack_provider.dart';
import 'package:regula/application/providers/construction_provider.dart';
import 'package:regula/application/providers/selection_provider.dart';
import 'package:regula/domain/commands/change_attributes_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/attribute_session.dart';

void main() {
  late ProviderContainer container;
  late FreePoint a;

  AttributeSessionNotifier sessions() =>
      container.read(attributeSessionProvider.notifier);
  CommandStackNotifier stack() => container.read(commandStackProvider.notifier);
  AttributeChange size(double value) =>
      (_, attributes) => attributes.copyWith(pointSize: value);
  ChangeAttributesCommand sized(double value) =>
      ChangeAttributesCommand({'a': a.attributes.copyWith(pointSize: value)});

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    a = FreePoint(id: 'a', position: Vec2.zero);
    container.read(constructionProvider).construction.add(a);
  });

  test('begin, update, end: the owner is the state, one command results', () {
    final session = sessions().begin('row', ['a']);
    expect(container.read(attributeSessionProvider), 'row');
    sessions().update(session, size(9));
    expect(a.attributes.pointSize, 9);
    expect(sessions().end(session), isTrue);
    expect(container.read(attributeSessionProvider), isNull);
    expect(a.attributes.pointSize, 9);
    stack().undo();
    expect(a.attributes.pointSize, 4);
    expect(container.read(commandStackProvider).canUndo, isFalse);
  });

  test('undo mid-gesture leaves the figure as undo alone would', () {
    stack().execute(sized(6));
    final session = sessions().begin('row', ['a']);
    sessions().update(session, size(9));
    stack().undo();
    expect(a.attributes.pointSize, 4);
    sessions().update(session, size(11));
    expect(a.attributes.pointSize, 4, reason: 'the control drives nothing now');
    expect(sessions().end(session), isFalse);

    final again = sessions().begin('row', ['a']);
    sessions().update(again, size(9));
    stack().redo();
    expect(a.attributes.pointSize, 6);
    stack().undo();
    expect(a.attributes.pointSize, 4);
  });

  test('a command executed mid-gesture undoes to the style before both', () {
    final before = a.attributes;
    final command = sized(6);
    sessions().update(sessions().begin('row', ['a']), size(9));
    stack().execute(command);
    expect(a.attributes.pointSize, 6);
    stack().undo();
    expect(a.attributes, before);
  });

  test('a second gesture cancels the first', () {
    final first = sessions().begin('one', ['a']);
    sessions().update(first, size(9));
    final second = sessions().begin('two', ['a']);
    expect(a.attributes.pointSize, 4);
    sessions().update(first, size(12));
    expect(a.attributes.pointSize, 4);
    sessions().cancel(first);
    expect(container.read(attributeSessionProvider), 'two');
    sessions().cancel(second);
    expect(container.read(attributeSessionProvider), isNull);
  });

  test('a change of selection cancels', () async {
    container.read(selectionProvider.notifier).select('a');
    sessions().update(sessions().begin('row', ['a']), size(9));
    container.read(selectionProvider.notifier).clear();
    await container.pump();
    expect(a.attributes.pointSize, 4);
    expect(container.read(attributeSessionProvider), isNull);
  });

  test('a replaced document cancels, and the new one is untouched', () async {
    final session = sessions().begin('row', ['a']);
    sessions().update(session, size(9));
    final other = FreePoint(id: 'a', position: Vec2.zero);
    container
        .read(constructionProvider.notifier)
        .replace(Construction()..add(other));
    await container.pump();
    sessions().update(session, size(12));
    sessions().end(session);
    expect(other.attributes.pointSize, 4);
    expect(container.read(commandStackProvider).canUndo, isFalse);
  });
}
