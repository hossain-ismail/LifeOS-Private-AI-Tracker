import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_card.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_resolver.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/default_categories.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/time/domain/default_activities.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

Account _acct(
  String id,
  String name,
  AccountType type,
  int order, {
  bool archived = false,
  Currency? currency,
}) => Account(
  id: id,
  name: name,
  type: type,
  currency: currency ?? Currencies.bdt,
  openingBalanceMinor: 0,
  archived: archived,
  sortOrder: order,
);

List<Category> _defaultCategories() {
  var order = 0;
  return [
    for (final c in DefaultCategories.all)
      Category(
        id: 'c-${c.key}',
        systemKey: c.key,
        name: null,
        type: c.type,
        iconKey: c.iconKey,
        colorValue: c.colorValue,
        archived: false,
        sortOrder: order++,
      ),
  ];
}

List<ActivityCategory> _defaultActivities() => [
  for (var i = 0; i < DefaultActivities.all.length; i++)
    ActivityCategory(
      id: 'k-${DefaultActivities.all[i].key}',
      systemKey: DefaultActivities.all[i].key,
      name: null,
      iconKey: 'x',
      colorValue: 0,
      archived: false,
      sortOrder: i,
    ),
];

void main() {
  final lexicon = QuickLexicon.parse(
    File('assets/quickadd/lexicon.json').readAsStringSync(),
  );
  // 13 December 2026, 16:00 in Dhaka (10:00 UTC).
  final now = DateTime.utc(2026, 12, 13, 10);
  UserClock clockAt(DateTime t) =>
      UserClock(FakeTimezones(), 'Asia/Dhaka', now: () => t);
  final clock = clockAt(now);
  final today = clock.today();

  final accounts = [
    _acct('a-bkash', 'bKash', AccountType.mobile, 0),
    _acct('a-nagad', 'Nagad', AccountType.mobile, 1),
    _acct('a-bank', 'DBBL', AccountType.bank, 2),
    _acct('a-cash', 'Wallet', AccountType.cash, 3),
    _acct('a-old', 'Old bKash', AccountType.mobile, 4, archived: true),
  ];

  ResolveData data({
    List<Account>? accts,
    List<Category>? cats,
    List<ActivityCategory>? acts,
    List<Medicine>? meds,
    Currency? currency,
    UserClock? clk,
    List<RecentMoney> recent = const [],
  }) => ResolveData(
    accounts: accts ?? accounts,
    categories: cats ?? _defaultCategories(),
    activities: acts ?? _defaultActivities(),
    medicines: meds ?? const [],
    currency: currency ?? Currencies.bdt,
    clock: clk ?? clock,
    lexicon: lexicon,
    recent: recent,
  );

  QuickAddCard resolve(
    ProposedItem item, {
    ResolveData? d,
    CardChoices choices = const CardChoices(),
  }) => QuickAddResolver(d ?? data()).resolve(item, choices: choices);

  group('money', () {
    test('an expense uses the named account, the category, the amount in small units', () {
      final c = resolve(
        const ProposedItem(
          kind: QuickAddKind.expense,
          amount: 250,
          what: 'lunch',
          category: 'Food',
          account: 'bkash',
        ),
      );
      final d = (c.draft as MoneyCardDraft).draft;
      expect(c.canSave, isTrue);
      expect(d.accountId, 'a-bkash');
      expect(d.categoryId, 'c-food');
      expect(d.amountMinor, 25000);
      expect(d.note, 'Lunch');
      expect(d.type, TransactionType.expense);
      expect(d.source.name, 'aiChat');
      expect(d.occurredAt, now);
      expect([c.accountName, c.category!.systemKey], ['bKash', 'food']);
    });

    test('an income uses an income category', () {
      final c = resolve(
        const ProposedItem(
          kind: QuickAddKind.income,
          amount: 45000,
          what: 'salary',
          category: 'Salary',
          account: 'bank',
        ),
      );
      final d = (c.draft as MoneyCardDraft).draft;
      expect(
        [d.type, d.categoryId, d.accountId],
        [TransactionType.income, 'c-salary', 'a-bank'],
      );
    });

    test('fractions are kept in small units', () {
      final d =
          (resolve(
                    const ProposedItem(
                      kind: QuickAddKind.expense,
                      amount: 250.5,
                    ),
                  ).draft
                  as MoneyCardDraft)
              .draft;
      expect(d.amountMinor, 25050);
    });

    test('a currency without small units is not multiplied', () {
      final yen = Currency(
        code: 'JPY',
        symbol: '¥',
        name: 'Yen',
        minorUnitDigits: 0,
      );
      final d =
          (resolve(
                    const ProposedItem(kind: QuickAddKind.expense, amount: 500),
                    d: data(currency: yen),
                  ).draft
                  as MoneyCardDraft)
              .draft;
      expect(d.amountMinor, 500);
    });

    test('an amount too small to count is a problem', () {
      final c = resolve(
        const ProposedItem(kind: QuickAddKind.expense, amount: 0.001),
      );
      expect(c.problems, [CardProblem.badAmount]);
      expect(c.draft, isNull);
    });

    test(
      'no account named: the first open account is used, archived ones never',
      () {
        final c = resolve(
          const ProposedItem(kind: QuickAddKind.expense, amount: 5),
        );
        expect((c.draft as MoneyCardDraft).draft.accountId, 'a-bkash');
        final onlyOld = resolve(
          const ProposedItem(kind: QuickAddKind.expense, amount: 5),
          d: data(accts: [accounts.last]),
        );
        expect(onlyOld.problems, [CardProblem.needsAccount]);
      },
    );

    test(
      'a named account the user does not have is a problem, not a guess',
      () {
        final c = resolve(
          const ProposedItem(
            kind: QuickAddKind.expense,
            amount: 5,
            account: 'nagad',
          ),
          d: data(accts: [accounts[0]]),
        );
        expect(c.problems, [CardProblem.unknownAccount]);
        expect(c.canSave, isFalse);
      },
    );

    test('an archived account is not matched by name', () {
      final c = resolve(
        const ProposedItem(
          kind: QuickAddKind.expense,
          amount: 5,
          account: 'Old bKash',
        ),
      );
      expect(c.problems, [CardProblem.unknownAccount]);
    });

    test(
      'accounts are found by the user\'s own name, a known word, or kind',
      () {
        String? id(String name, {List<Account>? accts}) {
          final c = resolve(
            ProposedItem(kind: QuickAddKind.expense, amount: 5, account: name),
            d: data(accts: accts),
          );
          return c.draft == null
              ? null
              : (c.draft as MoneyCardDraft).draft.accountId;
        }

        expect(id('dbbl'), 'a-bank');
        expect(id('DBBL'), 'a-bank');
        expect(id('bank'), 'a-bank');
        expect(id('cash'), 'a-cash');
        expect(id('bikash'), 'a-bkash');
        expect(id('বিকাশ'), 'a-bkash');
        expect(id('nogod'), 'a-nagad');
        // Two bank accounts: "bank" is not enough to choose one.
        expect(
          id(
            'bank',
            accts: [accounts[2], _acct('a-b2', 'City', AccountType.bank, 9)],
          ),
          isNull,
        );
        // Two cash accounts too.
        expect(
          id(
            'cash',
            accts: [accounts[3], _acct('a-c2', 'Drawer', AccountType.cash, 9)],
          ),
          isNull,
        );
      },
    );

    test('choices from the user override everything', () {
      final c = resolve(
        const ProposedItem(
          kind: QuickAddKind.expense,
          amount: 5,
          account: 'nagad',
          category: 'Food',
        ),
        choices: const CardChoices(accountId: 'a-bank', categoryId: 'c-rent'),
      );
      final d = (c.draft as MoneyCardDraft).draft;
      expect([d.accountId, d.categoryId], ['a-bank', 'c-rent']);
    });

    test(
      'categories: built-in by name, "other", the user\'s own, and fallbacks',
      () {
        String cat(ProposedItem i, {List<Category>? cats}) =>
            ((resolve(i, d: data(cats: cats)).draft as MoneyCardDraft).draft)
                .categoryId;
        expect(
          cat(
            const ProposedItem(
              kind: QuickAddKind.expense,
              amount: 5,
              category: 'Groceries',
            ),
          ),
          'c-groceries',
        );
        expect(
          cat(
            const ProposedItem(
              kind: QuickAddKind.expense,
              amount: 5,
              category: 'Other',
            ),
          ),
          'c-other_expense',
        );
        expect(
          cat(const ProposedItem(kind: QuickAddKind.expense, amount: 5)),
          'c-other_expense',
        );
        expect(
          cat(
            const ProposedItem(
              kind: QuickAddKind.expense,
              amount: 5,
              category: 'Nonsense',
            ),
          ),
          'c-other_expense',
        );
        expect(
          cat(
            const ProposedItem(
              kind: QuickAddKind.income,
              amount: 5,
              category: 'Gift',
            ),
          ),
          'c-gift',
        );
        final own = Category(
          id: 'own-coffee',
          systemKey: null,
          name: 'Coffee',
          type: CategoryType.expense,
          iconKey: 'x',
          colorValue: 0,
          archived: false,
          sortOrder: 99,
        );
        expect(
          cat(
            const ProposedItem(
              kind: QuickAddKind.expense,
              amount: 5,
              what: 'coffee',
              category: 'Food',
            ),
            cats: [..._defaultCategories(), own],
          ),
          'own-coffee',
        );
        expect(
          cat(
            const ProposedItem(
              kind: QuickAddKind.expense,
              amount: 5,
              category: 'Coffee',
            ),
            cats: [..._defaultCategories(), own],
          ),
          'own-coffee',
        );
        // A category of the wrong kind is never used.
        expect(
          cat(
            const ProposedItem(
              kind: QuickAddKind.income,
              amount: 5,
              category: 'Food',
            ),
          ),
          'c-other_income',
        );
      },
    );

    test('when "other" is gone, the first category of that kind is used; none at all is a problem', () {
      final noOther = _defaultCategories()
          .where((c) => c.systemKey != 'other_expense')
          .toList();
      final c = resolve(
        const ProposedItem(
          kind: QuickAddKind.expense,
          amount: 5,
          category: 'Nonsense',
        ),
        d: data(cats: noOther),
      );
      expect((c.draft as MoneyCardDraft).draft.categoryId, 'c-food');
      final none = resolve(
        const ProposedItem(kind: QuickAddKind.expense, amount: 5),
        d: data(cats: const []),
      );
      expect(none.problems, [CardProblem.noCategory]);
    });

    test('the time: now for today, noon for another day, the said time but never the future', () {
      DateTime at(ProposedItem i) =>
          ((resolve(i).draft as MoneyCardDraft).draft).occurredAt;
      expect(
        at(const ProposedItem(kind: QuickAddKind.expense, amount: 5)),
        now,
      );
      // Yesterday 12:00 in Dhaka is 06:00 UTC.
      expect(
        at(
          const ProposedItem(
            kind: QuickAddKind.expense,
            amount: 5,
            dayOffset: -1,
          ),
        ),
        DateTime.utc(2026, 12, 12, 6),
      );
      expect(
        at(
          const ProposedItem(
            kind: QuickAddKind.expense,
            amount: 5,
            timeOfDay: '09:00',
          ),
        ),
        DateTime.utc(2026, 12, 13, 3),
      );
      expect(
        at(
          const ProposedItem(
            kind: QuickAddKind.expense,
            amount: 5,
            timeOfDay: '23:00',
          ),
        ),
        now,
      );
      expect(
        at(
          const ProposedItem(
            kind: QuickAddKind.expense,
            amount: 5,
            dayOffset: -1,
            timeOfDay: '23:00',
          ),
        ),
        DateTime.utc(2026, 12, 12, 17),
      );
    });

    test('a very large amount gets a warning, a normal one does not', () {
      List<CardWarning> w(double amount) =>
          resolve(ProposedItem(kind: QuickAddKind.expense, amount: amount))
              .warnings;
      expect(w(49999), isEmpty);
      expect(w(50000), [CardWarning.largeAmount]);
      expect(w(250), isEmpty);
    });

    test('ten times the usual in that category is a warning; with little history it is not', () {
      RecentMoney r(int minor) => RecentMoney(
        amountMinor: minor,
        day: today.addDays(-3),
        type: TransactionType.expense,
        categoryId: 'c-food',
      );
      final usual = [r(20000), r(25000), r(30000)];
      List<CardWarning> w(double amount, List<RecentMoney> recent) => resolve(
        ProposedItem(
          kind: QuickAddKind.expense,
          amount: amount,
          category: 'Food',
        ),
        d: data(recent: recent),
      ).warnings;
      expect(w(5000, usual), [CardWarning.largeAmount]);
      expect(w(2000, usual), isEmpty);
      // Ten times a tiny usual amount is still small money.
      expect(w(900, [r(1000), r(1000), r(1000)]), isEmpty);
      // Fewer than three past entries: nothing to compare with.
      expect(w(5000, [r(20000), r(25000)]), isEmpty);
    });

    test('the same amount on the same day is a possible repeat', () {
      RecentMoney r(int minor, CalendarDay day, TransactionType t) =>
          RecentMoney(
            amountMinor: minor,
            day: day,
            type: t,
            categoryId: 'c-food',
          );
      List<CardWarning> w(List<RecentMoney> recent, {int day = 0}) => resolve(
        ProposedItem(kind: QuickAddKind.expense, amount: 500, dayOffset: day),
        d: data(recent: recent),
      ).warnings;
      expect(w([r(50000, today, TransactionType.expense)]), [
        CardWarning.possibleDuplicate,
      ]);
      expect(
        w([r(50000, today.addDays(-1), TransactionType.expense)]),
        isEmpty,
      );
      expect(w([r(50000, today, TransactionType.income)]), isEmpty);
      expect(w([r(50001, today, TransactionType.expense)]), isEmpty);
      expect(
        w([r(50000, today.addDays(-1), TransactionType.expense)], day: -1),
        [CardWarning.possibleDuplicate],
      );
    });
  });

  group('transfer', () {
    ProposedItem t(String? from, String? to, {double amount = 1000}) =>
        ProposedItem(
          kind: QuickAddKind.transfer,
          amount: amount,
          account: from,
          toAccount: to,
        );

    test('from and to are the user\'s accounts', () {
      final c = resolve(t('bkash', 'nagad'));
      final d = (c.draft as TransferCardDraft).draft;
      expect(
        [d.fromAccountId, d.toAccountId, d.amountMinor],
        ['a-bkash', 'a-nagad', 100000],
      );
      expect([c.accountName, c.toAccountName], ['bKash', 'Nagad']);
      expect(d.source.name, 'aiChat');
    });
    test('the same account twice is a problem', () {
      expect(resolve(t('bkash', 'bikash')).problems, [CardProblem.sameAccount]);
    });
    test('an account the user does not have is a problem', () {
      expect(resolve(t('bkash', 'rocket')).problems, [
        CardProblem.unknownAccount,
      ]);
      expect(resolve(t('rocket', 'bkash')).problems, [
        CardProblem.unknownAccount,
      ]);
    });
    test('the user can choose both accounts', () {
      final c = resolve(
        t('rocket', 'rocket'),
        choices: const CardChoices(accountId: 'a-bank', toAccountId: 'a-cash'),
      );
      final d = (c.draft as TransferCardDraft).draft;
      expect([d.fromAccountId, d.toAccountId], ['a-bank', 'a-cash']);
    });
    test('a tiny amount is a problem, a huge one a warning', () {
      expect(resolve(t('bkash', 'nagad', amount: 0.001)).problems, [
        CardProblem.badAmount,
      ]);
      expect(resolve(t('bkash', 'nagad', amount: 60000)).warnings, [
        CardWarning.largeAmount,
      ]);
    });
  });

  group('time', () {
    TimeEntryDraft draft(ProposedItem i, {ResolveData? d}) =>
        (resolve(i, d: d).draft as TimeCardDraft).draft;

    test('uses the activity category, the topic, the minutes and the day', () {
      final e = draft(
        const ProposedItem(
          kind: QuickAddKind.time,
          what: 'maths',
          category: 'Learning',
          minutes: 120,
          dayOffset: -1,
        ),
      );
      expect(
        [e.categoryId, e.topic, e.minutes, e.day],
        ['k-learning', 'maths', 120, today.addDays(-1)],
      );
    });
    test('an unknown category falls back to "other"', () {
      expect(
        draft(
          const ProposedItem(kind: QuickAddKind.time, what: 'x', minutes: 5),
        ).categoryId,
        'k-other_time',
      );
      expect(
        draft(
          const ProposedItem(
            kind: QuickAddKind.time,
            what: 'x',
            category: 'Nonsense',
            minutes: 5,
          ),
        ).categoryId,
        'k-other_time',
      );
    });
    test('the user\'s own activity named in the message wins', () {
      final own = ActivityCategory(
        id: 'own-chess',
        systemKey: null,
        name: 'Chess',
        iconKey: 'x',
        colorValue: 0,
        archived: false,
        sortOrder: 9,
      );
      final d = data(acts: [..._defaultActivities(), own]);
      expect(
        draft(
          const ProposedItem(
            kind: QuickAddKind.time,
            what: 'chess',
            category: 'Hobby',
            minutes: 30,
          ),
          d: d,
        ).categoryId,
        'own-chess',
      );
    });
    test('a missing topic is an empty topic, no categories is a problem', () {
      expect(
        draft(const ProposedItem(kind: QuickAddKind.time, minutes: 5)).topic,
        '',
      );
      expect(
        resolve(
          const ProposedItem(kind: QuickAddKind.time, what: 'x', minutes: 5),
          d: data(acts: const []),
        ).problems,
        [CardProblem.noCategory],
      );
    });
    test('the user can choose the category', () {
      final c = resolve(
        const ProposedItem(kind: QuickAddKind.time, what: 'x', minutes: 5),
        choices: const CardChoices(categoryId: 'k-work'),
      );
      expect((c.draft as TimeCardDraft).draft.categoryId, 'k-work');
    });
  });

  group('health', () {
    HealthRecord rec(ProposedItem i, {ResolveData? d}) =>
        (resolve(i, d: d).draft as HealthCardDraft).record;

    test('blood pressure with a pulse', () {
      final r = rec(
        const ProposedItem(
          kind: QuickAddKind.bp,
          systolic: 128,
          diastolic: 82,
          pulse: 72,
        ),
      ) as BpRecord;
      expect(
        [r.systolic, r.diastolic, r.pulse, r.recordedAt],
        [128, 82, 72, now],
      );
    });
    test('glucose: mmol below 40, mg/dL above, and the context', () {
      var r = rec(
        const ProposedItem(
          kind: QuickAddKind.glucose,
          value: 7.2,
          context: 'after_meal',
        ),
      ) as GlucoseRecord;
      expect(
        [r.valueX100, r.unit, r.context],
        [720, GlucoseUnit.mmol, GlucoseContext.postMeal],
      );
      r = rec(
        const ProposedItem(
          kind: QuickAddKind.glucose,
          value: 120,
          context: 'fasting',
        ),
      ) as GlucoseRecord;
      expect(
        [r.valueX100, r.unit, r.context],
        [12000, GlucoseUnit.mgdl, GlucoseContext.fasting],
      );
      r = rec(
        const ProposedItem(kind: QuickAddKind.glucose, value: 39.9),
      ) as GlucoseRecord;
      expect([r.unit, r.context], [GlucoseUnit.mmol, GlucoseContext.random]);
      r = rec(
        const ProposedItem(kind: QuickAddKind.glucose, value: 40),
      ) as GlucoseRecord;
      expect(r.unit, GlucoseUnit.mgdl);
    });
    test('weight in hundredths of a kilo', () {
      final r = rec(
        const ProposedItem(kind: QuickAddKind.weight, value: 70.5),
      ) as MetricRecord;
      expect([r.metric, r.valueX100], [HealthKind.weight, 7050]);
    });
    test(
      'sleep ends at 7 in the morning of the day, and never in the future',
      () {
        var r = rec(
          const ProposedItem(kind: QuickAddKind.sleep, minutes: 360),
        ) as SleepRecord;
        // 07:00 Dhaka is 01:00 UTC.
        expect(r.endAt, DateTime.utc(2026, 12, 13, 1));
        expect(r.startAt, DateTime.utc(2026, 12, 12, 19));
        r = rec(
          const ProposedItem(
            kind: QuickAddKind.sleep,
            minutes: 360,
            dayOffset: -1,
          ),
        ) as SleepRecord;
        expect(r.endAt, DateTime.utc(2026, 12, 12, 1));
        // At 05:00 in Dhaka the 07:00 wake-up has not happened yet.
        final early = clockAt(DateTime.utc(2026, 12, 12, 23));
        r = rec(
          const ProposedItem(kind: QuickAddKind.sleep, minutes: 300),
          d: data(clk: early),
        ) as SleepRecord;
        expect(r.endAt, DateTime.utc(2026, 12, 12, 23));
        expect(r.minutes, 300);
      },
    );
    test(
      'exercise: the activity from the words, the distance, the minutes',
      () {
        ExerciseRecord ex(String what, {int? minutes, double? km}) => rec(
          ProposedItem(
            kind: QuickAddKind.exercise,
            what: what,
            minutes: minutes ?? 30,
            km: km,
          ),
        ) as ExerciseRecord;
        expect(ex('walk').activity, Activity.walking);
        expect(ex('hetechi').activity, Activity.walking);
        expect(ex('হাঁটা').activity, Activity.walking);
        expect(ex('jogging').activity, Activity.running);
        expect(ex('dourailam').activity, Activity.running);
        expect(ex('cycled').activity, Activity.cycling);
        expect(ex('swimming').activity, Activity.swimming);
        expect(ex('gym').activity, Activity.gym);
        expect(ex('yoga').activity, Activity.yoga);
        expect(ex('exercise').activity, Activity.other);
        final e = ex('walk', minutes: 45, km: 3);
        expect(
          [e.minutes, e.distanceX100, e.intensity],
          [45, 300, Intensity.moderate],
        );
        expect(ex('walk').distanceX100, isNull);
      },
    );
    test(
      'exercise with a distance but no minutes asks; the user can supply them',
      () {
        const item = ProposedItem(
          kind: QuickAddKind.exercise,
          what: 'walk',
          km: 3,
        );
        final c = resolve(item);
        expect(c.problems, [CardProblem.needsMinutes]);
        expect(c.draft, isNull);
        final ok = resolve(item, choices: const CardChoices(minutes: 40));
        expect(ok.canSave, isTrue);
        expect(
          ((ok.draft as HealthCardDraft).record as ExerciseRecord).minutes,
          40,
        );
      },
    );
  });

  group('medicine', () {
    Medicine med(
      String name, {
      List<int> times = const [480, 1260],
      CalendarDay? start,
      CalendarDay? end,
      String id = 'm',
    }) => Medicine(
      id: id,
      name: name,
      dose: '1 tablet',
      times: times,
      food: FoodRelation.any,
      startDay: start ?? today.addDays(-10),
      endDay: end,
      remind: true,
    );
    QuickAddCard take(
      String name, {
      String? time,
      int day = 0,
      List<Medicine>? meds,
    }) => resolve(
      ProposedItem(
        kind: QuickAddKind.medicine,
        what: name,
        timeOfDay: time,
        dayOffset: day,
      ),
      d: data(meds: meds ?? [med('Napa')]),
    );
    DoseCardDraft dose(QuickAddCard c) => c.draft as DoseCardDraft;

    test('finds the medicine by name, ignoring capitals', () {
      final c = take('napa');
      expect(c.canSave, isTrue);
      expect(dose(c).dose.medicine.name, 'Napa');
      expect(dose(c).dose.day, today);
    });
    test('the nearest scheduled time: the said time, or now', () {
      expect(dose(take('napa', time: '08:30')).dose.slot, 480);
      expect(dose(take('napa', time: '20:00')).dose.slot, 1260);
      // Now is 16:00: 21:00 is nearer than 08:00.
      expect(dose(take('napa')).dose.slot, 1260);
      // Another day: with no time said, the first dose of that day.
      expect(dose(take('napa', day: -1)).dose.slot, 480);
    });
    test('a medicine that is not in the list is a problem', () {
      expect(take('seclo').problems, [CardProblem.unknownMedicine]);
      expect(take('seclo').draft, isNull);
    });
    test(
      'a medicine not yet started or already ended on that day is not used',
      () {
        final future = med('Napa', start: today.addDays(1));
        expect(take('napa', meds: [future]).problems, [
          CardProblem.unknownMedicine,
        ]);
        final ended = med('Napa', end: today.addDays(-1));
        expect(take('napa', meds: [ended]).problems, [
          CardProblem.unknownMedicine,
        ]);
        final endsToday = med('Napa', end: today);
        expect(take('napa', meds: [endsToday]).canSave, isTrue);
        final startsToday = med('Napa', start: today);
        expect(take('napa', meds: [startsToday]).canSave, isTrue);
      },
    );
    test('a medicine with no scheduled times has no dose to mark', () {
      expect(take('napa', meds: [med('Napa', times: const [])]).problems, [
        CardProblem.noDoseSlot,
      ]);
    });
    test('part of a name matches only when it is long enough', () {
      expect(take('nap', meds: [med('Napa Extra')]).canSave, isTrue);
      expect(take('na', meds: [med('Napa Extra')]).problems, [
        CardProblem.unknownMedicine,
      ]);
      expect(take('Napa Extra 500', meds: [med('Napa Extra')]).canSave, isTrue);
    });
  });
}
