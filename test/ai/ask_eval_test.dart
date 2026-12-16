import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';

import '../support/ask_eval.dart';

/// The plan's 120 Ask questions, in English and Bangla, through the rules
/// (no model).
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );
  final cases =
      (jsonDecode(File('test/ai/eval_ask.json').readAsStringSync())['cases']
              as List)
          .cast<Map<String, dynamic>>();

  (int, int, List<String>) score(String lang) {
    var pass = 0;
    final fails = <String>[];
    for (final c in cases) {
      final why = AskEval.judge(c, parser.parse(c[lang] as String));
      if (why == null) {
        pass++;
      } else {
        fails.add('${c['id']} ${c[lang]} -> $why');
      }
    }
    return (pass, cases.length, fails);
  }

  test('the file holds 120 questions with both languages', () {
    expect(cases.length, 120);
    for (final c in cases) {
      expect((c['en'] as String).trim(), isNotEmpty);
      expect((c['bn'] as String).trim(), isNotEmpty);
    }
  });

  for (final lang in ['en', 'bn']) {
    test('rules score ($lang)', () {
      final (pass, total, fails) = score(lang);
      // ignore: avoid_print
      print('[$lang] $pass / $total\n${fails.join('\n')}');
      expect(pass, greaterThanOrEqualTo(117), reason: fails.join('\n'));
    });
  }
}
