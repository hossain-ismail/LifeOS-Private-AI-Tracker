import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';

import 'wide_rules_cases.dart';
import 'wide_rules_unseen_cases.dart';

String show(ProposedItem i) {
  String n(num v) => v == v.truncate() ? '${v.truncate()}' : '$v';
  final b = StringBuffer(i.kind.name);
  if (i.kind == QuickAddKind.bp) {
    if (i.systolic != null) b.write(' s${i.systolic} d${i.diastolic}');
    if (i.pulse != null) b.write(' p${i.pulse}');
  } else {
    if (i.amount != null) b.write(' a${n(i.amount!)}');
    if (i.minutes != null) b.write(' m${i.minutes}');
    if (i.km != null) b.write(' k${n(i.km!)}');
    if (i.value != null) b.write(' v${n(i.value!)}');
  }
  if (i.dayOffset != 0) b.write('@${i.dayOffset}');
  return b.toString();
}

Future<(int, List<String>)> _run(List<(String, String)> cases) async {
  final lex = QuickLexicon.parse(
    File('assets/quickadd/lexicon.json').readAsStringSync(),
  );
  final service = QuickAddService(lexicon: lex);
  var ok = 0;
  final fails = <String>[];
  for (final (text, want) in cases) {
    final p = await service.understand(text, const QuickAddContext());
    final got = [
      for (final i in p.items) show(i),
      for (final q in p.questions) '?${show(q.item)}',
      for (final u in p.unclear) 'UNCLEAR',
    ].join(' | ');
    if (got == want) {
      ok++;
    } else {
      fails.add('$text\n    want: $want\n    got:  $got');
    }
  }
  return (ok, fails);
}

void main() {
  test('wide rules (tuned set)', () async {
    final (ok, fails) = await _run(wideCases);
    expect(fails, isEmpty, reason: '$ok / ${wideCases.length}');
  });

  test('wide rules (unseen set)', () async {
    final (ok, fails) = await _run(wideUnseenCases);
    // ignore: avoid_print
    print('UNSEEN $ok / ${wideUnseenCases.length}\n${fails.join('\n')}');
    expect(fails, isEmpty, reason: '$ok / ${wideUnseenCases.length}');
  });
}
