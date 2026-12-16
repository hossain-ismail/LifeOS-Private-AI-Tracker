import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';

import '../models/fakes.dart';

void main() {
  final lexicon = QuickLexicon.parse(
    File('assets/quickadd/lexicon.json').readAsStringSync(),
  );
  const context = QuickAddContext(accounts: ['Cash', 'bKash']);
  late FakeLlmEngine engine;

  QuickAddService service({bool withEngine = true}) =>
      QuickAddService(lexicon: lexicon, engine: withEngine ? engine : null);

  setUp(() {
    engine = FakeLlmEngine()..loadedNow = true;
  });

  String model(Map<String, Object?> item) => '{"items":[${_json(item)}]}';

  group('rules only', () {
    test(
      'several records from one message, with a day carried forward',
      () async {
        final p = await service(withEngine: false).understand(
          'gotokal bazar 600 taka, rickshaw 80, ajke cha 30',
          context,
        );
        expect(p.items.map((i) => [i.kind, i.amount, i.dayOffset]), [
          [QuickAddKind.expense, 600.0, -1],
          [QuickAddKind.expense, 80.0, -1],
          [QuickAddKind.expense, 30.0, 0],
        ]);
        expect(engine.requests, isEmpty);
      },
    );

    test(
      'the first clause keeps today when only a later clause names a day',
      () async {
        final p = await service(withEngine: false)
            .understand('bazar 100, kalke bazar 200', context);
        expect(p.items.map((i) => i.dayOffset), [0, -1]);
      },
    );

    test('a question mark means Ask: no records at all', () async {
      for (final q in [
        'How much did I spend on food 500?',
        'এই মাসে কত খরচ হলো?',
        'koto 200？',
      ]) {
        final p = await service(withEngine: false).understand(q, context);
        expect(p.isEmpty, isTrue, reason: q);
      }
    });

    test('Bangla digits and number words are understood', () async {
      final p = await service(withEngine: false)
          .understand('বাজার ৮৫০ টাকা নগদে, goru mangsho atsho taka', context);
      expect(p.items.map((i) => i.amount), [850.0, 800.0]);
    });

    test('incomplete records become questions', () async {
      final p = await service(withEngine: false)
          .understand('bazar korlam, napa khaisi', context);
      expect(p.items.map((i) => i.kind), [QuickAddKind.medicine]);
      expect(p.questions.single.missing, [QuickAddField.amount]);
    });

    test('clauses with no number and no meaning are ignored quietly', () async {
      final p = await service(withEngine: false)
          .understand('ajke chuti, kalke ghum hoy nai', context);
      expect(p.items, isEmpty);
      expect(p.unclear, isEmpty);
    });

    test('the model is never used for what the rules understood', () async {
      final s = service();
      await s.understand('lunch 250, studied 2 hours', context);
      expect(s.modelCalls, 0);
      expect(engine.requests, isEmpty);
    });

    test(
      'a lone pulse joins the blood pressure reading, before or after it',
      () async {
        var p = await service(withEngine: false)
            .understand('pulse 80, BP 140/90', context);
        expect([p.items.single.systolic, p.items.single.pulse], [140, 80]);
        expect(p.questions, isEmpty);
        p = await service(withEngine: false)
            .understand('BP 140/90, pulse 80', context);
        expect(p.items.single.pulse, 80);
        // Without a reading to join, the pulse stays a question.
        p = await service(withEngine: false).understand('pulse 80', context);
        expect(p.items, isEmpty);
        expect(p.questions.single.item.pulse, 80);
        // A pulse is not given to a pressure that already has one.
        p = await service(withEngine: false)
            .understand('BP 140/90 pulse 70, pulse 80', context);
        expect(p.items.single.pulse, 70);
      },
    );
  });

  group('the user\'s own account names', () {
    Future<List<ProposedItem>> run(String text, List<String> names) async =>
        (await service(
          withEngine: false,
        ).understand(text, QuickAddContext(accounts: names))).items;

    test('an account with its own name is recognised', () async {
      final i = (await run('rocket e 500 taka dilam', [
        'Cash',
        'Rocket',
      ])).single;
      expect(
        [i.kind, i.account, i.amount, i.what],
        [QuickAddKind.expense, 'rocket', 500.0, isNull],
      );
    });
    test(
      'a transfer between a known account and one of the user\'s own',
      () async {
        final i = (await run('moved 500 from bkash to rocket', [
          'bKash',
          'Rocket',
        ])).single;
        expect(
          [i.kind, i.account, i.toAccount],
          [QuickAddKind.transfer, 'bkash', 'rocket'],
        );
      },
    );
    test('a name of several words', () async {
      final i = (await run('city bank theke bkash e 900 taka nilam', [
        'City Bank',
        'bKash',
      ])).single;
      expect(
        [i.kind, i.account, i.toAccount],
        [QuickAddKind.transfer, 'city bank', 'bkash'],
      );
    });
    test('the user\'s bKash account is not counted twice', () async {
      final i = (await run('bkash e 500 taka dilam', ['bKash', 'Cash'])).single;
      expect(i.kind, QuickAddKind.expense);
      expect(i.account, 'bkash');
    });
    test('a name that is not in the message changes nothing', () async {
      final i = (await run('lunch 250', ['Rocket'])).single;
      expect(i.account, isNull);
    });
    test('without names the rules still know the common ones', () async {
      final i = (await run('bikash e 500 taka dilam', const [])).single;
      expect(i.account, 'bkash');
    });
  });

  group('the model, only for a clause with numbers the rules cannot place', () {
    // "5 kg" has a number, but it is a quantity, not a price.
    const clause = 'mangoes 5 kg';

    test('its answer is used when every number is the user\'s own', () async {
      engine.answers.add(
        model({'kind': 'expense', 'amount': 5, 'what': 'mangoes'}),
      );
      final s = service();
      final p = await s.understand(clause, context);
      expect(s.modelCalls, 1);
      expect(p.items.single.amount, 5);
      expect(engine.requests.single.user, clause);
    });

    test('a number the user never wrote is thrown away', () async {
      engine.answers.add(model({'kind': 'expense', 'amount': 999}));
      final p = await service().understand(clause, context);
      expect(p.items, isEmpty);
      expect(p.dropped, 1);
      expect(p.unclear, [clause]);
    });

    test('every numeric field is checked', () async {
      for (final bad in [
        {'kind': 'weight', 'value': 77},
        {'kind': 'exercise', 'km': 77},
        {'kind': 'bp', 'systolic': 77, 'diastolic': 5},
        {'kind': 'bp', 'systolic': 5, 'diastolic': 77},
        {'kind': 'bp', 'systolic': 5, 'diastolic': 5, 'pulse': 77},
        {'kind': 'time', 'what': 'x', 'minutes': 77},
      ]) {
        engine.answers.add(model(bad));
        final p = await service().understand(clause, context);
        expect(p.items, isEmpty, reason: '$bad');
      }
    });

    test(
      'hours the user wrote are fine; the minutes are added up by Dart',
      () async {
        engine.answers.add(model({'kind': 'time', 'what': 'x', 'hours': 5}));
        var p = await service().understand(clause, context);
        expect(p.items.single.minutes, 300);
        engine.answers.add(
          model({'kind': 'time', 'what': 'x', 'hours': 4, 'minutes': 6}),
        );
        p = await service().understand('mangoes 5 kg 4 5', context);
        expect(p.items, isEmpty, reason: '6 is not a number the user wrote');
        // 4 hours and 5 minutes, both written by the user, is fine.
        engine.answers.add(
          model({'kind': 'time', 'what': 'x', 'hours': 4, 'minutes': 5}),
        );
        p = await service().understand('mangoes 5 kg 4 5', context);
        expect(p.items.single.minutes, 245);
      },
    );

    test(
      'the day always comes from the user\'s words, not the model',
      () async {
        engine.answers.add(
          '{"items":[{"kind":"expense","amount":5,"day_offset":-7}]}',
        );
        final p = await service().understand('kalke mangoes 5 kg', context);
        expect(p.items.single.dayOffset, -1);
      },
    );

    test('no model installed: the clause is reported as unclear', () async {
      final p = await service(withEngine: false).understand(clause, context);
      expect(p.unclear, [clause]);
      expect(p.items, isEmpty);
    });

    test('a model that is not loaded is treated as no model', () async {
      engine.loadedNow = false;
      final p = await service().understand(clause, context);
      expect(p.unclear, [clause]);
      expect(engine.requests, isEmpty);
    });

    test(
      'a failing model or a broken answer is reported, never thrown',
      () async {
        engine.failComplete = true;
        var p = await service().understand(clause, context);
        expect(p.unclear, [clause]);
        engine.failComplete = false;
        engine.answers.add('not json');
        p = await service().understand(clause, context);
        expect(p.unclear, [clause]);
      },
    );

    test(
      'an answer with no records adds nothing and does not complain',
      () async {
        engine.answers.add('{"items":[]}');
        final p = await service().understand(clause, context);
        expect(p.items, isEmpty);
        expect(p.unclear, isEmpty);
      },
    );

    test(
      'an incomplete pressure keeps its question and does not lend its pulse',
      () async {
        engine.answers.add(
          '{"items":[{"kind":"bp","systolic":5,"diastolic":7},'
          '{"kind":"bp","systolic":5,"pulse":7}]}',
        );
        final p = await service().understand('mangoes 5 kg 7 kg', context);
        expect(p.items.single.pulse, isNull);
        expect(p.questions.single.item.pulse, 7);
      },
    );

    test('a record the model could not finish becomes a question, with a safe number', () async {
      engine.answers.add(
        '{"items":[{"kind":"time","what":"x","minutes":999}]}',
      );
      var p = await service().understand('mangoes 5 kg', context);
      expect(p.questions, isEmpty);
      expect(p.unclear, ['mangoes 5 kg']);
      engine.answers.add('{"items":[{"kind":"expense","what":"mangoes"}]}');
      p = await service().understand('mangoes 5 kg', context);
      expect(p.questions.single.missing, [QuickAddField.amount]);
      expect(p.unclear, isEmpty);
    });

    test('the model is asked about one clause at a time', () async {
      engine.answers.addAll([
        model({'kind': 'expense', 'amount': 5}),
        model({'kind': 'expense', 'amount': 3}),
      ]);
      final s = service();
      final p = await s.understand('mangoes 5 kg, apples 3 kg', context);
      expect(s.modelCalls, 2);
      expect(p.items.map((i) => i.amount), [5.0, 3.0]);
    });
  });
}

String _json(Map<String, Object?> m) =>
    '{${m.entries.map((e) => '"${e.key}":${e.value is String ? '"${e.value}"' : e.value}').join(',')}}';
