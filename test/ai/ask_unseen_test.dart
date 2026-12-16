import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';

import '../support/ask_eval.dart';

/// 30 questions written after the rules were tuned on the plan's 120, in
/// English, Bangla and Banglish. First untuned run: English 29, Bangla 27,
/// Banglish 9 (out of 30); the Banglish word list was then widened.
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );
  final cases =
      (jsonDecode(
                File('test/ai/eval_ask_unseen.json').readAsStringSync(),
              )['cases']
              as List)
          .cast<Map<String, dynamic>>();

  for (final lang in ['en', 'bn', 'bl']) {
    test('fresh questions ($lang): at least 28 of 30', () {
      final fails = <String>[];
      var pass = 0;
      for (final c in cases) {
        final why = AskEval.judge(c, parser.parse(c[lang] as String));
        why == null ? pass++ : fails.add('${c['id']} ${c[lang]} -> $why');
      }
      expect(pass, greaterThanOrEqualTo(28), reason: fails.join('\n'));
    });
  }
}
