import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/commands/change_attributes_command.dart';
import 'package:regula/domain/construction/construction.dart';
import 'package:regula/domain/construction/objects/expression_text.dart';
import 'package:regula/domain/construction/objects/free_point.dart';
import 'package:regula/domain/construction/text_evaluator.dart';
import 'package:regula/domain/construction/text_template.dart';
import 'package:regula/domain/math/vec2.dart';
import 'package:regula/domain/tools/attribute_session.dart';

void main() {
  late Construction construction;
  late FreePoint a;
  late FreePoint b;

  setUp(() {
    a = FreePoint(id: 'a', position: Vec2.zero);
    b = FreePoint(id: 'b', position: const Vec2(1, 2));
    construction = Construction()
      ..add(a)
      ..add(b);
  });

  AttributeChange size(double value) =>
      (_, attributes) => attributes.copyWith(pointSize: value);

  test('previews on the objects and ends in one command over them', () {
    final session = AttributeSession(construction, ['a', 'b'])
      ..update(size(5))
      ..update(size(7));
    expect(a.attributes.pointSize, 7);
    expect(b.attributes.pointSize, 7);

    final command = session.end()!;
    expect(a.attributes.pointSize, 4, reason: 'the preview is rolled back');

    command.apply(construction);
    expect([a, b].map((p) => p.attributes.pointSize), [7, 7]);
    command.undo(construction);
    expect([a, b].map((p) => p.attributes.pointSize), [4, 4]);
  });

  test('a gesture that returns to where it began is no command', () {
    final session = AttributeSession(construction, ['a'])
      ..update(size(9))
      ..update(size(4));
    expect(session.end(), isNull);
  });

  test('only the objects that changed are in the command', () {
    construction.setAttributes('a', a.attributes.copyWith(pointSize: 6));
    final session = AttributeSession(construction, ['a', 'b'])..update(size(6));
    final command = session.end()! as ChangeAttributesCommand;
    expect(command.newAttributes.keys, ['b']);
  });

  test('cancel restores each object to its own style', () {
    construction.setAttributes('a', a.attributes.copyWith(pointSize: 6));
    AttributeSession(construction, ['a', 'b'])
      ..update(size(9))
      ..cancel();
    expect([a, b].map((p) => p.attributes.pointSize), [6, 4]);
  });

  test('each frame changes the original, not the last frame', () {
    final session = AttributeSession(construction, ['a']);
    for (var i = 0; i < 3; i++) {
      session.update(
        (_, attributes) =>
            attributes.copyWith(pointSize: attributes.pointSize + 1),
      );
    }
    expect(a.attributes.pointSize, 5);
  });

  test('an object deleted meanwhile is skipped', () {
    final session = AttributeSession(construction, ['a', 'b', 'nobody'])
      ..update(size(5));
    construction.removeWithDependents('b');
    session.update(size(6));
    final command = session.end()! as ChangeAttributesCommand;
    expect(command.newAttributes.keys, ['a']);
  });

  test('a text re-renders its number under the preview', () {
    a.attributes = a.attributes.copyWith(name: 'A');
    b.attributes = b.attributes.copyWith(name: 'B');
    const content = '{dist(A, B)}';
    final text = ExpressionText(
      id: 't',
      content: content,
      anchor: Vec2.zero,
      references: bindReferences(
        TextTemplate.parse(content).referenceNames,
        construction.objects,
      ),
    );
    construction.add(text);
    expect(text.renderedText, '2.24');
    final session = AttributeSession(construction, ['t'])
      ..update((_, attributes) => attributes.copyWith(valueDecimals: 4));
    expect(text.renderedText, '2.2361');
    session.cancel();
    expect(text.renderedText, '2.24');
  });
}
