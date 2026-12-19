import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/edition.dart';
import 'package:lifeos/features/ai/ask/domain/ask_executor.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';
import 'package:lifeos/features/ai/ask/domain/ask_result.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_item.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_prompt.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_add_service.dart';
import 'package:lifeos/features/ai/quickadd/domain/quick_lexicon.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/presentation/health_charts_controller.dart';
import 'package:lifeos/features/health/presentation/health_tab.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../features/profile/fakes.dart' as fakes;

/// The Google Play edition has no medical features (blood pressure, sugar,
/// heart rate, medicines): none of the ways in may work, even by typing.
void main() {
  final lexicon = QuickLexicon.parse(
    File('assets/quickadd/lexicon.json').readAsStringSync(),
  );
  const context = QuickAddContext(accounts: ['Cash', 'bKash']);
  QuickAddService service() => QuickAddService(lexicon: lexicon);

  final clock = UserClock(
    fakes.FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 10, 12),
  );
  AskResult ask(AskQuery q) => AskExecutor(
    AskData(
      transactions: const [],
      accounts: const [],
      categories: const [],
      timeEntries: const [],
      activities: const [],
      health: const [],
      clock: clock,
      weekStart: DateTime.saturday,
      currency: Currencies.bdt,
    ),
  ).run(q);

  tearDown(() => Edition.medical = true);

  group('the full edition (default)', () {
    test('offers every measurement and records blood pressure', () async {
      expect(Edition.medical, isTrue);
      expect(healthKinds, containsAll(HealthKind.values));
      expect(chartKinds, contains(HealthKind.bp));
      final p = await service().understand('BP 140/90', context);
      expect(p.items.map((i) => i.kind), [QuickAddKind.bp]);
    });
  });

  group('the Google Play edition', () {
    setUp(() => Edition.medical = false);

    test('lists no medical measurement anywhere', () {
      for (final k in [
        HealthKind.bp,
        HealthKind.glucose,
        HealthKind.heartRate,
      ]) {
        expect(Edition.allows(k), isFalse, reason: '$k');
        expect(healthKinds, isNot(contains(k)), reason: '$k');
        expect(chartKinds, isNot(contains(k)), reason: '$k');
      }
      expect(
        healthKinds,
        containsAll([
          HealthKind.weight,
          HealthKind.sleep,
          HealthKind.exercise,
          HealthKind.height,
        ]),
      );
      expect(chartKinds, [HealthKind.weight]);
      expect(Edition.firstKind, HealthKind.weight);
    });

    test(
      'Quick Add will not turn typing into a blood pressure record',
      () async {
        for (final text in ['BP 140/90', 'blood pressure 120/80, pulse 70']) {
          final p = await service().understand(text, context);
          expect(p.items, isEmpty, reason: text);
          expect(p.questions, isEmpty, reason: text);
          expect(p.unclear, isNotEmpty, reason: text);
        }
      },
    );

    test('Quick Add will not record a medicine taken', () async {
      final p = await service().understand(
        'bazar korlam, napa khaisi',
        context,
      );
      expect(
        p.items.map((i) => i.kind),
        isNot(contains(QuickAddKind.medicine)),
      );
    });

    test('Quick Add still records money, time and weight', () async {
      final p = await service().understand('lunch 250, weight 70 kg', context);
      expect(p.items.map((i) => i.kind), [
        QuickAddKind.expense,
        QuickAddKind.weight,
      ]);
    });

    test('Ask says it does not track blood pressure, sugar, heart rate or medicine', () {
      for (final q in [
        const AskQuery(tool: AskTool.metricStats, metric: AskMetric.bp),
        const AskQuery(tool: AskTool.metricStats, metric: AskMetric.glucose),
        const AskQuery(tool: AskTool.metricStats, metric: AskMetric.heartRate),
        const AskQuery(tool: AskTool.healthRecords, metric: AskMetric.bp),
        const AskQuery(
          tool: AskTool.medicationAdherence,
          period: AskPeriod.today,
        ),
      ]) {
        expect(
          ask(q),
          isA<UnsupportedResult>(),
          reason: '${q.tool} ${q.metric}',
        );
      }
    });

    test('Ask still answers about weight', () {
      expect(
        ask(
          const AskQuery(tool: AskTool.metricStats, metric: AskMetric.weight),
        ),
        isNot(isA<UnsupportedResult>()),
      );
    });
  });
}
