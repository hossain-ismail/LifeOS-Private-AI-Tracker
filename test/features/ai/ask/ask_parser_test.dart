import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';

void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );
  AskQuery? q(String s, {List<String> own = const []}) =>
      parser.parse(s, categoryNames: own);

  group('periods', () {
    test('"so far" with a period keeps that period', () {
      expect(
        q('How much have I spent so far this month?')!.period,
        AskPeriod.thisMonth,
      );
      expect(
        q('How much have I spent in total this year so far?')!.period,
        AskPeriod.thisYear,
      );
      expect(
        q('এই মাসে এখন পর্যন্ত কত খরচ হয়েছে?')!.period,
        AskPeriod.thisMonth,
      );
      expect(q('How much have I spent so far?')!.period, AskPeriod.allTime);
      expect(q('How much have I spent ever?')!.period, AskPeriod.allTime);
    });
    test('possessive forms: today\'s, month\'s', () {
      final a = q(
        'What is the difference between today\'s and yesterday\'s spending?',
      )!;
      expect(a.period, AskPeriod.today);
      expect(a.compareTo, AskPeriod.yesterday);
      final b = q(
        'Is this month\'s spending higher or lower than last month\'s?',
      )!;
      expect(b.period, AskPeriod.thisMonth);
      expect(b.compareTo, AskPeriod.lastMonth);
      final c = q('আজ আর গতকালের খরচের পার্থক্য কত?')!;
      expect(c.period, AskPeriod.today);
      expect(c.compareTo, AskPeriod.yesterday);
      final d = q('এই মাসের খরচ গত মাসের চেয়ে বেশি নাকি কম?')!;
      expect(d.compareTo, AskPeriod.lastMonth);
    });
    test('named periods in three languages', () {
      expect(q('How much did I spend today?')!.period, AskPeriod.today);
      expect(q('গতকাল কত খরচ হয়েছে?')!.period, AskPeriod.yesterday);
      expect(q('ei mashe koto khoroch?')!.period, AskPeriod.thisMonth);
      expect(q('goto shoptahe koto khoroch?')!.period, AskPeriod.lastWeek);
      expect(q('How much did I spend last year?')!.period, AskPeriod.lastYear);
    });
    test('"last N days", with Bangla digits too', () {
      expect(q('spending in the last 7 days')!.period, AskPeriod.last7Days);
      expect(q('গত ৩০ দিনে কত খরচ?')!.period, AskPeriod.last30Days);
      expect(
        q('How much did I spend in the past 10 days?')!.period,
        AskPeriod.lastDays(10),
      );
    });
    test('a weekday name', () {
      expect(
        q('How much did I spend on Friday?')!.period,
        AskPeriod.onWeekday(DateTime.friday),
      );
      expect(
        q('সোমবার কত খরচ হয়েছে?')!.period,
        AskPeriod.onWeekday(DateTime.monday),
      );
    });
    test(
      'no period: this month for money, a sensible default for the rest',
      () {
        expect(q('How much did I spend?')!.period, AskPeriod.thisMonth);
        expect(q('What is my latest weight?')!.period, AskPeriod.allTime);
        expect(q('How did I sleep?')!.period, AskPeriod.last7Days);
      },
    );
    test(
      'comparing: the current period is asked about, the other is compared',
      () {
        final c = q('Compare my spending this week with last week')!;
        expect(
          [c.period, c.compareTo],
          [AskPeriod.thisWeek, AskPeriod.lastWeek],
        );
        final m = q('Did I spend more this month than last month?')!;
        expect(
          [m.period, m.compareTo],
          [AskPeriod.thisMonth, AskPeriod.lastMonth],
        );
      },
    );
  });

  group('money', () {
    test('totals with a category and an account', () {
      var r = q('How much did I spend on transport last week?')!;
      expect([r.tool, r.category], [AskTool.expenseTotal, 'Transport']);
      r = q('How much did I spend from bKash this month?')!;
      expect([r.tool, r.account], [AskTool.expenseTotal, 'bkash']);
    });
    test('income, balance, budget, transfers, cash flow', () {
      expect(q('What is my income this month?')!.tool, AskTool.incomeTotal);
      expect(q('What is my balance?')!.tool, AskTool.accountBalance);
      expect(q('Am I over budget?')!.tool, AskTool.budgetStatus);
      expect(
        q('How much did I transfer from Bank to bKash?')!.tool,
        AskTool.transferTotal,
      );
      expect(q('How much did I save this month?')!.tool, AskTool.cashflow);
    });
    test('breakdown, biggest and latest', () {
      var r = q('Show my spending by category this month')!;
      expect(
        [r.tool, r.groupBy],
        [AskTool.expenseBreakdown, AskGroup.category],
      );
      r = q('Which day did I spend the most?')!;
      expect([r.tool, r.groupBy], [AskTool.expenseBreakdown, AskGroup.day]);
      r = q('What was my biggest expense this month?')!;
      expect(
        [r.tool, r.sort, r.limit],
        [AskTool.transactions, AskSort.largest, 1],
      );
      r = q('Show my last 5 expenses')!;
      expect(
        [r.tool, r.sort, r.limit, r.period],
        [AskTool.transactions, AskSort.latest, 5, AskPeriod.allTime],
      );
      r = q('What was my last expense?')!;
      expect([r.tool, r.limit], [AskTool.transactions, 1]);
    });
    test('spending on medicine is an expense, not a medicine question', () {
      expect(
        q('How much did I spend on medicine this month?')!.tool,
        AskTool.expenseTotal,
      );
    });
    test('the user\'s own category name is used', () {
      expect(
        q(
          'How much did I spend on coffee this month?',
          own: ['Coffee'],
        )!.category,
        'Coffee',
      );
    });
  });

  group('time', () {
    test('asking for details or what takes most time is a breakdown', () {
      for (final s in [
        'give me details about my time where my most of the time goes',
        'where my time goes',
        'where has my time gone? details please',
        'What takes most of my time?',
        'time details',
        'আমার সময়ের বিস্তারিত দেখাও',
        'amar shomoy er bistarito',
      ]) {
        expect(q(s)?.tool, AskTool.timeBreakdown, reason: s);
      }
      expect(q('where my money goes')?.tool, AskTool.expenseBreakdown);
      expect(q('longest study session, most hours')?.tool, AskTool.timeEntries);
    });

    test('totals, breakdowns, entries, averages, goals', () {
      var r = q('How many hours did I study this week?')!;
      expect([r.tool, r.category], [AskTool.timeTotal, 'Learning']);
      expect(
        q('Show my time by category this week')!.tool,
        AskTool.timeBreakdown,
      );
      r = q('Show my last 3 activities')!;
      expect([r.tool, r.limit], [AskTool.timeEntries, 3]);
      expect(
        q('What are my average daily work hours this month?')!.tool,
        AskTool.averageTime,
      );
      expect(q('How is my study goal going?')!.tool, AskTool.goalProgress);
    });
    test('"which day" asks for a day-by-day breakdown', () {
      final r = q('Which day did I work the longest this week?')!;
      expect([r.tool, r.groupBy], [AskTool.timeBreakdown, AskGroup.day]);
    });
  });

  group('health', () {
    test('measurements and what is asked of them', () {
      var r = q('What is my average sugar this month?')!;
      expect(
        [r.tool, r.metric, r.agg],
        [AskTool.metricStats, AskMetric.glucose, AskAgg.avg],
      );
      r = q('What was my highest blood pressure last week?')!;
      expect([r.metric, r.agg], [AskMetric.bp, AskAgg.max]);
      r = q('Is my weight going up?')!;
      expect([r.metric, r.agg], [AskMetric.weight, AskAgg.trend]);
      r = q('What is my fasting sugar?')!;
      expect(r.context, 'fasting');
    });
    test('a list of readings', () {
      expect(
        q('Show my BP readings from last week')!.tool,
        AskTool.healthRecords,
      );
    });
    test('sleep', () {
      var r = q('How many hours did I sleep last night?')!;
      expect(
        [r.tool, r.agg, r.period],
        [AskTool.sleepStats, AskAgg.total, AskPeriod.lastNight],
      );
      expect(q('What time do I usually go to bed?')!.agg, AskAgg.avgBedtime);
      expect(
        q('Which night did I sleep the least this week?')!.agg,
        AskAgg.min,
      );
    });
    test('exercise and medicine adherence', () {
      expect(
        q('How many minutes did I exercise this month?')!.tool,
        AskTool.exerciseSummary,
      );
      expect(
        q('Did I miss any medicine this week?')!.tool,
        AskTool.medicationAdherence,
      );
    });
    test('what the app does not keep is a polite "unsupported"', () {
      expect(
        q('How many kilometres did I walk today?')!.tool,
        AskTool.unsupported,
      );
      expect(
        q('How many of my medicines are left?')!.tool,
        AskTool.unsupported,
      );
    });
  });

  test('a question that is not about the user\'s data gives nothing', () {
    expect(q('Tell me a joke'), isNull);
    expect(q('What is the capital of France?'), isNull);
    expect(q(''), isNull);
  });

  test('the plan names map to tools, and unknown names do not', () {
    expect(AskTool.byPlanName('get_expense_total'), AskTool.expenseTotal);
    expect(AskTool.byPlanName('get_steps'), AskTool.stepCount);
    expect(AskTool.byPlanName('get_nothing'), isNull);
    expect(AskTool.expenseTotal.planName, 'get_expense_total');
  });

  test('copyWith keeps the rest', () {
    final a = const AskQuery(
      tool: AskTool.expenseTotal,
      category: 'Food',
      metric: AskMetric.bp,
    );
    final b = a.copyWith(period: AskPeriod.today);
    expect(
      [b.period, b.category, b.metric, b.tool],
      [AskPeriod.today, 'Food', AskMetric.bp, AskTool.expenseTotal],
    );
    expect(a.toString(), contains('Food'));
  });

  group('routing: record questions are not documents or other topics', () {
    test('visits, summaries and PDFs are not searched in the documents', () {
      for (final text in [
        'When did I last visit a doctor?',
        'Show my health summary for the doctor',
        'Make my health report',
        'Make my health records into a PDF',
        'কার ডাক্তার দেখানোর তারিখ কাছে?',
        'ডাক্তারকে দেখানোর জন্য গত এক মাসের সারাংশ বানাও',
        'amar health report baniye dao',
      ]) {
        expect(q(text)!.tool, AskTool.unsupported, reason: text);
      }
    });
    test('fever is not spending or time', () {
      for (final text in ['When was my last fever?', 'শেষ কবে জ্বর হয়েছিল?']) {
        expect(q(text)!.tool, AskTool.unsupported, reason: text);
      }
    });
    test('spending on such things is still money', () {
      expect(
        q('How much did I spend eating out this month?')!.tool,
        AskTool.expenseTotal,
      );
      expect(q('এই মাসে ওষুধে কত টাকা গেছে?')!.tool, AskTool.expenseTotal);
      expect(
        q('এই মাসে ছুটির দিনে কত ঘণ্টা কাজ করেছি?')!.tool,
        isNot(AskTool.unsupported),
      );
    });
    test('a pace question about steps is not a spending forecast', () {
      expect(
        q('At this pace, how many steps will I walk in a month?')!.tool,
        AskTool.unsupported,
      );
      expect(q('এই গতিতে হাঁটলে মাসে কত ধাপ হবে?')!.tool, AskTool.unsupported);
      expect(
        q('At this rate, how much will be left at month end?')!.tool,
        AskTool.monthForecast,
      );
    });
    test('"run out" is not running', () {
      expect(
        q('How many days after payday does my money run out?')?.tool,
        isNot(AskTool.exerciseSummary),
      );
      expect(q('How long did I run this week?')!.tool, AskTool.exerciseSummary);
    });
    test('a Bangla "the medicine" still counts as a medicine word', () {
      expect(
        q('কোন ওষুধটা সবচেয়ে বেশি মিস হয়?')!.tool,
        AskTool.medicationAdherence,
      );
    });
  });

  group('more ways of asking', () {
    test('Bangla suffixes on health words are understood', () {
      expect(q('গত মাসের সুগারের রেকর্ড দেখাও')!.tool, AskTool.healthRecords);
      expect(q('এই বছর ওজনের পরিবর্তন কত?')!.tool, AskTool.metricStats);
      expect(q('আমার শেষ প্রেশার কত ছিল?')!.tool, AskTool.metricStats);
    });
    test('"am I within budget" is a budget question', () {
      for (final text in [
        'আমি কি এই মাসের বাজেটের ভেতরে আছি?',
        'গত মাসে আমি বাজেটের মধ্যে ছিলাম কি?',
      ]) {
        expect(q(text)!.tool, AskTool.budgetStatus, reason: text);
      }
    });
    test('"if I buy" is an afford question and keeps the price', () {
      final r = q('৫০০০ টাকার ফোন কিনলে বাজেটে সমস্যা হবে কি?')!;
      expect(r.tool, AskTool.canAfford);
      expect(r.amount, 5000);
    });
    test('"may I buy ... price 67000" and other ways to ask are afford', () {
      for (final text in [
        'may I buy iPhone price 67000',
        'should I buy a phone for 20000',
        'is it ok to buy a laptop 50000',
        'can I purchase a bike 90000',
        'Can I spend 10,000 taka right now?',
        'আইফোন কিনব কি? দাম ৬৭০০০',
      ]) {
        expect(q(text)!.tool, AskTool.canAfford, reason: text);
      }
      expect(q('may I buy iPhone price 67000')!.amount, 67000);
      expect(q('Can I spend 10,000 taka right now?')!.amount, 10000);
    });
    test('"how much can I spend" is not an afford question', () {
      expect(
        q('How much can I spend per day without crossing the budget?')?.tool,
        isNot(AskTool.canAfford),
      );
    });
    test('cash out and deposit are transfers', () {
      expect(
        q('How much have I cashed out from bKash this month?')!.tool,
        AskTool.transferTotal,
      );
      expect(
        q('How much did I deposit in the bank last month?')!.tool,
        AskTool.transferTotal,
      );
    });
    test('"am I sleeping enough" shows the average sleep, no verdict', () {
      for (final text in [
        'Am I sleeping enough?',
        'Am I sleeping too little?',
        'আমি কি যথেষ্ট ঘুমাচ্ছি?',
      ]) {
        final r = q(text)!;
        expect(r.tool, AskTool.sleepStats, reason: text);
        expect(r.agg, AskAgg.avg, reason: text);
      }
    });
    test('the longest working day is a time question grouped by day', () {
      final r = q('Which is my longest working day this month?')!;
      expect(r.tool, AskTool.timeBreakdown);
      expect(r.groupBy, AskGroup.day);
    });
  });

  group('things the app does not keep get an honest "not tracked"', () {
    test('loans and debts, in three languages', () {
      for (final text in [
        'How much have I borrowed, and from whom?',
        'Who owes me money, and how much?',
        'What is my total debt altogether?',
        'সব মিলিয়ে আমার মোট দেনা কত?',
        'কার ধার শোধ করা বাকি আছে?',
      ]) {
        expect(q(text)!.tool, AskTool.unsupported, reason: text);
      }
    });
    test('allergies, vaccines, checkups, symptoms, meals, days off', () {
      for (final text in [
        'What allergy records do I have?',
        'Show my vaccination records',
        'When is my next test or checkup?',
        'টিকা নেওয়ার রেকর্ড দেখাও',
        'amar last jor kobe hoisilo?',
        'গত মাসে কয়দিন অসুস্থ ছিলাম?',
        'What have I eaten today?',
        'How many days off did I take last month?',
        'Which habit looks bad in my records?',
      ]) {
        expect(q(text)!.tool, AskTool.unsupported, reason: text);
      }
    });
    test('walking time and streaks are not kept', () {
      for (final text in [
        'How many minutes did I walk today?',
        'For how many days have I been walking regularly?',
        'At this pace, how many steps will I walk in a month?',
      ]) {
        expect(q(text)!.tool, AskTool.unsupported, reason: text);
      }
    });
    test('a family member\'s records are not the user\'s', () {
      for (final text in [
        'বাবার প্রেশার শেষ কত ছিল?',
        'মায়ের সুগারের রেকর্ড এই সপ্তাহে কেমন?',
        "What was my mother's last blood pressure?",
      ]) {
        expect(q(text)!.tool, AskTool.unsupported, reason: text);
      }
    });
    test('but spending on a loan or on family is still money', () {
      expect(
        q("How much did I spend on my mother's medicine this month?")!.tool,
        AskTool.expenseTotal,
      );
      expect(
        q('How much did I spend on loan repayment this month?')!.tool,
        AskTool.expenseTotal,
      );
      expect(
        q('পরিবারের স্বাস্থ্য খরচ এই মাসে কত?')!.tool,
        AskTool.expenseTotal,
      );
    });
  });

  group('documents', () {
    test(
      'doctor, prescription, report and notes questions search the documents',
      () {
        for (final text in [
          'What did the doctor say about my sugar?',
          'What does my prescription say?',
          'Show my report about cholesterol',
          'What is in my notes about the kidney?',
          'ডাক্তার ওষুধ নিয়ে কী বলেছেন?',
          'প্রেসক্রিপশনে কী লেখা আছে?',
          'রিপোর্টে সুগার কত?',
          'daktar ki bolechilo?',
        ]) {
          expect(q(text)!.tool, AskTool.searchDocuments, reason: text);
        }
      },
    );
    test('a spending question that mentions a doctor is still about money', () {
      expect(
        q('How much did I spend on doctor visits this month?')!.tool,
        AskTool.expenseTotal,
      );
      expect(q('ডাক্তারের পেছনে কত খরচ হয়েছে?')!.tool, AskTool.expenseTotal);
    });
    test(
      'health questions without a document word are not document searches',
      () {
        expect(
          q('What was my latest sugar reading?')!.tool,
          AskTool.metricStats,
        );
        expect(
          q('How many hours did I sleep last night?')!.tool,
          AskTool.sleepStats,
        );
      },
    );
  });
}
