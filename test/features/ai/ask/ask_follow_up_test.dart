import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';

/// "and last month?", "what about transport?": the last question again with
/// one thing changed.
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );

  AskQuery ask(String q) => parser.parse(q)!;

  final food = ask('how much did I spend on food this month?');

  test('the starting question', () {
    expect(food.tool, AskTool.expenseTotal);
    expect(food.category, isNotNull);
  });

  test('another period keeps the thing asked about', () {
    const bought = AskQuery(tool: AskTool.itemSpend, item: 'rickshaw');
    final q = parser.followUp('and last month?', bought)!;
    expect(q.tool, AskTool.itemSpend);
    expect(q.item, 'rickshaw');
    final other = parser.followUp('what about food?', bought)!;
    expect(other.tool, AskTool.expenseTotal);
    expect(other.item, isNull);
  });

  test('another period keeps the category', () {
    final q = parser.followUp('and last month?', food)!;
    expect(q.tool, AskTool.expenseTotal);
    expect(q.period, AskPeriod.lastMonth);
    expect(q.category, food.category);
  });

  test('another category keeps the period', () {
    final last = parser.followUp('and last month?', food)!;
    final q = parser.followUp('what about transport?', last)!;
    expect(q.category, isNot(food.category));
    expect(q.category, isNotNull);
    expect(q.period, AskPeriod.lastMonth);
  });

  test('another account', () {
    final balance = ask('what is my cash balance?');
    final q = parser.followUp('and bkash?', balance)!;
    expect(q.tool, AskTool.accountBalance);
    expect(q.account, 'bkash');
  });

  test('a category narrows a breakdown to a total', () {
    const breakdown = AskQuery(
      tool: AskTool.expenseBreakdown,
      groupBy: AskGroup.category,
    );
    final q = parser.followUp('and food?', breakdown)!;
    expect(q.tool, AskTool.expenseTotal);
    expect(q.groupBy, isNull);
    const byTime = AskQuery(tool: AskTool.timeBreakdown);
    expect(parser.followUp('and study?', byTime)!.tool, AskTool.timeTotal);
  });

  test('a period alone keeps a breakdown as it is', () {
    const breakdown = AskQuery(
      tool: AskTool.expenseBreakdown,
      groupBy: AskGroup.category,
    );
    final q = parser.followUp('last month?', breakdown)!;
    expect(q.tool, AskTool.expenseBreakdown);
    expect(q.groupBy, AskGroup.category);
  });

  test('time and income questions look at their own categories', () {
    for (final tool in [
      AskTool.timeTotal,
      AskTool.timeEntries,
      AskTool.averageTime,
    ]) {
      expect(
        parser.followUp('and study?', AskQuery(tool: tool))?.category,
        parser.parse('how long did I study this week?')!.category,
        reason: '$tool',
      );
    }
    expect(
      parser
          .followUp('and salary?', const AskQuery(tool: AskTool.incomeTotal))
          ?.category,
      isNotNull,
    );
  });

  group('not a follow-up', () {
    test('nothing to change', () {
      expect(parser.followUp('and?', food), isNull);
      expect(parser.followUp('', food), isNull);
    });
    test('a long sentence is a new message', () {
      expect(
        parser.followUp(
          'I was thinking about what happened last month ok',
          food,
        ),
        isNull,
      );
    });
    test('after a document search or something unsupported', () {
      for (final tool in [AskTool.searchDocuments, AskTool.unsupported]) {
        expect(
          parser.followUp('and last month?', AskQuery(tool: tool)),
          isNull,
          reason: '$tool',
        );
      }
    });
  });
}
