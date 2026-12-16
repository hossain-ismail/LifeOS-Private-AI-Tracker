import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/domain/model_self_test.dart';
import 'package:lifeos/features/ai/models/presentation/model_manager_controller.dart';

import '../../finance/fakes.dart';
import 'fakes.dart';

void main() {
  group('ModelSelfTest.judge', () {
    test('the right amount as JSON passes', () {
      expect(ModelSelfTest.judge('{"amount":250}'), ModelTestOutcome.passed);
      expect(
        ModelSelfTest.judge(' { "amount" : 250 } '),
        ModelTestOutcome.passed,
      );
      expect(
        ModelSelfTest.judge('{"amount":250,"note":"x"}'),
        ModelTestOutcome.passed,
      );
      expect(ModelSelfTest.judge('{"amount":250.0}'), ModelTestOutcome.passed);
    });

    test('anything else is a wrong answer', () {
      for (final bad in [
        '{"amount":251}',
        '{"amount":"250"}',
        '{"amount":null}',
        '{"total":250}',
        '[250]',
        '250',
        'not json',
        '',
        '{"amount":250',
      ]) {
        expect(
          ModelSelfTest.judge(bad),
          ModelTestOutcome.wrongAnswer,
          reason: bad,
        );
      }
    });

    test('the test question forces JSON and is short', () {
      expect(ModelSelfTest.request.jsonSchema, ModelSelfTest.schema);
      expect(ModelSelfTest.request.user, contains('250'));
      expect(ModelSelfTest.request.maxTokens, lessThanOrEqualTo(32));
      expect(ModelSelfTest.schema, contains('"amount"'));
    });
  });

  group('runSelfTest', () {
    final catalog = ModelCatalog.parse(
      File('assets/models/model_catalog.json').readAsStringSync(),
    );
    const q4 = 'qwen3-0.6b-q4km';
    late AiModelFakes f;
    late List<DateTime> times;

    ModelManagerController make() => ModelManagerController(
      catalog: catalog,
      store: f.store,
      downloader: f.downloader,
      deviceSource: FakeDeviceProfileSource(
        const DeviceProfile(
          totalRamBytes: 6000 * 1024 * 1024,
          freeStorageBytes: 20000 * 1024 * 1024,
        ),
      ),
      engine: f.engine,
      settings: FakeSettingsRepository(),
      now: () => times.removeAt(0),
    );

    setUp(() {
      f = AiModelFakes();
      f.store.installed.add(q4);
      final t = DateTime.utc(2026, 12, 16, 10);
      times = [t, t.add(const Duration(milliseconds: 1500))];
    });

    Future<ModelManagerController> loaded() async {
      final c = make();
      await c.reload();
      await c.select(q4);
      return c;
    }

    test('a right answer passes and reports the time taken', () async {
      final c = await loaded();
      await c.runSelfTest();
      expect(c.testResult.value!.outcome, ModelTestOutcome.passed);
      expect(c.testResult.value!.elapsed, const Duration(milliseconds: 1500));
      expect(c.testing.value, isFalse);
      expect(f.engine.requests.single, same(ModelSelfTest.request));
    });

    test('a wrong answer is reported', () async {
      final c = await loaded();
      f.engine.answer = '{"amount":99}';
      await c.runSelfTest();
      expect(c.testResult.value!.outcome, ModelTestOutcome.wrongAnswer);
    });

    test('an engine failure is reported as failed', () async {
      final c = await loaded();
      f.engine.failComplete = true;
      await c.runSelfTest();
      expect(c.testResult.value!.outcome, ModelTestOutcome.failed);
      expect(c.testing.value, isFalse);
    });

    test('nothing happens when no model is loaded', () async {
      final c = make();
      await c.reload();
      await c.runSelfTest();
      expect(c.testResult.value, isNull);
      expect(f.engine.requests, isEmpty);
    });

    test('a second test cannot start while one is running', () async {
      final c = await loaded();
      f.engine.completeGate = Completer<void>();
      final first = c.runSelfTest();
      await pumpEventQueue();
      expect(c.testing.value, isTrue);
      await c.runSelfTest();
      expect(f.engine.requests.length, 1);
      f.engine.completeGate!.complete();
      await first;
      expect(c.testing.value, isFalse);
    });

    test('a new run clears the old result while it works', () async {
      final c = await loaded();
      await c.runSelfTest();
      times = [
        DateTime.utc(2026, 12, 16, 11),
        DateTime.utc(2026, 12, 16, 11, 0, 2),
      ];
      f.engine.completeGate = Completer<void>();
      final again = c.runSelfTest();
      await pumpEventQueue();
      expect(c.testResult.value, isNull);
      f.engine.completeGate!.complete();
      await again;
      expect(c.testResult.value!.elapsed, const Duration(seconds: 2));
    });

    test(
      'the result is cleared when the model is switched off or deleted',
      () async {
        var c = await loaded();
        await c.runSelfTest();
        await c.unselect();
        expect(c.testResult.value, isNull);

        f = AiModelFakes()..store.installed.add(q4);
        final t = DateTime.utc(2026, 12, 16, 10);
        times = [t, t.add(const Duration(seconds: 1))];
        c = await loaded();
        await c.runSelfTest();
        await c.delete(q4);
        expect(c.testResult.value, isNull);
      },
    );

    test('selecting a model clears an old result', () async {
      final c = await loaded();
      await c.runSelfTest();
      await c.select(q4);
      expect(c.testResult.value, isNull);
    });
  });

  setUpAll(() => Get.testMode = true);
}
