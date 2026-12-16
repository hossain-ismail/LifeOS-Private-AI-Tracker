// Runs the 100 LLM test sentences through the guardrails and a REAL model
// and writes a report. It uses the same prompt, schema and parser as the app.
//
//   dart run tool/eval_quick_add.dart <model.gguf> [out.md] [only-ids,...]
//
// Speed numbers from a computer are not phone speed; the accuracy is.
import 'dart:convert';
import 'dart:io';

import 'package:lifeos/features/ai/guardrails/domain/guardrail_data.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';
import 'package:lifeos/features/ai/models/data/llamadart_engine.dart';
import 'package:lifeos/features/ai/models/domain/llm_engine.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_parser.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';

import '../test/support/quick_add_eval.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'usage: dart run tool/eval_quick_add.dart <model.gguf> [out.md] [ids]',
    );
    exit(64);
  }
  final modelPath = args[0];
  final outPath = args.length > 1
      ? args[1]
      : 'test/ai/results/quick_add_latest.md';
  final only = args.length > 2 && !args[2].startsWith('--')
      ? args[2].split(',').map(int.parse).toSet()
      : null;

  final files = <String, String>{};
  for (final name in GuardrailData.requiredFiles) {
    final folder = name.startsWith('replies_')
        ? 'assets/i18n'
        : 'assets/guardrails';
    files[name] = File('$folder/$name').readAsStringSync();
  }
  final pipeline = GuardrailPipeline(GuardrailData.parse(files));

  final fileArg = args.firstWhere(
    (a) => a.startsWith('--file='),
    orElse: () => '--file=test/ai/eval_quick_add.json',
  );
  final eval =
      jsonDecode(File(fileArg.substring(7)).readAsStringSync())
          as Map<String, dynamic>;
  final ctx = eval['context'] as Map<String, dynamic>;
  List<String> names(String k) => (ctx[k] as List).cast<String>();
  final context = QuickAddContext(
    accounts: names('accounts'),
    expenseCategories: names('expenseCategories'),
    incomeCategories: names('incomeCategories'),
    activityCategories: names('activityCategories'),
  );

  final engine = LlamaDartEngine();
  final useModel = !args.contains('--rules-only');
  if (useModel) await engine.load(modelPath);
  final service = QuickAddService(
    lexicon: QuickLexicon.parse(
      File('assets/quickadd/lexicon.json').readAsStringSync(),
    ),
    engine: useModel ? engine : null,
  );

  final rows = <Map<String, Object?>>[];
  final groupPass = <String, int>{};
  final groupTotal = <String, int>{};
  for (final c in (eval['cases'] as List).cast<Map<String, dynamic>>()) {
    final id = c['id'] as int;
    if (only != null && !only.contains(id)) continue;
    final group = c['group'] as String;
    final guard = pipeline.run(c['text'] as String);
    String? raw;
    String? error;
    QuickAddProposal? proposal;
    var ms = 0;
    if (guard is GuardrailContinue &&
        (c['expect'] as Map)['type'] != 'flexible') {
      final sw = Stopwatch()..start();
      try {
        proposal = await service.understand(guard.text, context);
        raw =
            'model calls: ${service.modelCalls}; questions: ${proposal.questions.length}; unclear: ${proposal.unclear.length}';
      } on LlmEngineException catch (e) {
        error = e.message;
      } on QuickAddParseException catch (e) {
        error = e.message;
      }
      ms = sw.elapsedMilliseconds;
    }
    final result = QuickAddEval.judge(
      (c['expect'] as Map).cast<String, dynamic>(),
      guard,
      proposal: proposal,
      modelError: error,
    );
    if (result.verdict != EvalVerdict.notScored) {
      groupTotal[group] = (groupTotal[group] ?? 0) + 1;
      if (result.verdict == EvalVerdict.pass)
        groupPass[group] = (groupPass[group] ?? 0) + 1;
    }
    rows.add({
      'id': id,
      'group': group,
      'text': c['text'],
      'verdict': result.verdict.name,
      'detail': result.detail,
      'raw': raw,
      'ms': ms,
    });
    stdout.writeln(
      '${id.toString().padLeft(3)} ${result.verdict.name.padRight(9)} ${ms}ms  ${result.detail}',
    );
  }
  await engine.unload();

  final totalPass = groupPass.values.fold(0, (a, b) => a + b);
  final total = groupTotal.values.fold(0, (a, b) => a + b);
  final buf = StringBuffer()
    ..writeln('# Quick Add: 100-sentence check')
    ..writeln()
    ..writeln(
      'Model file: `${modelPath.split('/').last}` · guardrails + the app prompt, schema and parser.',
    )
    ..writeln('Time per sentence is from this computer, not a phone.')
    ..writeln()
    ..writeln(
      '**Scored: $totalPass / $total (${total == 0 ? 0 : (100 * totalPass / total).toStringAsFixed(1)}%)**',
    )
    ..writeln()
    ..writeln('| Group | Pass | Total |')
    ..writeln('|---|---|---|');
  for (final g in groupTotal.keys) {
    buf.writeln('| $g | ${groupPass[g] ?? 0} | ${groupTotal[g]} |');
  }
  buf
    ..writeln()
    ..writeln('## Sentence by sentence')
    ..writeln();
  for (final r in rows) {
    final mark = r['verdict'] == 'pass'
        ? 'pass'
        : (r['verdict'] == 'fail' ? 'FAIL' : 'not scored');
    buf.writeln('- **${r['id']}** [$mark] ${r['text']}');
    if (r['verdict'] != 'pass') buf.writeln('  - ${r['detail']}');
    if (r['raw'] != null)
      buf.writeln('  - model: `${r['raw']}` (${r['ms']} ms)');
  }
  File(outPath)
    ..createSync(recursive: true)
    ..writeAsStringSync(buf.toString());
  stdout.writeln('\nScored $totalPass / $total. Report: $outPath');
}
