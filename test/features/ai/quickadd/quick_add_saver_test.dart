import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_card.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_saver.dart';
import 'package:lifeos/features/finance/domain/finance_rules.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/domain/transaction_use_cases.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/health_rules.dart';
import 'package:lifeos/features/health/domain/health_use_cases.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/domain/medicine_rules.dart';
import 'package:lifeos/features/health/domain/medicine_use_cases.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/features/time/domain/time_rules.dart';
import 'package:lifeos/features/time/domain/time_use_cases.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../finance/fakes.dart';
import '../../health/fakes.dart';
import '../../time/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 13, 10);
  const today = CalendarDay(2026, 12, 13);

  late FakeAccountRepository accounts;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;
  late FakeTimeRepository timeRepo;
  late FakeActivityCategoryRepository activities;
  late FakeHealthRepository health;
  late FakeMedicineRepository medicines;
  late QuickAddSaver saver;

  setUp(() {
    accounts = FakeAccountRepository.sample();
    categories = FakeCategoryRepository.defaults();
    transactions = FakeTransactionRepository(accounts);
    timeRepo = FakeTimeRepository();
    activities = FakeActivityCategoryRepository.defaults();
    health = FakeHealthRepository();
    medicines = FakeMedicineRepository.sample();
    saver = QuickAddSaver(
      addTransaction: AddTransaction(
        transactions,
        accounts,
        categories,
        () => now,
      ),
      addTransfer: AddTransfer(transactions, accounts, categories, () => now),
      addTimeEntry: AddTimeEntry(timeRepo, activities, () => today),
      addHealthRecord: AddHealthRecord(health, () => now),
      answerDose: AnswerDose(medicines),
    );
  });

  const item = ProposedItem(kind: QuickAddKind.expense, amount: 1);
  QuickAddCard card(CardDraft d, {List<CardProblem> problems = const []}) =>
      QuickAddCard(source: item, draft: d, problems: problems);

  test(
    'an expense is saved as a transaction marked as coming from the chat',
    () async {
      final out = await saver.save(
        card(
          MoneyCardDraft(
            TransactionDraft(
              type: TransactionType.expense,
              accountId: 'a1',
              categoryId: 'c-food',
              amountMinor: 25000,
              occurredAt: now,
              note: 'lunch',
              source: TransactionSource.aiChat,
            ),
          ),
        ),
      );
      expect(out.saved, isTrue);
      final t = transactions.items.single;
      expect(
        [t.amountMinor, t.accountId, t.note, t.source],
        [25000, 'a1', 'lunch', TransactionSource.aiChat],
      );
    },
  );

  test('a transfer is saved as two linked transactions', () async {
    final out = await saver.save(
      card(
        TransferCardDraft(
          TransferDraft(
            fromAccountId: 'a1',
            toAccountId: 'a2',
            amountMinor: 100000,
            occurredAt: now,
            source: TransactionSource.aiChat,
          ),
        ),
      ),
    );
    expect(out.saved, isTrue);
    expect(transactions.items.length, 2);
  });

  test('a time entry is saved', () async {
    final out = await saver.save(
      card(
        TimeCardDraft(
          TimeEntryDraft(
            categoryId: 'k-learning',
            topic: 'maths',
            minutes: 90,
            day: today,
          ),
        ),
      ),
    );
    expect(out.saved, isTrue);
    expect(
      [timeRepo.items.single.minutes, timeRepo.items.single.topic],
      [90, 'maths'],
    );
  });

  test('every kind of health record is saved', () async {
    final records = <HealthRecord>[
      BpRecord(
        id: '',
        recordedAt: now,
        note: null,
        systolic: 128,
        diastolic: 82,
        pulse: 72,
      ),
      GlucoseRecord(
        id: '',
        recordedAt: now,
        note: null,
        valueX100: 720,
        unit: GlucoseUnit.mmol,
        context: GlucoseContext.postMeal,
      ),
      MetricRecord(
        id: '',
        recordedAt: now,
        note: null,
        metric: HealthKind.weight,
        valueX100: 7050,
      ),
      SleepRecord(
        id: '',
        note: null,
        startAt: now.subtract(const Duration(hours: 7)),
        endAt: now.subtract(const Duration(hours: 1)),
      ),
      ExerciseRecord(
        id: '',
        recordedAt: now,
        note: null,
        activity: Activity.walking,
        minutes: 40,
        intensity: Intensity.moderate,
        distanceX100: 300,
      ),
    ];
    for (final r in records) {
      expect(
        (await saver.save(card(HealthCardDraft(r)))).saved,
        isTrue,
        reason: '${r.kind}',
      );
    }
    expect(health.items.length, 5);
  });

  test('a dose is marked as taken', () async {
    final napa = medicines.medicines.firstWhere((m) => m.name == 'Napa');
    final out = await saver.save(card(DoseCardDraft(Dose(napa, today, 480))));
    expect(out.saved, isTrue);
    final log = medicines.logs.single;
    expect(
      [log.medicineId, log.day, log.slot, log.status],
      [napa.id, today, 480, DoseStatus.taken],
    );
  });

  group('the same rules as a manual entry', () {
    test(
      'a health value that is not believable is refused, and nothing is saved',
      () async {
        final out = await saver.save(
          card(
            HealthCardDraft(
              BpRecord(
                id: '',
                recordedAt: now,
                note: null,
                systolic: 80,
                diastolic: 120,
              ),
            ),
          ),
        );
        expect(out.saved, isFalse);
        expect(out.error, isA<HealthException>());
        expect(health.items, isEmpty);
      },
    );

    test('a record in the future is refused', () async {
      final out = await saver.save(
        card(
          HealthCardDraft(
            BpRecord(
              id: '',
              recordedAt: now.add(const Duration(days: 2)),
              note: null,
              systolic: 120,
              diastolic: 80,
            ),
          ),
        ),
      );
      expect(out.error, isA<HealthException>());
    });

    test('money in an account that does not exist is refused', () async {
      final out = await saver.save(
        card(
          MoneyCardDraft(
            TransactionDraft(
              type: TransactionType.expense,
              accountId: 'nope',
              categoryId: 'c-food',
              amountMinor: 100,
              occurredAt: now,
              source: TransactionSource.aiChat,
            ),
          ),
        ),
      );
      expect(out.saved, isFalse);
      expect(out.error, isA<FinanceException>());
      expect(transactions.items, isEmpty);
    });

    test('a time entry with an unknown category is refused', () async {
      final out = await saver.save(
        card(
          TimeCardDraft(
            TimeEntryDraft(
              categoryId: 'nope',
              topic: '',
              minutes: 30,
              day: today,
            ),
          ),
        ),
      );
      expect(out.error, isA<TimeException>());
      expect(timeRepo.items, isEmpty);
    });
  });

  group('only a card that can be saved is saved', () {
    test('a card with a problem throws instead of saving', () {
      final bad = QuickAddCard(
        source: item,
        draft: null,
        problems: const [CardProblem.unknownAccount],
      );
      expect(() => saver.save(bad), throwsStateError);
      expect(transactions.items, isEmpty);
    });

    test('a card with a draft but a problem is refused too', () {
      final napa = medicines.medicines.first;
      final bad = card(
        DoseCardDraft(Dose(napa, today, 480)),
        problems: const [CardProblem.noDoseSlot],
      );
      expect(() => saver.save(bad), throwsStateError);
      expect(medicines.logs, isEmpty);
    });

    test('warnings do not stop a save', () async {
      final c = QuickAddCard(
        source: item,
        draft: MoneyCardDraft(
          TransactionDraft(
            type: TransactionType.expense,
            accountId: 'a1',
            categoryId: 'c-food',
            amountMinor: 100,
            occurredAt: now,
          ),
        ),
        warnings: const [
          CardWarning.largeAmount,
          CardWarning.possibleDuplicate,
        ],
      );
      expect(c.canSave, isTrue);
      expect((await saver.save(c)).saved, isTrue);
    });
  });

  test('SaveOutcome holds what happened', () {
    expect(const SaveOutcome.saved().saved, isTrue);
    expect(const SaveOutcome.saved().error, isNull);
    final e = const SaveOutcome.failed('x');
    expect([e.saved, e.error], [false, 'x']);
  });
}
