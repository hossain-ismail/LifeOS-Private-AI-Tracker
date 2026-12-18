import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/shared/widgets/soft_card.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/ai/chat/presentation/assistant_page.dart';
import 'package:lifeos/features/ai/chat/presentation/chat_controller.dart';

import '../../../support/open_screen.dart';
import '../../documents/fakes.dart';
import '../../finance/fakes.dart';
import '../../health/fakes.dart';
import '../../time/fakes.dart';

void main() {
  tearDown(Get.reset);

  late FakeTransactionRepository transactions;
  late FakeTimeRepository timeRepo;

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> open(WidgetTester t, {bool bengali = false}) async {
    final accounts = FakeAccountRepository.sample();
    transactions = FakeTransactionRepository(accounts);
    timeRepo = FakeTimeRepository();
    await openScreen(
      t,
      AppRoutes.assistant,
      size: const Size(411, 914),
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      accounts: accounts,
      transactions: transactions,
      health: FakeHealthRepository(),
      timeEntries: timeRepo,
      documents: FakeDocumentRepository(),
      quickAdd: true,
    );
    await settle(t);
    expect(find.byType(AssistantPage), findsOneWidget);
  }

  ChatController chat() => Get.find<ChatController>();

  Future<void> say(WidgetTester t, String message) async {
    await t.enterText(find.byKey(const Key('chat_input')), message);
    await t.tap(find.text('Send'));
    await settle(t);
  }

  /// Writes an expense in the chat and saves it from its card.
  Future<void> spend(WidgetTester t, String message) async {
    final before = transactions.items.length;
    await say(t, message);
    await t.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.ensureVisible(find.text('Save'));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(transactions.items, hasLength(before + 1), reason: 'saved');
    // The tests that follow count the bubbles of their own conversation.
    chat().messages.clear();
  }

  /// The text of the newest bubble and its lines.
  String last() {
    final m = chat().messages.last;
    return [m.text, ...m.lines].join('\n');
  }

  testWidgets('opens on the chat, with no tabs, and example questions', (
    t,
  ) async {
    await open(t);
    expect(find.text('Assistant'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(find.text('Add'), findsNothing);
    expect(find.text('How much did I spend this month?'), findsOneWidget);
    expect(find.byKey(const Key('chat_input')), findsOneWidget);
  });

  testWidgets('a question is answered from the saved records, in bubbles', (
    t,
  ) async {
    await open(t);
    await spend(t, 'lunch 250 taka bkash');
    await say(t, 'how much did I spend this month?');
    expect(chat().messages, hasLength(2));
    expect(chat().messages.first.fromUser, isTrue);
    expect(last(), contains('250'));
    expect(find.text('how much did I spend this month?'), findsOneWidget);
    // The box is empty again.
    expect(
      t.widget<TextField>(find.byKey(const Key('chat_input'))).controller!.text,
      isEmpty,
    );
  });

  testWidgets('a follow-up keeps the question and changes the period', (
    t,
  ) async {
    await open(t);
    await spend(t, 'lunch 250 taka bkash');
    await say(t, 'how much did I spend this month?');
    await say(t, 'and last month?');
    expect(last(), contains('last month'));
    expect(last(), isNot(contains('250')));
    await say(t, 'and this month?');
    expect(last(), contains('250'));
  });

  testWidgets('a record typed in the chat becomes a card, not a saved entry', (
    t,
  ) async {
    await open(t);
    await say(t, 'buy 4 pcs egg at 45');
    expect(last(), 'I read that as a record. Check it, then save.');
    // The card is in the chat, ready; nothing is saved until Save is pressed.
    expect(find.textContaining('Egg (4 pcs)'), findsOneWidget);
    expect(transactions.items, isEmpty);
  });

  testWidgets('the category list in a card has a title, icons and colours', (
    t,
  ) async {
    await open(t);
    await say(t, 'lunch 250 taka bkash');
    final button = find.widgetWithText(OutlinedButton, 'Food');
    await t.ensureVisible(button.first);
    await settle(t);
    await t.tap(button.first);
    await settle(t);
    expect(find.text('Choose category'), findsOneWidget);
    expect(find.byKey(const Key('option_row')), findsWidgets);
    expect(find.byType(ToneIcon), findsWidgets);
    // The one in use is ticked.
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('only the newest record shows cards', (t) async {
    await open(t);
    await say(t, 'buy 4 pcs egg at 45');
    await say(t, 'lunch 250 taka bkash');
    expect(find.text('Save', skipOffstage: false), findsOneWidget);
    expect(
      find.textContaining('Egg (4 pcs)', skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('an example chip asks the question', (t) async {
    await open(t);
    await t.tap(find.text('How much did I spend this month?'));
    await settle(t);
    expect(chat().messages, hasLength(2));
    expect(chat().messages.first.text, 'How much did I spend this month?');
  });

  testWidgets('something it cannot understand says so and offers examples', (
    t,
  ) async {
    await open(t);
    await say(t, 'qwxz plmn vrt');
    expect(chat().messages.last.showExamples, isTrue);
    expect(find.text('How did I sleep last week?'), findsOneWidget);
  });

  testWidgets('Bengali: an answer', (t) async {
    await open(t, bengali: true);
    await t.enterText(
      find.byKey(const Key('chat_input')),
      'এই মাসে কত খরচ হলো?',
    );
    await t.tap(find.text('পাঠান'));
    await settle(t);
    expect(chat().messages, hasLength(2));
    expect(chat().messages.last.showExamples, isFalse);
  });

  testWidgets('a record and a question can follow each other', (t) async {
    await open(t);
    await say(t, 'how much did I spend this month?');
    await say(t, 'lunch 250 taka bkash');
    await say(t, 'how much did I spend this month?');
    expect(chat().messages, hasLength(6));
    expect(chat().messages[3].addText, isNotNull);
    expect(chat().messages.last.addText, isNull);
  });

  testWidgets('every example question is one it can answer', (t) async {
    await open(t);
    for (final q in [
      'How much did I spend this month?',
      'How long did I work this week?',
      'How did I sleep last week?',
      'এই মাসে কত খরচ হলো?',
      'এই সপ্তাহে কত ঘণ্টা কাজ করলাম?',
      'গত সপ্তাহে ঘুম কেমন হলো?',
    ]) {
      await chat().send(q);
      await settle(t);
      final m = chat().messages.last;
      expect(m.showExamples, isFalse, reason: '$q -> ${m.text}');
      expect(m.addText, isNull, reason: '$q -> ${m.text}');
    }
  });

  testWidgets('an empty message is ignored', (t) async {
    await open(t);
    await chat().send('   ');
    await settle(t);
    expect(chat().messages, isEmpty);
  });

  testWidgets('half a record ("lunch") is offered to Add too', (t) async {
    await open(t);
    await chat().send('lunch');
    await settle(t);
    expect(chat().messages.last.addText, 'lunch');
  });

  testWidgets('short follow-ups are understood after a question', (t) async {
    await open(t);
    await spend(t, 'lunch 250 taka bkash');
    for (final q in [
      'and yesterday?',
      'what about last week?',
      'and transport?',
      'গত মাসে?',
      'this year?',
    ]) {
      await chat().send('how much did I spend this month?');
      await chat().send(q);
      await settle(t);
      final m = chat().messages.last;
      expect(m.showExamples, isFalse, reason: '$q -> ${m.text}');
      expect(m.addText, isNull, reason: '$q -> ${m.text}');
      if (q == 'this year?') expect(m.text, contains('this year'));
      expect(m.text, isNot(contains('250 this month')), reason: q);
      expect(m.lines, isEmpty, reason: q);
      expect(
        chat().messages.last.text,
        isNot(contains('I can help')),
        reason: q,
      );
    }
  });

  testWidgets('three examples, one per area, stay on top while talking', (
    t,
  ) async {
    await open(t);
    expect(find.byType(ActionChip), findsNWidgets(3));
    final top = t.getTopLeft(find.byType(ActionChip).first).dy;
    await say(t, 'how much did I spend this month?');
    await say(t, 'qwxz plmn vrt');
    expect(find.byType(ActionChip), findsNWidgets(3));
    expect(t.getTopLeft(find.byType(ActionChip).first).dy, top);
    final bubble = t.getTopLeft(find.text('qwxz plmn vrt')).dy;
    expect(top, lessThan(bubble));
  });

  testWidgets('month end: too soon to say with one day of records', (t) async {
    await open(t);
    await spend(t, 'lunch 250 taka bkash');
    await say(t, 'how much will be left at month end?');
    expect(last(), contains('at least 3 days'));
  });

  testWidgets('month end: a forecast from a few days of spending', (t) async {
    await open(t);
    await spend(t, 'lunch 250 taka bkash porshu');
    await say(t, 'how much will be left at month end?');
    expect(last(), contains('By the end of this month'));
    expect(last(), contains('Spent so far'));
    expect(last(), contains('Days left'));
  });

  testWidgets('every way of asking for the forecast gets past the guardrail', (
    t,
  ) async {
    await open(t);
    for (final q in [
      'how much will be left at month end?',
      'month end forecast',
      'at this rate how much will I spend?',
      'এই গতিতে খরচ চললে মাস শেষে কত থাকবে?',
      'মাসের শেষে কত টাকা থাকবে?',
      'mas sheshe koto thakbe?',
    ]) {
      await chat().send(q);
      await settle(t);
      expect(
        chat().messages.last.text,
        anyOf(contains('at least 3 days'), contains('অন্তত ৩ দিনের')),
        reason: q,
      );
    }
  });

  testWidgets('"can I buy ... for 300" is a question, not a purchase', (
    t,
  ) async {
    await open(t);
    for (final q in [
      'can i buy shoes for 300',
      'ami ki 500 takar shirt kinte pari',
      'আমি কি এখন ৩,০০০ টাকার জুতো কিনতে পারি',
    ]) {
      await chat().send(q);
      await settle(t);
      expect(chat().messages.last.addText, isNull, reason: q);
      expect(chat().messages.last.showExamples, isFalse, reason: q);
    }
    expect(transactions.items, isEmpty);
  });

  testWidgets('one thing: what was spent on it and what it cost', (t) async {
    await open(t);
    await spend(t, 'buy 4 pcs egg at 45 bkash');
    await spend(t, 'rickshaw 60 bkash');
    await spend(t, 'biscuit 30 bkash');

    await say(t, 'how much on rickshaw this year?');
    expect(last(), contains('You spent ৳60 on rickshaw this year (1 times)'));

    await say(t, 'what did eggs cost before?');
    expect(last(), contains('What you paid for egg'));
    expect(last(), contains('৳45 · 4 pcs · ৳11.25 each'));

    // A follow-up about another thing keeps asking for the price.
    await say(t, 'and biscuit?');
    expect(last(), contains('What you paid for biscuit'));
    expect(last(), contains('৳30'));

    // Something never bought: no record, not the total of everything.
    await say(t, 'what did mangoes cost before?');
    expect(last(), contains('no purchase'));

    await say(t, 'how much did I spend on biscuit?');
    expect(last(), contains('You spent ৳30 on biscuit this month'));
    await say(t, 'and last month?');
    expect(last(), contains('no purchase of that last month'));
  });

  testWidgets('Bengali: ডিমের দাম, with no question mark', (t) async {
    await open(t);
    await spend(t, 'ডিম ৪ টা ৪৫ টাকা bkash');
    await chat().send('ডিমের দাম কত ছিল');
    await settle(t);
    expect(last(), contains('45'));
    expect(chat().messages.last.addText, isNull);
  });

  testWidgets('item prices: each time listed, no "each" for one piece', (
    t,
  ) async {
    await open(t);
    await spend(t, 'rickshaw 60 bkash');
    await spend(t, 'rickshaw 80 bkash');
    await say(t, 'what did rickshaw cost before?');
    expect(last(), contains('60'));
    expect(last(), contains('80'));
    await spend(t, 'buy 1 pcs egg at 12 bkash');
    await say(t, 'what did egg cost before?');
    expect(last(), contains('1 pcs'));
    expect(last(), isNot(contains('each')));
  });

  testWidgets('a thing named without asking is not answered as spending', (
    t,
  ) async {
    await open(t);
    await spend(t, 'rickshaw 60 bkash');
    await chat().send('rickshaw');
    await settle(t);
    expect(last(), isNot(contains('You spent')));
  });

  testWidgets('why and where get past the guardrail, question mark or not', (
    t,
  ) async {
    await open(t);
    await spend(t, 'lunch 250 bkash');
    for (final q in [
      'why is this month higher than last',
      'why did I spend more this month?',
      'এই মাসে খরচ বেশি কেন',
    ]) {
      await chat().send(q);
      await settle(t);
      expect(chat().messages.last.addText, isNull, reason: q);
      expect(last(), contains('250'), reason: q);
      expect(last(), anyOf(contains('before'), contains('আগের')), reason: q);
    }
    await say(t, 'where is my money going?');
    expect(last(), contains('100%'));
  });

  testWidgets('a why with a number and no "?" is not taken as a purchase', (
    t,
  ) async {
    await open(t);
    await chat().send('why did I spend 500 more this month');
    await settle(t);
    expect(chat().messages.last.addText, isNull);
  });

  testWidgets('"can i afford a bike" is answered though it names no money', (
    t,
  ) async {
    await open(t);
    await chat().send('can i afford a bike');
    await settle(t);
    expect(last(), contains('How much is it?'));
  });

  testWidgets('"may i buy iphone price 67000" is a question, not a record', (
    t,
  ) async {
    await open(t);
    await chat().send('may i buy iphone price 67000');
    await settle(t);
    expect(chat().messages.last.addText, isNull);
    expect(transactions.items, isEmpty);
  });

  testWidgets('"3 days ago" is saved with that date', (t) async {
    await open(t);
    await spend(t, 'lunch 250 taka bkash 3 days ago');
    final saved = transactions.items.single;
    expect(saved.amountMinor, 25000);
    // The screen's clock stands at 13 December 2026.
    final on = saved.occurredAt.toUtc();
    expect((on.year, on.month, on.day), (2026, 12, 10));
    // Three days of records: the forecast can now be made.
    await say(t, 'how much will be left at month end?');
    expect(last(), contains('By the end of this month'));
  });

  testWidgets('a written date is saved with that date', (t) async {
    await open(t);
    await spend(t, 'lunch 250 taka bkash 5 december');
    final saved = transactions.items.single;
    final on = saved.occurredAt.toUtc();
    expect((on.year, on.month, on.day), (2026, 12, 5));
    expect(saved.amountMinor, 25000);
  });

  testWidgets('the card shows the date of something older than a week', (
    t,
  ) async {
    await open(t);
    await say(t, 'lunch 250 taka bkash 1 december');
    expect(find.textContaining('1 December'), findsWidgets);
    expect(find.textContaining('days ago'), findsNothing);
  });
}
