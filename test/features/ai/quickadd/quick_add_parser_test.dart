import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_parser.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_schema.dart';

String _answer(List<Map<String, Object?>> items, {List<Object?>? unclear}) =>
    jsonEncode({'items': items, if (unclear != null) 'unclear': unclear});

QuickAddProposal _parse(List<Map<String, Object?>> items) =>
    QuickAddParser.parse(_answer(items));

void main() {
  group('complete items', () {
    test('an expense keeps its amount, words, account and day', () {
      final p = _parse([
        {
          'kind': 'expense',
          'amount': 250,
          'what': ' lunch ',
          'category': 'Food',
          'account': 'bkash',
          'day_offset': -1,
          'time': '9:05',
        },
      ]);
      final i = p.items.single;
      expect(i.kind, QuickAddKind.expense);
      expect(i.amount, 250);
      expect(i.what, 'lunch');
      expect(i.category, 'Food');
      expect(i.account, 'bkash');
      expect(i.dayOffset, -1);
      expect(i.timeOfDay, '09:05');
      expect(p.questions, isEmpty);
      expect(p.dropped, 0);
    });

    test('the day defaults to today', () {
      expect(
        _parse([
          {'kind': 'income', 'amount': 45000},
        ]).items.single.dayOffset,
        0,
      );
    });

    test('money may have a fraction', () {
      expect(
        _parse([
          {'kind': 'expense', 'amount': 250.5},
        ]).items.single.amount,
        250.5,
      );
    });

    test('every kind can be complete', () {
      final p = _parse([
        {'kind': 'expense', 'amount': 1},
        {'kind': 'income', 'amount': 1},
        {
          'kind': 'transfer',
          'amount': 1000,
          'account': 'bkash',
          'to_account': 'nagad',
        },
        {'kind': 'time', 'what': 'reading', 'minutes': 90},
        {'kind': 'sleep', 'minutes': 360},
        {'kind': 'bp', 'systolic': 128, 'diastolic': 82, 'pulse': 72},
        {'kind': 'glucose', 'value': 7.2, 'context': 'after_meal'},
        {'kind': 'weight', 'value': 70.5},
      ]);
      final q = _parse([
        {'kind': 'exercise', 'what': 'walk', 'km': 3},
        {'kind': 'medicine', 'what': 'Napa', 'time': '21:00'},
      ]);
      expect(p.questions, isEmpty);
      expect(q.questions, isEmpty);
      // One answer holds up to eight entries, so the ten kinds take two answers.
      expect([...p.items, ...q.items].map((e) => e.kind), QuickAddKind.values);
    });

    test('exercise needs minutes or distance, either is enough', () {
      expect(
        _parse([
          {'kind': 'exercise', 'minutes': 45},
        ]).items.length,
        1,
      );
      expect(
        _parse([
          {'kind': 'exercise', 'km': 2},
        ]).items.length,
        1,
      );
    });

    test('whole numbers written as 90.0 are accepted for minutes', () {
      expect(
        _parse([
          {'kind': 'sleep', 'minutes': 360.0},
        ]).items.single.minutes,
        360,
      );
    });
  });

  group('missing fields become questions, never guesses', () {
    void asks(
      String name,
      Map<String, Object?> item,
      List<QuickAddField> fields,
    ) {
      test(name, () {
        final p = _parse([item]);
        expect(p.items, isEmpty);
        expect(p.questions.single.missing, fields);
        expect(p.questions.single.item.kind.name, item['kind']);
      });
    }

    asks(
      'expense without an amount',
      {'kind': 'expense', 'what': 'bazar'},
      [QuickAddField.amount],
    );
    asks(
      'income without an amount',
      {'kind': 'income'},
      [QuickAddField.amount],
    );
    asks(
      'transfer needs both accounts and an amount',
      {'kind': 'transfer'},
      [QuickAddField.amount, QuickAddField.account, QuickAddField.toAccount],
    );
    asks(
      'transfer without the target account',
      {'kind': 'transfer', 'amount': 5, 'account': 'a'},
      [QuickAddField.toAccount],
    );
    asks(
      'time without minutes',
      {'kind': 'time', 'what': 'reading'},
      [QuickAddField.minutes],
    );
    asks(
      'time without a name',
      {'kind': 'time', 'minutes': 60},
      [QuickAddField.what],
    );
    asks(
      'sleep without a duration',
      {'kind': 'sleep'},
      [QuickAddField.minutes],
    );
    asks(
      'bp without numbers',
      {'kind': 'bp'},
      [QuickAddField.systolic, QuickAddField.diastolic],
    );
    asks(
      'bp without the lower number',
      {'kind': 'bp', 'systolic': 120},
      [QuickAddField.diastolic],
    );
    asks('glucose without a value', {'kind': 'glucose'}, [QuickAddField.value]);
    asks('weight without a value', {'kind': 'weight'}, [QuickAddField.value]);
    asks(
      'exercise with neither minutes nor distance',
      {'kind': 'exercise', 'what': 'walk'},
      [QuickAddField.minutes],
    );
    asks('medicine without a name', {'kind': 'medicine'}, [QuickAddField.what]);

    test('a blank name counts as missing', () {
      final p = _parse([
        {'kind': 'medicine', 'what': '   '},
      ]);
      expect(p.questions.single.missing, [QuickAddField.what]);
    });

    test('complete and incomplete items are separated', () {
      final p = _parse([
        {'kind': 'expense', 'amount': 80},
        {'kind': 'expense', 'what': 'chal'},
      ]);
      expect(p.items.length, 1);
      expect(p.questions.length, 1);
      expect(p.isEmpty, isFalse);
    });
  });

  group('nonsense is dropped, not repaired', () {
    void drops(String name, Map<String, Object?> item) {
      test(name, () {
        final p = _parse([item]);
        expect(p.items, isEmpty);
        expect(p.questions, isEmpty);
        expect(p.dropped, 1);
        expect(p.isEmpty, isTrue);
      });
    }

    drops('an unknown kind', {'kind': 'loan', 'amount': 5});
    drops('no kind', {'amount': 5});
    drops('a day in the future', {
      'kind': 'expense',
      'amount': 5,
      'day_offset': 1,
    });
    drops('a day too far back', {
      'kind': 'expense',
      'amount': 5,
      'day_offset': -31,
    });
    drops('an amount in quotes', {'kind': 'expense', 'amount': '250'});
    drops('a zero amount', {'kind': 'expense', 'amount': 0});
    drops('a negative amount', {'kind': 'expense', 'amount': -50});
    drops('an absurd amount', {'kind': 'expense', 'amount': 1000000001});
    drops('half a minute count', {
      'kind': 'time',
      'what': 'x',
      'minutes': 90.5,
    });
    drops('more than a day of minutes', {
      'kind': 'time',
      'what': 'x',
      'minutes': 1441,
    });
    drops('zero minutes', {'kind': 'sleep', 'minutes': 0});
    drops('an impossible pressure', {
      'kind': 'bp',
      'systolic': 401,
      'diastolic': 80,
    });
    drops('a zero pressure', {'kind': 'bp', 'systolic': 0, 'diastolic': 80});
    drops('a zero pulse', {
      'kind': 'bp',
      'systolic': 120,
      'diastolic': 80,
      'pulse': 0,
    });
    drops('an impossible pulse', {
      'kind': 'bp',
      'systolic': 120,
      'diastolic': 80,
      'pulse': 301,
    });
    drops('an impossible weight', {'kind': 'weight', 'value': 100001});
    drops('an impossible distance', {'kind': 'exercise', 'km': 1001});
    drops('a day written as a word', {
      'kind': 'expense',
      'amount': 5,
      'day_offset': 'yesterday',
    });

    test('limits are inclusive', () {
      final p = _parse([
        {'kind': 'expense', 'amount': 1000000000, 'day_offset': -30},
        {'kind': 'sleep', 'minutes': 1440},
        {'kind': 'bp', 'systolic': 400, 'diastolic': 300, 'pulse': 300},
        {'kind': 'weight', 'value': 100000},
        {'kind': 'exercise', 'km': 1000},
      ]);
      expect(p.items.length, 5);
      expect(p.dropped, 0);
    });

    test('entries that are not objects are dropped', () {
      final p = QuickAddParser.parse(
        '{"items":[5,"x",null,{"kind":"expense","amount":3}]}',
      );
      expect(p.items.length, 1);
      expect(p.dropped, 3);
    });

    test('a bad entry does not spoil the good ones around it', () {
      final p = _parse([
        {'kind': 'expense', 'amount': 10},
        {'kind': 'nope'},
        {'kind': 'income', 'amount': 20},
      ]);
      expect(p.items.map((e) => e.kind), [
        QuickAddKind.expense,
        QuickAddKind.income,
      ]);
      expect(p.dropped, 1);
    });

    test('only the first eight entries are read', () {
      final p = _parse([
        for (var i = 0; i < 12; i++) {'kind': 'expense', 'amount': i + 1},
      ]);
      expect(p.items.length, QuickAddSchema.maxItems);
    });
  });

  group('hours and minutes are added up by Dart', () {
    int? total(Map<String, Object?> f) => _parse([
      {'kind': 'time', 'what': 'x', ...f},
    ]).items.singleOrNull?.minutes;

    test('hours alone', () {
      expect(total({'hours': 2}), 120);
      expect(total({'hours': 1.5}), 90);
      expect(total({'hours': 0.5}), 30);
    });
    test('hours and minutes together', () {
      expect(total({'hours': 1, 'minutes': 30}), 90);
      expect(total({'hours': 2, 'minutes': 5}), 125);
    });
    test('minutes alone', () {
      expect(total({'minutes': 45}), 45);
    });
    test('a fraction of an hour is rounded to a whole minute', () {
      expect(total({'hours': 0.33}), 20);
      expect(total({'hours': 1.01}), 61);
    });
    test('a day is the most that can be added up', () {
      expect(total({'hours': 24}), 1440);
      expect(total({'hours': 24, 'minutes': 1}), isNull);
      expect(total({'hours': 25}), isNull);
    });
    test('impossible hours drop the entry', () {
      expect(total({'hours': 0}), isNull);
      expect(total({'hours': -1}), isNull);
      expect(total({'hours': '2'}), isNull);
    });
    test('no hours and no minutes is a missing duration, not zero', () {
      final p = _parse([
        {'kind': 'time', 'what': 'x'},
      ]);
      expect(p.questions.single.missing, [QuickAddField.minutes]);
    });
    test('sleep and exercise use hours too', () {
      final p = _parse([
        {'kind': 'sleep', 'hours': 6.5},
        {'kind': 'exercise', 'what': 'gym', 'hours': 0.75},
      ]);
      expect(p.items[0].minutes, 390);
      expect(p.items[1].minutes, 45);
    });
  });

  group('times', () {
    String? time(Object? t) => _parse([
      {'kind': 'medicine', 'what': 'x', 'time': t},
    ]).items.single.timeOfDay;

    test('valid times are written as HH:MM', () {
      expect(time('21:00'), '21:00');
      expect(time('9:05'), '09:05');
      expect(time('00:00'), '00:00');
      expect(time('23:59'), '23:59');
      expect(time(' 07:30 '), '07:30');
    });

    test('unclear times are ignored, the record is kept', () {
      for (final bad in ['24:00', '9pm', '12:60', '', null, 21, 'night']) {
        expect(time(bad), isNull, reason: '$bad');
      }
    });
  });

  group('the unclear list and the answer shape', () {
    test('unclear parts are kept, blanks and non-text removed', () {
      final p = QuickAddParser.parse(
        _answer(
          [
            {'kind': 'expense', 'amount': 1},
          ],
          unclear: [' amount of tea ', '', 5, null],
        ),
      );
      expect(p.unclear, ['amount of tea']);
    });

    test('a missing unclear list is fine', () {
      expect(
        _parse([
          {'kind': 'expense', 'amount': 1},
        ]).unclear,
        isEmpty,
      );
    });

    test('an empty list of items is an empty proposal', () {
      final p = _parse([]);
      expect(p.isEmpty, isTrue);
    });

    test('text that is not JSON throws', () {
      expect(
        () => QuickAddParser.parse('hello'),
        throwsA(isA<QuickAddParseException>()),
      );
      expect(
        () => QuickAddParser.parse(''),
        throwsA(isA<QuickAddParseException>()),
      );
    });

    test('JSON that is not an object throws', () {
      expect(
        () => QuickAddParser.parse('[1,2]'),
        throwsA(isA<QuickAddParseException>()),
      );
    });

    test('an object without items throws', () {
      expect(
        () => QuickAddParser.parse('{"unclear":[]}'),
        throwsA(isA<QuickAddParseException>()),
      );
      expect(
        () => QuickAddParser.parse('{"items":"x"}'),
        throwsA(isA<QuickAddParseException>()),
      );
    });
  });

  group('the schema', () {
    final schema = jsonDecode(QuickAddSchema.build()) as Map<String, dynamic>;
    final item =
        (schema['properties']['items']['items']) as Map<String, dynamic>;
    final props = item['properties'] as Map<String, dynamic>;

    test('lists every kind and requires only the kind', () {
      expect(props['kind']['enum'], [
        for (final k in QuickAddKind.values) k.name,
      ]);
      expect(item['required'], ['kind']);
      expect(schema['required'], ['items']);
    });

    test('limits the number of items and the day range', () {
      expect(
        schema['properties']['items']['maxItems'],
        QuickAddSchema.maxItems,
      );
      expect(props['day_offset']['minimum'], QuickAddSchema.minDayOffset);
      expect(props['day_offset']['maximum'], 0);
    });

    test('every field the parser reads is in the schema', () {
      expect(
        props.keys,
        containsAll([
          'kind',
          'amount',
          'what',
          'category',
          'account',
          'to_account',
          'minutes',
          'systolic',
          'diastolic',
          'pulse',
          'value',
          'km',
          'context',
          'day_offset',
          'time',
        ]),
      );
    });
  });
}
