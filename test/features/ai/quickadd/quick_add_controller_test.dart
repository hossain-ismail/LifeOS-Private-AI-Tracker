import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/features/ai/guardrails/domain/chat_language.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_card.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_saver.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';
import 'package:lifeos/features/ai/quickadd/presentation/quick_add_controller.dart';
import 'package:lifeos/features/finance/domain/finance_use_cases.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/domain/transaction_use_cases.dart';
import 'package:lifeos/features/finance/presentation/user_context.dart';
import 'package:lifeos/features/health/domain/health_use_cases.dart';
import 'package:lifeos/features/health/domain/medicine_use_cases.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/time/domain/time_use_cases.dart';

import '../../finance/fakes.dart';
import '../../health/fakes.dart';
import '../../profile/fakes.dart';
import '../../time/fakes.dart';
import '../guardrails/guardrail_fixture.dart';
import '../models/fakes.dart';

void main() {
  setUpAll(() => Get.testMode = true);
  final now = DateTime.utc(2026, 12, 13, 10);
  late FakeAccountRepository accounts;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;
  late FakeTimeRepository timeRepo;
  late FakeHealthRepository health;
  late FakeMedicineRepository medicines;
  late FakeLlmEngine engine;
  late QuickAddController c;

  QuickAddController build({bool withEngine = false, bool badHealth = false}) {
    accounts = FakeAccountRepository.sample();
    categories = FakeCategoryRepository.defaults();
    transactions = FakeTransactionRepository(accounts);
    timeRepo = FakeTimeRepository();
    health = FakeHealthRepository();
    medicines = FakeMedicineRepository.sample();
    engine = FakeLlmEngine();
    final activities = FakeActivityCategoryRepository.defaults();
    final lexicon = QuickLexicon.parse(
      File('assets/quickadd/lexicon.json').readAsStringSync(),
    );
    final userContext = UserContext(
      weekStart: Stream.value(6),
      profile: Stream.value(UserProfile.defaults()),
      zones: FakeTimezones(),
      now: () => now,
    );
    return QuickAddController(
      pipeline: GuardrailPipeline(loadGuardrailData()),
      service: QuickAddService(
        lexicon: lexicon,
        engine: withEngine ? engine : null,
      ),
      lexicon: lexicon,
      engine: engine,
      watchAccounts: WatchAccounts(accounts),
      watchCategories: WatchCategories(categories),
      watchActivities: WatchActivityCategories(activities),
      watchMedicines: WatchMedicines(medicines),
      watchTransactions: WatchTransactions(transactions),
      saver: QuickAddSaver(
        addTransaction: AddTransaction(
          transactions,
          accounts,
          categories,
          () => now,
        ),
        addTransfer: AddTransfer(transactions, accounts, categories, () => now),
        addTimeEntry: AddTimeEntry(
          timeRepo,
          activities,
          () => userContext.clock.value.today(),
        ),
        addHealthRecord: AddHealthRecord(health, () => now),
        answerDose: AnswerDose(medicines),
      ),
      context: userContext,
    );
  }

  setUp(() => c = build());

  group('a message becomes cards, and nothing is saved until Save', () {
    test('an expense and a time entry', () async {
      await c.submit('lunch 250 taka bkash, studied 2 hours');
      expect(c.cards.length, 2);
      expect(c.cards.map((s) => s.card.source.kind), [
        QuickAddKind.expense,
        QuickAddKind.time,
      ]);
      expect(
        c.cards.every((s) => s.status == CardStatus.pending && s.card.canSave),
        isTrue,
      );
      expect(transactions.items, isEmpty);
      expect(timeRepo.items, isEmpty);
      expect(c.searched.value, isTrue);
      expect(c.reply.value, isNull);
    });

    test('Save saves that card only', () async {
      await c.submit('lunch 250 taka bkash, studied 2 hours');
      await c.save(0);
      expect(c.cards[0].status, CardStatus.saved);
      expect(c.cards[1].status, CardStatus.pending);
      expect(transactions.items.single.amountMinor, 25000);
      expect(transactions.items.single.accountId, 'a1');
      expect(transactions.items.single.source, TransactionSource.aiChat);
      expect(timeRepo.items, isEmpty);
      expect(c.savedCount, 1);
      expect(c.savableCount, 1);
    });

    test('Save all saves every card that can be saved, once', () async {
      await c.submit('lunch 250, rickshaw 80, studied 2 hours, BP 120/80');
      await c.saveAll();
      expect(c.cards.every((s) => s.status == CardStatus.saved), isTrue);
      expect(transactions.items.length, 2);
      expect(timeRepo.items.length, 1);
      expect(health.items.length, 1);
      await c.saveAll();
      expect(transactions.items.length, 2);
    });

    test('a saved card cannot be saved again', () async {
      await c.submit('lunch 250');
      await c.save(0);
      await c.save(0);
      expect(transactions.items.length, 1);
    });

    test('a card the rules refuse is marked failed with the reason; the others still save', () async {
      await c.submit('BP 300/290, lunch 100');
      await c.saveAll();
      final bp = c.cards.firstWhere(
        (s) => s.card.source.kind == QuickAddKind.bp,
      );
      final lunch = c.cards.firstWhere(
        (s) => s.card.source.kind == QuickAddKind.expense,
      );
      expect(bp.status, CardStatus.failed);
      expect(bp.error, isNotNull);
      expect(lunch.status, CardStatus.saved);
      expect(c.savedCount, 1);
    });

    test('a failed card can be tried again', () async {
      await c.submit('BP 300/290');
      await c.save(0);
      expect(c.cards[0].status, CardStatus.failed);
      expect(c.cards[0].canSave, isTrue);
    });

    test('Remove takes a card away without saving it', () async {
      await c.submit('lunch 250, rickshaw 80');
      c.remove(0);
      expect(c.cards.length, 1);
      expect(c.cards.single.card.source.amount, 80);
      c.remove(5);
      c.remove(-1);
      expect(c.cards.length, 1);
      expect(transactions.items, isEmpty);
    });
  });

  group('the guardrails come first', () {
    test('a greeting is answered and shows the topic buttons', () async {
      await c.submit('Assalamu Alaikum');
      expect(c.reply.value, startsWith('Wa Alaikumus Salam'));
      expect(c.showTopics.value, isTrue);
      expect(c.cards, isEmpty);
    });

    test('a greeting with an entry shows the greeting and the card', () async {
      await c.submit('hello, lunch 250');
      expect(c.reply.value, 'Hello! 👋');
      expect(c.cards.length, 1);
    });

    test(
      'rude words, emergencies and advice get their own reply and no card',
      () async {
        await c.submit('fuck this');
        expect(c.reply.value, contains('kind'));
        expect(c.cards, isEmpty);
        await c.submit('I have chest pain');
        expect(c.reply.value, contains('999'));
        await c.submit('should I take 2 napa?');
        expect(c.reply.value, contains('doctor'));
        expect(c.showTopics.value, isFalse);
      },
    );

    test('off-topic says "I don\'t know" with the topic buttons', () async {
      await c.submit('tell me a joke');
      expect(c.reply.value, startsWith("Sorry, I don't know that"));
      expect(c.showTopics.value, isTrue);
    });

    test('the reply follows the language of the message', () async {
      await c.submit('হ্যালো');
      expect(c.language.value, ChatLanguage.bangla);
      expect(c.reply.value, contains('হ্যালো'));
      expect(c.topic(Topic.money).label, 'খরচ ও আয়');
    });

    test('a question about the data creates nothing', () async {
      await c.submit('How much did I spend on food this month?');
      expect(c.cards, isEmpty);
      expect(c.questions, isEmpty);
      expect(c.searched.value, isTrue);
    });

    test('empty text and a message while busy are ignored', () async {
      await c.submit('   ');
      expect(c.searched.value, isFalse);
      final first = c.submit('lunch 250');
      await c.submit('rickshaw 80');
      await first;
      expect(c.cards.length, 1);
      expect(c.cards.single.card.source.amount, 250);
    });

    test(
      'a new message clears the old reply, questions and unclear notes',
      () async {
        await c.submit('hello');
        expect(c.reply.value, isNotNull);
        await c.submit('lunch 250');
        expect(c.reply.value, isNull);
        expect(c.showTopics.value, isFalse);
        await c.submit('bazar korlam');
        expect(c.questions.length, 1);
        await c.submit('lunch 250');
        expect(c.questions, isEmpty);
        await c.submit('mangoes 5 kg');
        expect(c.unclear.length, 1);
        await c.submit('lunch 250');
        expect(c.unclear, isEmpty);
      },
    );

    test('a new message replaces the old results', () async {
      await c.submit('lunch 250');
      await c.submit('rickshaw 80');
      expect(c.cards.length, 1);
      expect(c.cards.single.card.source.amount, 80);
    });
  });

  group('settling a card', () {
    test(
      'an account the user does not have: choose one and it can be saved',
      () async {
        await c.submit('lunch 250 taka nagad');
        expect(c.cards.single.card.problems, [CardProblem.unknownAccount]);
        expect(c.cards.single.canSave, isFalse);
        await c.save(0);
        expect(transactions.items, isEmpty);
        c.chooseAccount(0, 'a2');
        expect(c.cards.single.card.canSave, isTrue);
        expect(c.cards.single.card.accountName, 'DBBL');
        await c.save(0);
        expect(transactions.items.single.accountId, 'a2');
      },
    );

    test('a transfer to an account the user does not have can have both accounts chosen', () async {
      // "nagad" is a known word, but this user has no Nagad account.
      await c.submit('moved 1000 from bkash to nagad');
      expect(c.cards.single.card.canSave, isFalse);
      c.chooseToAccount(0, 'a2');
      expect(c.cards.single.card.canSave, isTrue);
      await c.save(0);
      expect(transactions.items.length, 2);
    });

    test('a different category can be chosen', () async {
      await c.submit('bazar 500');
      c.chooseCategory(0, 'c-rent');
      expect(c.cards.single.card.category!.systemKey, 'rent');
      await c.save(0);
      expect(transactions.items.single.categoryId, 'c-rent');
    });

    test('a walk with a distance but no time asks for minutes', () async {
      await c.submit('ajke 3 km hetechi');
      expect(c.cards.single.card.problems, [CardProblem.needsMinutes]);
      c.setMinutes(0, 40);
      expect(c.cards.single.card.canSave, isTrue);
      await c.save(0);
      expect(health.items.length, 1);
    });

    test('a failed card that is changed is pending again', () async {
      await c.submit('ajke 3 km hetechi');
      c.setMinutes(0, 5000); // more than a day: the health rules refuse it
      await c.save(0);
      expect(c.cards.single.status, CardStatus.failed);
      c.setMinutes(0, 40);
      expect(c.cards.single.status, CardStatus.pending);
      expect(c.cards.single.error, isNull);
      await c.save(0);
      expect(c.cards.single.status, CardStatus.saved);
    });

    test(
      'choices on a saved card, or an unknown card, change nothing',
      () async {
        await c.submit('lunch 250');
        await c.save(0);
        c.chooseAccount(0, 'a2');
        expect(c.cards.single.choices.accountId, isNull);
        c.chooseAccount(9, 'a2');
        c.setMinutes(-1, 5);
      },
    );

    test('warnings do not stop a save: a possible repeat', () async {
      c = build();
      await c.submit('lunch 250');
      await c.save(0);
      await c.submit('lunch 250');
      expect(c.cards.single.card.warnings, [CardWarning.possibleDuplicate]);
      expect(c.cards.single.card.canSave, isTrue);
    });
  });

  group('questions', () {
    test(
      'no price: the record waits as a question, then becomes a card',
      () async {
        await c.submit('bazar korlam');
        expect(c.cards, isEmpty);
        expect(c.questions.single.missing, [QuickAddField.amount]);
        c.answer(0, QuickAddField.amount, number: 450);
        expect(c.questions, isEmpty);
        expect(c.cards.single.card.canSave, isTrue);
        await c.save(0);
        expect(transactions.items.single.amountMinor, 45000);
      },
    );

    test(
      'a record missing several things stays a question until all are given',
      () async {
        c = build(withEngine: true);
        engine.loadedNow = true;
        // The model found a pulse but no pressure numbers.
        engine.answers.add('{"items":[{"kind":"bp","pulse":5}]}');
        await c.submit('mangoes 5 kg');
        expect(c.questions.single.missing, [
          QuickAddField.systolic,
          QuickAddField.diastolic,
        ]);
        c.answer(0, QuickAddField.systolic, number: 120);
        expect(c.cards, isEmpty);
        expect(c.questions.single.missing, [QuickAddField.diastolic]);
        expect(c.questions.single.item.systolic, 120);
        c.answer(0, QuickAddField.diastolic, number: 80);
        expect(c.questions, isEmpty);
        expect(c.cards.single.card.draft, isA<HealthCardDraft>());
      },
    );

    test('answering a field that is not missing, or an unknown question, does nothing', () async {
      await c.submit('bazar korlam');
      c.answer(0, QuickAddField.minutes, number: 5);
      expect(c.questions.length, 1);
      expect(c.questions.single.item.minutes, isNull);
      c.answer(7, QuickAddField.amount, number: 5);
      expect(c.questions.length, 1);
      expect(c.cards, isEmpty);
    });

    test('a question can be dismissed', () async {
      await c.submit('bazar korlam');
      c.removeQuestion(0);
      c.removeQuestion(3);
      expect(c.questions, isEmpty);
    });
  });

  group('the model', () {
    test(
      'without a model, a clause the rules cannot place is shown as unclear',
      () async {
        await c.submit('mangoes 5 kg');
        expect(c.cards, isEmpty);
        expect(c.unclear, ['mangoes 5 kg']);
      },
    );

    test('with a model, only the unplaced clause goes to it', () async {
      c = build(withEngine: true);
      engine.loadedNow = true;
      engine.answers.add(
        '{"items":[{"kind":"expense","amount":5,"what":"mangoes"}]}',
      );
      await c.submit('lunch 250, mangoes 5 kg');
      expect(engine.requests.length, 1);
      expect(c.cards.length, 2);
    });
  });
}
