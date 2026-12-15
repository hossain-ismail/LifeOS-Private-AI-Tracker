import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/presentation/charts/line_chart.dart';
import 'package:lifeos/features/health/presentation/health_charts_page.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

DateTime z(int month, int day, [int hour = 8]) =>
    DateTime.utc(2026, month, day, hour);

BpRecord bp(DateTime at, int s, int d) => BpRecord(
  id: 'bp$at',
  recordedAt: at,
  note: null,
  systolic: s,
  diastolic: d,
);

GlucoseRecord glucose(DateTime at, int x100, GlucoseUnit u) => GlucoseRecord(
  id: 'g$at',
  recordedAt: at,
  note: null,
  valueX100: x100,
  unit: u,
  context: GlucoseContext.fasting,
);

MetricRecord metric(DateTime at, HealthKind k, int x100) => MetricRecord(
  id: 'm$k$at',
  recordedAt: at,
  note: null,
  metric: k,
  valueX100: x100,
);

FakeHealthRepository sample() => FakeHealthRepository([
  bp(z(12, 12), 130, 85),
  bp(z(12, 8), 120, 80),
  bp(z(11, 20), 110, 70),
  bp(z(10, 20), 140, 90), // outside 30 days, inside 90
  glucose(z(12, 10), 9500, GlucoseUnit.mgdl),
  glucose(z(12, 12), 550, GlucoseUnit.mmol),
  metric(z(12, 1), HealthKind.weight, 7400),
  metric(z(12, 12), HealthKind.weight, 7250),
  metric(z(12, 5), HealthKind.heartRate, 6800),
]);

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> openCharts(
    WidgetTester tester, {
    FakeHealthRepository? health,
    Locale locale = const Locale('en', 'US'),
  }) async {
    await openScreen(
      tester,
      AppRoutes.shell,
      phoneLocale: locale,
      health: health ?? sample(),
    );
    await settle(tester);
    final bn = locale.languageCode == 'bn';
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(bn ? 'স্বাস্থ্য' : 'Health'),
      ),
    );
    await settle(tester);
    await tester.tap(find.text(bn ? 'স্বাস্থ্যের চার্ট' : 'Health charts'));
    await settle(tester);
    expect(find.byType(HealthChartsPage), findsOneWidget);
  }

  Future<void> pick(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).first);
    await settle(tester);
  }

  Future<void> row(WidgetTester tester, String label, String value) async {
    // A label and its value sit in one row.
    final r = find.ancestor(of: find.text(label), matching: find.byType(Row));
    expect(
      find.descendant(of: r.first, matching: find.text(value)),
      findsOneWidget,
      reason: '$label = $value',
    );
  }

  group('blood pressure', () {
    testWidgets('starts here, over 30 days, with both numbers', (tester) async {
      await openCharts(tester);
      expect(find.byType(LineChart), findsOneWidget);
      expect(find.text('Top number'), findsOneWidget);
      expect(find.text('Bottom number'), findsOneWidget);
      await row(tester, 'Latest', '130/85');
      await row(tester, 'Average', '120/78');
      await row(tester, 'Lowest', '110/70');
      await row(tester, 'Highest', '130/85');
      await row(tester, 'Records', '3');
    });

    testWidgets('a longer period brings older readings in', (tester) async {
      await openCharts(tester);
      await pick(tester, '90 days');
      await row(tester, 'Records', '4');
      await row(tester, 'Average', '125/81');
      await row(tester, 'Highest', '140/90');
    });

    testWidgets('a shorter one leaves them out', (tester) async {
      await openCharts(tester);
      await pick(tester, '7 days');
      await row(tester, 'Records', '2');
      await row(tester, 'Lowest', '120/80');
    });

    testWidgets('a screen reader gets the whole chart in words', (
      tester,
    ) async {
      await openCharts(tester);
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'Blood pressure, 30 days: 3 records\. Latest 130/85, average 120/78, lowest 110/70, highest 130/85\.',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('blood sugar in one unit', () {
    testWidgets('starts in the unit last typed (mmol/L here)', (tester) async {
      await openCharts(tester);
      await pick(tester, 'Blood sugar');
      await row(tester, 'Latest', '5.50 mmol/L');
      await row(tester, 'Lowest', '5.27 mmol/L');
      await row(tester, 'Average', '5.39 mmol/L');
    });

    testWidgets('switching the unit converts every reading', (tester) async {
      await openCharts(tester);
      await pick(tester, 'Blood sugar');
      await pick(tester, 'mg/dL');
      await row(tester, 'Latest', '99.09 mg/dL');
      await row(tester, 'Lowest', '95 mg/dL');
      await row(tester, 'Average', '97.05 mg/dL');
      await row(tester, 'Records', '2');
    });

    testWidgets('the unit chips show only for blood sugar', (tester) async {
      await openCharts(tester);
      expect(find.text('mmol/L'), findsNothing);
      await pick(tester, 'Blood sugar');
      expect(find.text('mmol/L'), findsOneWidget);
      await pick(tester, 'Weight');
      expect(find.text('mmol/L'), findsNothing);
    });
  });

  group('weight and heart rate', () {
    testWidgets('weight with its decimals', (tester) async {
      await openCharts(tester);
      await pick(tester, 'Weight');
      await row(tester, 'Latest', '72.50 kg');
      await row(tester, 'Highest', '74 kg');
      await row(tester, 'Average', '73.25 kg');
      expect(find.text('Top number'), findsNothing);
    });

    testWidgets('heart rate', (tester) async {
      await openCharts(tester);
      await pick(tester, 'Heart rate');
      await row(tester, 'Latest', '68 bpm');
      await row(tester, 'Records', '1');
    });
  });

  group('when there is nothing', () {
    testWidgets('a period without records says so and shows no chart', (
      tester,
    ) async {
      await openCharts(tester, health: FakeHealthRepository());
      expect(find.text('No records in this period yet.'), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
      expect(find.text('Records'), findsNothing);
    });

    testWidgets('a kind with no readings says so, others still work', (
      tester,
    ) async {
      await openCharts(
        tester,
        health: FakeHealthRepository([bp(z(12, 12), 120, 80)]),
      );
      await pick(tester, 'Weight');
      expect(find.text('No records in this period yet.'), findsOneWidget);
      await pick(tester, 'Blood pressure');
      expect(find.byType(LineChart), findsOneWidget);
    });

    testWidgets('one reading is still drawn and summarised', (tester) async {
      await openCharts(
        tester,
        health: FakeHealthRepository([bp(z(12, 12), 120, 80)]),
      );
      expect(find.byType(LineChart), findsOneWidget);
      await row(tester, 'Latest', '120/80');
      await row(tester, 'Average', '120/80');
      await row(tester, 'Records', '1');
    });
  });

  testWidgets('in Bengali: words and digits', (tester) async {
    await openCharts(tester, locale: const Locale('bn', 'BD'));
    expect(find.text('রক্তচাপ'), findsWidgets);
    await row(tester, 'সর্বশেষ', '১৩০/৮৫');
    await row(tester, 'গড়', '১২০/৭৮');
    await row(tester, 'রেকর্ড', '৩');
    expect(find.text('৩০ দিন'), findsOneWidget);
  });
}
