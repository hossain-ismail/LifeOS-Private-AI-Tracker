import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/ai/chat/presentation/assistant_page.dart';
import 'package:lifeos/features/ai/quickadd/presentation/quick_add_page.dart';
import 'package:lifeos/features/documents/domain/document.dart';

import '../../../support/open_screen.dart';
import '../../documents/fakes.dart';
import '../../finance/fakes.dart';
import '../../health/fakes.dart';
import '../../time/fakes.dart';

void main() {
  tearDown(Get.reset);

  late FakeTransactionRepository transactions;
  late FakeHealthRepository health;
  late FakeTimeRepository timeRepo;
  late FakeDocumentRepository docs;

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(milliseconds: 100));

  /// Scrolls to a button (the list is lazy) and taps it.
  Future<void> tapText(WidgetTester t, String s) async {
    final f = find.text(s).first;
    await t.scrollUntilVisible(
      f,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.ensureVisible(f);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.tap(f);
  }

  Future<void> open(
    WidgetTester t, {
    bool bengali = false,
    Size size = const Size(411, 914),
  }) async {
    final accounts = FakeAccountRepository.sample();
    transactions = FakeTransactionRepository(accounts);
    health = FakeHealthRepository();
    timeRepo = FakeTimeRepository();
    docs = FakeDocumentRepository();
    await openScreen(
      t,
      AppRoutes.quickAdd,
      size: size,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      accounts: accounts,
      transactions: transactions,
      health: health,
      timeEntries: timeRepo,
      documents: docs,
      quickAdd: true,
    );
    await settle(t);
    expect(find.byType(QuickAddPage), findsOneWidget);
  }

  Future<void> send(WidgetTester t, String message) async {
    await t.enterText(find.byKey(const Key('quick_input')), message);
    await tapText(t, 'Add');
    await settle(t);
  }

  Finder text(String s) => find.text(s);

  testWidgets('shows the title, the promise and the hint', (t) async {
    await open(t);
    expect(text('Quick add'), findsOneWidget);
    expect(
      find.textContaining('Nothing is saved until you press Save'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Simple messages work without the AI model'),
      findsOneWidget,
    );
    expect(
      find.text('Lunch 250 taka, studied 2 hours, BP 120/80'),
      findsOneWidget,
    );
  });

  testWidgets('a message becomes a card; nothing is saved until Save', (
    t,
  ) async {
    await open(t);
    await send(t, 'lunch 250 taka bkash');
    expect(text('Expense'), findsOneWidget);
    expect(text('৳250'), findsOneWidget);
    expect(find.textContaining('bKash'), findsOneWidget);
    expect(transactions.items, isEmpty);
    expect(text('Save'), findsOneWidget);
    expect(text('Remove'), findsOneWidget);

    await tapText(t, 'Save');
    await settle(t);
    expect(text('Saved'), findsOneWidget);
    expect(transactions.items.single.amountMinor, 25000);
    expect(text('Save'), findsNothing);
  });

  testWidgets('several cards can be saved with Save all', (t) async {
    await open(t);
    await send(t, 'lunch 250, studied 2 hours, BP 120/80');
    expect(text('Save all'), findsOneWidget);
    await tapText(t, 'Save all');
    await settle(t);
    expect(find.text('Saved', skipOffstage: false), findsNWidgets(3));
    expect(transactions.items.length, 1);
    expect(timeRepo.items.length, 1);
    expect(health.items.length, 1);
    expect(text('Save all'), findsNothing);
  });

  testWidgets('Remove takes the card away without saving', (t) async {
    await open(t);
    await send(t, 'lunch 250');
    await tapText(t, 'Remove');
    await settle(t);
    expect(text('Expense'), findsNothing);
    expect(transactions.items, isEmpty);
  });

  testWidgets('a greeting is answered and the topic buttons fill the box', (
    t,
  ) async {
    await open(t);
    await send(t, 'Assalamu Alaikum');
    expect(find.textContaining('Wa Alaikumus Salam'), findsOneWidget);
    expect(text('Money'), findsOneWidget);
    await tapText(t, 'Money');
    await settle(t);
    final field = t.widget<TextField>(find.byKey(const Key('quick_input')));
    expect(field.controller!.text, contains('food'));
  });

  testWidgets('advice and off-topic messages get a kind reply and no card', (
    t,
  ) async {
    await open(t);
    await send(t, 'should I take 2 napa?');
    expect(find.textContaining('doctor'), findsOneWidget);
    expect(text('Save'), findsNothing);
  });

  testWidgets('nothing found says what to try', (t) async {
    await open(t);
    await send(t, 'ajke chuti');
    expect(
      find.textContaining('I could not find anything to save'),
      findsOneWidget,
    );
  });

  testWidgets('a question about the data is answered from the records', (
    t,
  ) async {
    await open(t);
    await send(t, 'lunch 250 taka bkash');
    await tapText(t, 'Save');
    await settle(t);
    await send(t, 'How much did I spend today?');
    expect(find.text('You spent ৳250 today.'), findsOneWidget);
    expect(text('Save'), findsNothing);
    expect(transactions.items.length, 1);
  });

  testWidgets('a question with lines shows them', (t) async {
    await open(t);
    await send(t, 'lunch 250 taka bkash, rickshaw 80');
    await tapText(t, 'Save all');
    await settle(t);
    await send(t, 'Show my spending by category this month');
    expect(
      find.textContaining('Where your money went this month'),
      findsOneWidget,
    );
    expect(find.textContaining('Food — ৳250'), findsOneWidget);
  });

  testWidgets(
    'a question with nothing recorded says so, with no invented number',
    (t) async {
      await open(t);
      await send(t, 'How many hours did I study this week?');
      expect(find.textContaining('I found no records'), findsOneWidget);
    },
  );

  Future<void> addDoc(String title, String body) => docs.add(
    DocumentDraft(title: title, type: DocumentType.prescription, body: body),
    [body],
  );

  testWidgets('a question about a document shows the passage, word for word', (
    t,
  ) async {
    await open(t);
    await addDoc('Dr Rahman', 'Napa 500 twice daily after food.');
    await send(t, 'What did the doctor say about napa?');
    expect(find.text('This is what your documents say:'), findsOneWidget);
    expect(
      find.text('Dr Rahman: Napa 500 twice daily after food.'),
      findsOneWidget,
    );
    expect(text('Save'), findsNothing);
  });

  testWidgets('nothing in the documents is said plainly', (t) async {
    await open(t);
    await addDoc('Dr Rahman', 'Napa 500 twice daily.');
    await send(t, 'What did the doctor say about my thyroid?');
    expect(
      find.text('I found nothing about that in your documents.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'a question the rules do not understand is looked up in the documents',
    (t) async {
      await open(t);
      await addDoc('Lab', 'Thyroid result normal, repeat in six months.');
      await send(t, 'Anything about thyroid?');
      expect(find.text('This is what your documents say:'), findsOneWidget);
      expect(find.textContaining('repeat in six months'), findsOneWidget);
    },
  );

  testWidgets(
    'a question the rules do not understand, but in scope, is looked up too',
    (t) async {
      await open(t);
      await addDoc(
        'Checkup',
        'Overall health is good, keep walking every day.',
      );
      await send(t, 'How is my health?');
      expect(find.text('This is what your documents say:'), findsOneWidget);
      expect(find.textContaining('keep walking'), findsOneWidget);
      expect(find.textContaining('I could not understand'), findsNothing);
    },
  );

  testWidgets('a Bangla question finds Bangla text', (t) async {
    await open(t, bengali: true);
    await addDoc('ডাঃ করিম', 'প্রতিদিন রাতে একটি ওষুধ খাবেন।');
    await t.enterText(
      find.byKey(const Key('quick_input')),
      'ডাক্তার ওষুধ নিয়ে কী বলেছেন?',
    );
    await tapText(t, 'যোগ করুন');
    await settle(t);
    expect(find.text('আপনার ডকুমেন্টে এটা পেয়েছি:'), findsOneWidget);
    expect(find.textContaining('একটি ওষুধ খাবেন'), findsOneWidget);
  });

  testWidgets('a question the rules do not understand says so', (t) async {
    await open(t);
    await send(t, 'How is my health?');
    expect(
      find.textContaining('I could not understand that question'),
      findsOneWidget,
    );
  });

  testWidgets('a Bangla question gets a Bangla answer with Bangla digits', (
    t,
  ) async {
    await open(t, bengali: true);
    await t.enterText(
      find.byKey(const Key('quick_input')),
      'দুপুরে ভাত ২৫০ টাকা',
    );
    await tapText(t, 'যোগ করুন');
    await settle(t);
    await tapText(t, 'সেভ করুন');
    await settle(t);
    await t.enterText(
      find.byKey(const Key('quick_input')),
      'আজ কত খরচ হয়েছে?',
    );
    await tapText(t, 'যোগ করুন');
    await settle(t);
    expect(find.text('আজ আপনি ৳২৫০ খরচ করেছেন।'), findsOneWidget);
  });

  testWidgets(
    'after Add the message leaves the box and shows faded as the hint',
    (t) async {
      await open(t);
      await send(t, 'lunch 250 taka bkash');
      final field = t.widget<TextField>(find.byKey(const Key('quick_input')));
      expect(field.controller!.text, isEmpty);
      expect(field.decoration!.hintText, 'lunch 250 taka bkash');
      expect(find.text('lunch 250 taka bkash'), findsOneWidget);
    },
  );

  testWidgets(
    'pressing Add again with the empty box does not send the old text again',
    (t) async {
      await open(t);
      await send(t, 'lunch 250 taka bkash');
      await tapText(t, 'Add');
      await settle(t);
      expect(find.text('Save'), findsOneWidget, reason: 'still the one card');
      expect(transactions.items.length, 0, reason: 'nothing saved by Add');
    },
  );

  testWidgets('a new message replaces the hint, and an empty Add keeps it', (
    t,
  ) async {
    await open(t);
    await send(t, 'lunch 250 taka bkash');
    await send(t, 'rickshaw 80');
    final hint = () => t
        .widget<TextField>(find.byKey(const Key('quick_input')))
        .decoration!
        .hintText;
    expect(hint(), 'rickshaw 80');
    await tapText(t, 'Add');
    await settle(t);
    expect(hint(), 'rickshaw 80');
  });

  testWidgets(
    'an account the user does not have: Save is off until one is chosen',
    (t) async {
      await open(t);
      await send(t, 'lunch 250 taka nagad');
      expect(
        find.textContaining('No account of yours has that name'),
        findsOneWidget,
      );
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNull,
      );
      await tapText(t, 'Choose account');
      await settle(t);
      await tapText(t, 'DBBL');
      await settle(t);
      expect(
        find.textContaining('No account of yours has that name'),
        findsNothing,
      );
      await tapText(t, 'Save');
      await settle(t);
      expect(transactions.items.single.accountId, 'a2');
    },
  );

  testWidgets('a missing price is a question; answering makes the card', (
    t,
  ) async {
    await open(t);
    await send(t, 'bazar korlam');
    expect(text('How much was it?'), findsOneWidget);
    await t.enterText(
      find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(TextField),
          )
          .last,
      '450',
    );
    await tapText(t, 'OK');
    await settle(t);
    expect(text('How much was it?'), findsNothing);
    expect(text('৳450'), findsOneWidget);
    await tapText(t, 'Save');
    await settle(t);
    expect(transactions.items.single.amountMinor, 45000);
  });

  testWidgets('a walk with a distance asks for minutes in a dialog', (t) async {
    await open(t);
    await send(t, 'ajke 3 km hetechi');
    expect(find.textContaining('How many minutes did it take?'), findsWidgets);
    await tapText(t, 'Minutes');
    await settle(t);
    await t.enterText(find.byType(TextField).last, '40');
    await tapText(t, 'OK');
    await settle(t);
    await tapText(t, 'Save');
    await settle(t);
    expect(health.items.length, 1);
  });

  testWidgets('a text the rules cannot place is shown as not understood', (
    t,
  ) async {
    await open(t);
    await send(t, 'mangoes 5 kg');
    expect(
      find.textContaining('I could not understand: mangoes 5 kg'),
      findsOneWidget,
    );
  });

  testWidgets('Bengali: Bangla digits in, Bangla texts out', (t) async {
    await open(t, bengali: true);
    await t.enterText(
      find.byKey(const Key('quick_input')),
      'দুপুরে ভাত ২৫০ টাকা',
    );
    await tapText(t, 'যোগ করুন');
    await settle(t);
    expect(text('খরচ'), findsOneWidget);
    expect(text('৳২৫০'), findsOneWidget);
    expect(text('সেভ করুন'), findsOneWidget);
  });

  testWidgets('the AI button of the app opens the assistant', (t) async {
    await openScreen(t, AppRoutes.shell, quickAdd: true);
    await settle(t);
    await t.tap(find.bySemanticsLabel('AI assistant'));
    await settle(t);
    expect(find.byType(AssistantPage), findsOneWidget);
  });
}
