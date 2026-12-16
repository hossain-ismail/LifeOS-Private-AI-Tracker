import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/ai/ask/domain/month_forecast.dart';
import 'package:lifeos/features/dashboard/domain/forecast_bars.dart';
import 'package:lifeos/features/dashboard/presentation/dashboard_view.dart';
import 'package:lifeos/features/dashboard/presentation/forecast_card.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';

const _today = CalendarDay(2026, 12, 16);

MonthForecast _forecast(int projected) => MonthForecast(
  spentMinor: 0,
  perDayMinor: 0,
  projectedMinor: projected,
  daysLeft: 0,
  paceDays: 10,
  oneOffs: 0,
);

Spend _spend(int year, int month, int day, int amount) =>
    (day: CalendarDay(year, month, day), amountMinor: amount);

void main() {
  tearDown(Get.reset);

  group('the bars', () {
    List<(int, int, int)> shape(ForecastBars b) => [
      for (final x in b.bars) (x.day.month, x.day.day, x.amountMinor),
    ];

    test('earlier months, then the estimate; a quiet month is empty', () {
      final bars = ForecastBars.of(
        [
          _spend(2026, 9, 3, 100),
          _spend(2026, 9, 20, 50),
          _spend(2026, 11, 2, 70),
          _spend(2026, 12, 2, 999),
        ],
        _today,
        _forecast(500),
      );
      expect(bars.byMonth, isTrue);
      expect(shape(bars), [
        (9, 1, 150),
        (10, 1, 0),
        (11, 1, 70),
        (12, 16, 500),
      ]);
      expect(
        [for (final b in bars.bars) b.estimate],
        [false, false, false, true],
      );
    });

    test('six earlier months at most, across a new year', () {
      final bars = ForecastBars.of(
        [_spend(2025, 1, 1, 9), _spend(2026, 12, 2, 5)]
          ..addAll([for (var m = 1; m <= 12; m++) _spend(2026, m, 1, m)]),
        const CalendarDay(2027, 2, 10),
        _forecast(1),
      );
      expect(bars.bars.length, ForecastBars.months + 1);
      expect(bars.bars.first.day, const CalendarDay(2026, 8, 1));
      expect(bars.bars[5].day, const CalendarDay(2027, 1, 1));
    });

    test('no earlier month: what was spent by each week of this one', () {
      final bars = ForecastBars.of(
        [_spend(2026, 12, 3, 10), _spend(2026, 12, 14, 30)],
        _today,
        _forecast(90),
      );
      expect(bars.byMonth, isFalse);
      expect(shape(bars), [
        (12, 7, 10),
        (12, 14, 40),
        (12, 16, 40),
        (12, 16, 90),
      ]);
    });

    test('a week boundary today is not shown twice', () {
      final bars = ForecastBars.of(
        [_spend(2026, 12, 3, 10)],
        const CalendarDay(2026, 12, 14),
        _forecast(20),
      );
      expect([for (final b in bars.bars) b.day.day], [7, 14, 14]);
    });

    test('only very old months: this month instead of empty bars', () {
      final bars = ForecastBars.of(
        [_spend(2025, 1, 1, 9)],
        _today,
        _forecast(20),
      );
      expect(bars.byMonth, isFalse);
    });
  });

  group('the card on Home', () {
    Future<void> open(
      WidgetTester tester,
      List<(int, int)> days, {
      Size size = const Size(411, 914),
      double textScale = 1,
      Locale locale = const Locale('en', 'US'),
      Brightness brightness = Brightness.light,
      FakeBudgetRepository? budgets,
    }) async {
      final accounts = FakeAccountRepository.sample();
      await openScreen(
        tester,
        AppRoutes.shell,
        size: size,
        textScale: textScale,
        phoneLocale: locale,
        brightness: brightness,
        budgets: budgets,
        accounts: accounts,
        transactions: FakeTransactionRepository(accounts, [
          for (final (month, day) in days)
            Transaction(
              id: '$month-$day',
              type: TransactionType.expense,
              accountId: accounts.items.first.id,
              categoryId: 'c-food',
              amountMinor: 10000,
              direction: null,
              occurredAt: DateTime.utc(2026, month, day, 6),
              note: null,
              transferGroupId: null,
              source: TransactionSource.manual,
              items: const [],
            ),
        ]),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
    }

    final tenDays = [for (var d = 4; d <= 13; d++) (12, d)];

    testWidgets('too few records: says so, and shows no number or chart', (
      tester,
    ) async {
      await open(tester, [(12, 13)]);
      expect(find.text('AI forecast'), findsOneWidget);
      expect(find.textContaining('A few more days'), findsOneWidget);
      expect(find.textContaining('may be about'), findsNothing);
      expect(find.byKey(const ValueKey('bar-estimate')), findsNothing);
    });

    testWidgets('no expense at all: no card', (tester) async {
      await open(tester, []);
      expect(find.byType(ForecastCard), findsNothing);
    });

    testWidgets('the estimate, what it comes from and a striped last bar', (
      tester,
    ) async {
      await open(tester, tenDays);
      expect(
        find.text('Month-end spending may be about ৳2,800'),
        findsOneWidget,
      );
      expect(find.textContaining('last 10 days'), findsOneWidget);
      expect(find.textContaining('Budget'), findsNothing);
      final estimate = find.byKey(const ValueKey('bar-estimate'));
      expect(estimate, findsOneWidget);
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: estimate,
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as BarPainter;
      expect(painter.striped, isTrue);
      // Every other bar is solid.
      for (final other in tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byKey(const ValueKey('bar')),
          matching: find.byType(CustomPaint),
        ),
      )) {
        expect((other.painter! as BarPainter).striped, isFalse);
      }
      // The estimate is the tallest.
      for (final bar in find.byKey(const ValueKey('bar')).evaluate()) {
        expect(bar.size!.height, lessThan(tester.getSize(estimate).height));
      }
    });

    testWidgets('a gap between the card and the quick add box', (tester) async {
      await open(tester, tenDays);
      final box = find.textContaining('Write or say');
      await tester.scrollUntilVisible(
        box,
        200,
        scrollable: find
            .descendant(
              of: find.byType(DashboardView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      final ink = find.ancestor(of: box, matching: find.byType(InkWell)).first;
      expect(
        tester.getTopLeft(ink).dy -
            tester.getBottomLeft(find.byType(ForecastCard)).dy,
        greaterThanOrEqualTo(8),
      );
    });

    testWidgets('against the monthly budget', (tester) async {
      await open(tester, tenDays, budgets: FakeBudgetRepository.sample());
      // The sample's monthly budget is 30,000.
      expect(
        find.text('Budget ৳30,000: about ৳27,200 may be left.'),
        findsOneWidget,
      );
    });

    for (final size in testScreenSizes.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('fits $size at $scale with seven bars, Bengali, dark', (
          tester,
        ) async {
          await open(
            tester,
            [for (var m = 6; m <= 11; m++) (m, 2), ...tenDays],
            size: size,
            textScale: scale,
            locale: const Locale('bn', 'BD'),
            brightness: Brightness.dark,
            budgets: FakeBudgetRepository.sample(),
          );
          await tester.scrollUntilVisible(
            find.byType(ForecastCard),
            200,
            scrollable: find
                .descendant(
                  of: find.byType(DashboardView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
