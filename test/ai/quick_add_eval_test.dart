import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_data.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';

import '../support/quick_add_eval.dart';

/// Runs the three sentence sets through the guardrails and the RULES (no
/// model), so a change that breaks understanding is caught by `flutter test`.
/// The real-model run is `dart run tool/eval_quick_add.dart`.
void main() {
  final files = <String, String>{
    for (final n in GuardrailData.requiredFiles)
      n: File(
        '${n.startsWith('replies_') ? 'assets/i18n' : 'assets/guardrails'}/$n',
      ).readAsStringSync(),
  };
  final pipeline = GuardrailPipeline(GuardrailData.parse(files));
  final lexicon = QuickLexicon.parse(
    File('assets/quickadd/lexicon.json').readAsStringSync(),
  );

  Future<(int, int, List<String>)> run(String path) async {
    final json =
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    final ctx = json['context'] as Map<String, dynamic>;
    List<String> names(String k) => (ctx[k] as List).cast<String>();
    final context = QuickAddContext(
      accounts: names('accounts'),
      expenseCategories: names('expenseCategories'),
      incomeCategories: names('incomeCategories'),
      activityCategories: names('activityCategories'),
    );
    final service = QuickAddService(lexicon: lexicon);
    var pass = 0;
    var total = 0;
    final failures = <String>[];
    for (final c in (json['cases'] as List).cast<Map<String, dynamic>>()) {
      final expect = (c['expect'] as Map).cast<String, dynamic>();
      final guard = pipeline.run(c['text'] as String);
      final proposal = guard is GuardrailContinue
          ? await service.understand(guard.text, context)
          : null;
      final r = QuickAddEval.judge(expect, guard, proposal: proposal);
      if (r.verdict == EvalVerdict.notScored) continue;
      total++;
      if (r.verdict == EvalVerdict.pass) {
        pass++;
      } else {
        failures.add('${c['id']}: ${c['text']} -> ${r.detail}');
      }
    }
    return (pass, total, failures);
  }

  for (final set in {
    'test/ai/eval_quick_add.json': 93,
    'test/ai/eval_quick_add_heldout.json': 75,
    'test/ai/eval_quick_add_unseen.json': 49,
  }.entries) {
    test(
      'rules alone pass at least ${set.value} sentences of ${set.key}',
      () async {
        final (pass, total, failures) = await run(set.key);
        expect(
          pass,
          greaterThanOrEqualTo(set.value),
          reason: '$pass / $total\n${failures.join('\n')}',
        );
      },
    );
  }

  test('the three sets are well formed', () {
    for (final path in [
      'test/ai/eval_quick_add.json',
      'test/ai/eval_quick_add_heldout.json',
      'test/ai/eval_quick_add_unseen.json',
    ]) {
      final json =
          jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      final cases = (json['cases'] as List).cast<Map<String, dynamic>>();
      expect(cases.length, greaterThanOrEqualTo(50), reason: path);
      expect(
        {for (final c in cases) c['id']}.length,
        cases.length,
        reason: 'ids in $path',
      );
      for (final c in cases) {
        expect((c['text'] as String).trim(), isNotEmpty);
        expect([
          'items',
          'noItems',
          'blocked',
          'flexible',
        ], contains((c['expect'] as Map)['type']));
      }
    }
  });

  test('the first set is exactly the 100 sentences', () {
    final json = jsonDecode(
      File('test/ai/eval_quick_add.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect((json['cases'] as List).length, 100);
  });
}
