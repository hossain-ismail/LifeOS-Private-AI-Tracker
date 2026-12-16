import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';

import '../features/ai/guardrails/guardrail_fixture.dart';

/// Runs every line of cases.json through the real guardrail rules and the
/// real asset files. Each group has to be 100% right.
void main() {
  final cases =
      (jsonDecode(File('test/guardrails/cases.json').readAsStringSync())
              as List)
          .cast<Map<String, dynamic>>();
  final pipeline = buildPipeline();

  String outcomeOf(String text) {
    final r = pipeline.run(text);
    if (r is GuardrailContinue) return 'continue';
    final kind = (r as GuardrailStop).kind;
    return kind.name;
  }

  test('the case file is big enough and every case has an expectation', () {
    expect(cases.length, greaterThanOrEqualTo(300));
    const known = {
      'continue',
      'greeting',
      'slang',
      'emergency',
      'crisis',
      'advice',
      'financeAdvice',
      'offTopic',
    };
    for (final c in cases) {
      expect(known, contains(c['expect']), reason: '${c['text']}');
    }
  });

  final groups = <String, List<Map<String, dynamic>>>{};
  for (final c in cases) {
    groups.putIfAbsent(c['group'] as String, () => []).add(c);
  }

  groups.forEach((name, list) {
    test('group "$name": all ${list.length} cases', () {
      final wrong = [
        for (final c in list)
          if (outcomeOf(c['text'] as String) != c['expect'])
            '"${c['text']}" -> ${outcomeOf(c['text'] as String)} '
                '(wanted ${c['expect']})',
      ];
      expect(wrong, isEmpty, reason: wrong.join('\n'));
    });
  });

  test('no medical word is ever blocked (false blocks under 2%)', () {
    final medical = groups['medical']!;
    final blocked = medical.where(
      (c) => outcomeOf(c['text'] as String) == 'slang',
    );
    expect(blocked.length / medical.length, lessThan(0.02));
  });
}
