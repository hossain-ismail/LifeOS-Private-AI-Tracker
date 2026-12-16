import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/domain/model_session.dart';
import 'package:lifeos/features/ai/models/presentation/model_manager_controller.dart';

import '../../finance/fakes.dart';
import 'fakes.dart';

void main() {
  final catalog = ModelCatalog.parse(
    File('assets/models/model_catalog.json').readAsStringSync(),
  );
  const q4 = 'qwen3-0.6b-q4km';
  late FakeModelStore store;
  late FakeLlmEngine engine;
  late FakeSettingsRepository settings;
  late ModelSession session;

  setUp(() {
    store = FakeModelStore();
    engine = FakeLlmEngine();
    settings = FakeSettingsRepository();
    session = ModelSession(
      catalog: catalog,
      store: store,
      engine: engine,
      settings: settings,
    );
  });

  Future<void> choose(String id) =>
      settings.set(ModelManagerController.selectedKey, id);

  test('an engine that is already loaded is ready, with no work', () async {
    engine.loadedNow = true;
    expect(await session.ensureLoaded(), isTrue);
    expect(engine.loads, isEmpty);
  });

  test('loads the chosen model from the phone', () async {
    store.installed.add(q4);
    await choose(q4);
    expect(await session.ensureLoaded(), isTrue);
    expect(engine.loads, ['/models/$q4.gguf']);
  });

  test('no choice, an empty choice, an unknown id or a missing file means no model', () async {
    expect(await session.ensureLoaded(), isFalse);
    await choose('');
    expect(await session.ensureLoaded(), isFalse);
    await choose('nope');
    expect(await session.ensureLoaded(), isFalse);
    await choose(q4); // chosen, but the file is not on the phone
    expect(await session.ensureLoaded(), isFalse);
    expect(engine.loads, isEmpty);
  });

  test(
    'a model that will not start means no model, and never throws',
    () async {
      store.installed.add(q4);
      await choose(q4);
      engine.failWith = 'out of memory';
      expect(await session.ensureLoaded(), isFalse);
    },
  );

  test('two requests at once load the model only once', () async {
    store.installed.add(q4);
    await choose(q4);
    final a = session.ensureLoaded();
    final b = session.ensureLoaded();
    expect(await a, isTrue);
    expect(await b, isTrue);
    expect(engine.loads.length, 1);
  });

  test('after a failure a later request tries again', () async {
    store.installed.add(q4);
    await choose(q4);
    engine.failWith = 'boom';
    expect(await session.ensureLoaded(), isFalse);
    engine.failWith = null;
    expect(await session.ensureLoaded(), isTrue);
  });
}
