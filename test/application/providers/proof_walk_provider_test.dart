import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regula/application/providers/proof_walk_provider.dart';

void main() {
  late ProviderContainer container;
  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  ProofWalkNotifier walk() => container.read(proofWalkProvider.notifier);
  int? current() => container.read(proofWalkProvider)?.current;

  test('no proof open: nothing to walk, and the moves say so', () {
    expect(container.read(proofWalkProvider), isNull);
    expect(walk().next(), isFalse);
    expect(walk().previous(), isFalse);
    walk().read(3);
    expect(container.read(proofWalkProvider), isNull);
  });

  test('next and previous move through the visible steps, over the gaps '
      'folding leaves, and stop at the ends', () {
    walk().open([1, 2, 5, 9], current: 5);
    expect(walk().next(), isTrue);
    expect(current(), 9);
    expect(walk().next(), isFalse);
    expect(current(), 9);
    expect(walk().previous(), isTrue);
    expect(walk().previous(), isTrue);
    expect(current(), 2);
    expect(walk().previous(), isTrue);
    expect(walk().previous(), isFalse);
    expect(current(), 1);
  });

  test('with no step being read, next starts at the first and previous '
      'does nothing', () {
    walk().open([1, 2, 5]);
    expect(walk().previous(), isFalse);
    expect(current(), isNull);
    expect(walk().next(), isTrue);
    expect(current(), 1);
  });

  test('from a folded step opened in place, the moves go to the visible '
      'steps around it', () {
    walk().open([1, 2, 5, 9]);
    walk().read(4);
    expect(current(), 4);
    expect(walk().next(), isTrue);
    expect(current(), 5);
    walk().read(4);
    expect(walk().previous(), isTrue);
    expect(current(), 2);
  });

  test('reading none keeps the proof open; closing ends the walk', () {
    walk().open([1, 2], current: 2);
    walk().read(null);
    expect(container.read(proofWalkProvider), isNotNull);
    expect(current(), isNull);
    walk().close();
    expect(container.read(proofWalkProvider), isNull);
  });
}
