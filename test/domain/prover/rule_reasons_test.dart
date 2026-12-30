import 'package:flutter_test/flutter_test.dart';
import 'package:regula/domain/prover/angle_translation.dart';
import 'package:regula/domain/prover/length_translation.dart';
import 'package:regula/domain/prover/rule.dart';
import 'package:regula/domain/prover/rule_reasons.dart';

/// The test that lets the table exist (intent 014, "Reasons"): a rule
/// name is an open string, and this is what closes it.
void main() {
  final rules = {
    for (final rule in ddCoreRules) rule.name,
    angleArithmeticRule,
    lengthArithmeticRule,
  };

  test('every rule that can derive a step has words', () {
    expect(
      rules.difference(ruleReasons.keys.toSet()),
      isEmpty,
      reason: 'a rule was added without an entry in ruleReasons',
    );
  });

  test('every entry is a rule that exists', () {
    expect(
      ruleReasons.keys.toSet().difference(rules),
      isEmpty,
      reason: 'a rule was removed or renamed and its words stayed behind',
    );
  });

  test('the words are a clause: lower case, no full stop, no rule name', () {
    for (final MapEntry(key: rule, value: words) in ruleReasons.entries) {
      expect(words, isNotEmpty, reason: rule);
      expect(words[0], words[0].toLowerCase(), reason: rule);
      expect(words.endsWith('.'), isFalse, reason: rule);
      expect(words.contains('_'), isFalse, reason: rule);
    }
  });

  test('two rules never share their words, so a reason names one rule', () {
    expect(ruleReasons.values.toSet(), hasLength(ruleReasons.length));
  });

  test('a rule the table has not seen reads as its own name', () {
    expect(ruleReason('midline_para'), ruleReasons['midline_para']);
    expect(ruleReason('some_new_rule'), 'some new rule');
  });
}
