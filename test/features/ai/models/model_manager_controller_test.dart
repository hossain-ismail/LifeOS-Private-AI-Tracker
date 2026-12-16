import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/features/ai/models/domain/model_advisor.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/domain/model_download.dart';
import 'package:lifeos/features/ai/models/domain/model_item.dart';
import 'package:lifeos/features/ai/models/presentation/model_manager_controller.dart';

import '../../finance/fakes.dart';
import 'fakes.dart';

const _mb = 1024 * 1024;

void main() {
  final catalog = ModelCatalog.parse(
    File('assets/models/model_catalog.json').readAsStringSync(),
  );
  const q4 = 'qwen3-0.6b-q4km';
  const q8 = 'qwen3-0.6b-q8';

  late FakeModelStore store;
  late FakeModelDownloader downloader;
  late FakeDeviceProfileSource device;
  late FakeLlmEngine engine;
  late FakeSettingsRepository settings;

  DeviceProfile phone({int ramMb = 6000, int freeMb = 10000}) =>
      DeviceProfile(totalRamBytes: ramMb * _mb, freeStorageBytes: freeMb * _mb);

  Future<ModelManagerController> open() async {
    final c = ModelManagerController(
      catalog: catalog,
      store: store,
      downloader: downloader,
      deviceSource: device,
      engine: engine,
      settings: settings,
    );
    await c.reload();
    return c;
  }

  setUp(() {
    store = FakeModelStore();
    downloader = FakeModelDownloader(store);
    device = FakeDeviceProfileSource(phone());
    engine = FakeLlmEngine();
    settings = FakeSettingsRepository();
  });

  ModelItem item(ModelManagerController c, String id) =>
      c.items.firstWhere((i) => i.entry.id == id);

  test('opens with every model listed and the default recommended', () async {
    final c = await open();
    expect(c.ready.value, isTrue);
    expect(c.items.map((i) => i.entry.id), [q4, q8]);
    expect(item(c, q4).status, ModelItemStatus.notDownloaded);
    expect(item(c, q4).isRecommended, isTrue);
    expect(item(c, q8).isRecommended, isFalse);
    expect(item(c, q4).fit!.fits, isTrue);
  });

  test('shows installed, paused and fresh models correctly', () async {
    store.installed.add(q4);
    store.partial[q8] = 400 * _mb;
    final c = await open();
    expect(item(c, q4).status, ModelItemStatus.ready);
    expect(item(c, q4).fit, isNull);
    expect(item(c, q8).status, ModelItemStatus.paused);
    expect(item(c, q8).progress, closeTo(400 * _mb / 804753824, 0.0001));
  });

  test('a phone that cannot be checked still lists the models', () async {
    device.profile = null;
    final c = await open();
    expect(c.device.value, isNull);
    expect(item(c, q4).fit, isNull);
    expect(item(c, q4).isRecommended, isFalse);
    await c.download(q4);
    expect(item(c, q4).status, ModelItemStatus.ready);
  });

  test('only a model that is installed can be shown as selected', () async {
    await settings.set(ModelManagerController.selectedKey, q4);
    var c = await open();
    expect(item(c, q4).isSelected, isFalse);
    store.installed.add(q4);
    c = await open();
    expect(item(c, q4).isSelected, isTrue);
    expect(item(c, q8).isSelected, isFalse);
  });

  test('an empty saved choice means none', () async {
    await settings.set(ModelManagerController.selectedKey, '');
    store.installed.add(q4);
    final c = await open();
    expect(c.items.any((i) => i.isSelected), isFalse);
  });

  group('download', () {
    test('goes through downloading and verifying to ready', () async {
      final c = await open();
      downloader.gate = Completer<void>();
      final seen = <ModelItemStatus>[];
      final sub = c.items.listen((list) {
        expect(list, isNotEmpty, reason: 'listeners never see an empty list');
        seen.add(list.firstWhere((i) => i.entry.id == q4).status);
      });
      final run = c.download(q4);
      await pumpEventQueue();
      expect(item(c, q4).status, ModelItemStatus.downloading);
      expect(item(c, q4).progress, closeTo(0.5, 0.01));
      expect(c.anyBusy, isTrue);
      downloader.gate!.complete();
      await run;
      await sub.cancel();
      expect(seen, contains(ModelItemStatus.verifying));
      expect(item(c, q4).status, ModelItemStatus.ready);
      expect(item(c, q4).progress, 1);
      expect(c.anyBusy, isFalse);
    });

    test('does nothing when the model is already ready', () async {
      store.installed.add(q4);
      final c = await open();
      await c.download(q4);
      expect(downloader.started, isEmpty);
    });

    test('ignores an unknown id', () async {
      final c = await open();
      await c.download('nope');
      expect(downloader.started, isEmpty);
    });

    test('only one download runs at a time', () async {
      final c = await open();
      downloader.gate = Completer<void>();
      final first = c.download(q4);
      await pumpEventQueue();
      await c.download(q8);
      expect(downloader.started, [q4]);
      downloader.gate!.complete();
      await first;
    });

    test('refuses when storage is too small and says why', () async {
      device.profile = phone(freeMb: 300);
      final c = await open();
      await c.download(q4);
      expect(downloader.started, isEmpty);
      expect(item(c, q4).status, ModelItemStatus.notDownloaded);
      expect(item(c, q4).fit!.problem, ModelFitProblem.notEnoughStorage);
    });

    test('refuses when the phone has too little RAM', () async {
      device.profile = phone(ramMb: 2000);
      final c = await open();
      await c.download(q4);
      expect(downloader.started, isEmpty);
      expect(item(c, q4).fit!.problem, ModelFitProblem.notEnoughRam);
    });

    test('a partial download lowers the storage it needs', () async {
      device.profile = phone(freeMb: 400);
      store.partial[q4] = 300 * _mb;
      final c = await open();
      await c.download(q4);
      expect(downloader.started, [q4]);
      expect(item(c, q4).status, ModelItemStatus.ready);
    });

    test('pause keeps the partial file and shows paused', () async {
      final c = await open();
      downloader.gate = Completer<void>();
      final run = c.download(q4);
      await pumpEventQueue();
      c.pause(q4);
      downloader.gate!.complete();
      await run;
      expect(item(c, q4).status, ModelItemStatus.paused);
      expect(item(c, q4).progress, closeTo(0.25, 0.01));
    });

    test('pause on a model that is not downloading does nothing', () async {
      final c = await open();
      c.pause(q4);
      expect(item(c, q4).status, ModelItemStatus.notDownloaded);
    });

    test(
      'a network failure shows failed, keeps progress, and retry works',
      () async {
        final c = await open();
        downloader
          ..outcome = 'network'
          ..leaveBehind = 100 * _mb;
        await c.download(q4);
        expect(item(c, q4).status, ModelItemStatus.failed);
        expect(item(c, q4).failure, DownloadFailure.network);
        expect(item(c, q4).progress, closeTo(100 * _mb / 484220320, 0.0001));

        downloader.outcome = 'ok';
        await c.download(q4);
        expect(item(c, q4).status, ModelItemStatus.ready);
        expect(item(c, q4).failure, isNull);
      },
    );

    test('a hash mismatch shows failed with that reason', () async {
      final c = await open();
      downloader.outcome = 'hash';
      await c.download(q4);
      expect(item(c, q4).status, ModelItemStatus.failed);
      expect(item(c, q4).failure, DownloadFailure.hashMismatch);
    });

    test('the failed state survives a reload until the next try', () async {
      final c = await open();
      downloader.outcome = 'hash';
      await c.download(q4);
      await c.reload();
      expect(item(c, q4).status, ModelItemStatus.failed);
    });

    test('reload keeps the live state of a running download', () async {
      final c = await open();
      downloader.gate = Completer<void>();
      final run = c.download(q4);
      await pumpEventQueue();
      await c.reload();
      expect(item(c, q4).status, ModelItemStatus.downloading);
      downloader.gate!.complete();
      await run;
    });
  });

  group('select / unselect', () {
    test(
      'loads the model, remembers the choice and marks it selected',
      () async {
        store.installed.add(q4);
        final c = await open();
        await c.select(q4);
        expect(engine.loads, ['/models/$q4.gguf']);
        expect(c.loaded.value, isTrue);
        expect(await settings.get(ModelManagerController.selectedKey), q4);
        expect(item(c, q4).isSelected, isTrue);
        expect(c.loadError.value, isNull);
      },
    );

    test('a model that is not ready cannot be selected', () async {
      final c = await open();
      await c.select(q4);
      expect(engine.loads, isEmpty);
      expect(await settings.get(ModelManagerController.selectedKey), isNull);
    });

    test('a load failure is shown and nothing is remembered', () async {
      store.installed.add(q4);
      engine.failWith = 'not enough memory';
      final c = await open();
      await c.select(q4);
      expect(c.loadError.value, 'not enough memory');
      expect(c.loaded.value, isFalse);
      expect(item(c, q4).isSelected, isFalse);
      expect(await settings.get(ModelManagerController.selectedKey), isNull);
    });

    test('a new attempt clears an old load error', () async {
      store.installed.add(q4);
      engine.failWith = 'boom';
      final c = await open();
      await c.select(q4);
      engine.failWith = null;
      await c.select(q4);
      expect(c.loadError.value, isNull);
      expect(c.loaded.value, isTrue);
    });

    test('switching models unloads the first one', () async {
      store.installed.addAll([q4, q8]);
      final c = await open();
      await c.select(q4);
      await c.select(q8);
      expect(engine.unloads, 1);
      expect(engine.loads.length, 2);
      expect(item(c, q8).isSelected, isTrue);
      expect(item(c, q4).isSelected, isFalse);
    });

    test('unselect frees the model and forgets the choice', () async {
      store.installed.add(q4);
      final c = await open();
      await c.select(q4);
      await c.unselect();
      expect(engine.isLoaded, isFalse);
      expect(c.loaded.value, isFalse);
      expect(item(c, q4).isSelected, isFalse);
      expect(await settings.get(ModelManagerController.selectedKey), '');
    });
  });

  group('delete', () {
    test('removes the files and returns the model to not downloaded', () async {
      store.installed.add(q4);
      final c = await open();
      await c.delete(q4);
      expect(store.deleted, [q4]);
      expect(item(c, q4).status, ModelItemStatus.notDownloaded);
    });

    test(
      'deleting the selected model unloads it and clears the choice',
      () async {
        store.installed.add(q4);
        final c = await open();
        await c.select(q4);
        await c.delete(q4);
        expect(engine.isLoaded, isFalse);
        expect(c.loaded.value, isFalse);
        expect(await settings.get(ModelManagerController.selectedKey), '');
      },
    );

    test('deleting another model leaves the selected one loaded', () async {
      store.installed.addAll([q4, q8]);
      final c = await open();
      await c.select(q4);
      await c.delete(q8);
      expect(engine.isLoaded, isTrue);
      expect(await settings.get(ModelManagerController.selectedKey), q4);
    });

    test('deleting a running download stops it first', () async {
      final c = await open();
      downloader.gate = Completer<void>();
      final run = c.download(q4);
      await pumpEventQueue();
      final del = c.delete(q4);
      await pumpEventQueue();
      downloader.gate!.complete();
      await Future.wait([run, del]);
      expect(store.deleted, [q4]);
      expect(item(c, q4).status, ModelItemStatus.notDownloaded);
    });

    test('deleting a failed model clears the failure', () async {
      final c = await open();
      downloader.outcome = 'hash';
      await c.download(q4);
      await c.delete(q4);
      expect(item(c, q4).status, ModelItemStatus.notDownloaded);
      expect(item(c, q4).failure, isNull);
    });

    test('an unknown id is ignored', () async {
      final c = await open();
      await c.delete('nope');
      expect(store.deleted, isEmpty);
    });
  });

  test('ModelItem.startStatus', () {
    expect(
      ModelItem.startStatus(installed: true, partialBytes: 5),
      ModelItemStatus.ready,
    );
    expect(
      ModelItem.startStatus(installed: false, partialBytes: 5),
      ModelItemStatus.paused,
    );
    expect(
      ModelItem.startStatus(installed: false, partialBytes: 0),
      ModelItemStatus.notDownloaded,
    );
  });

  setUpAll(() => Get.testMode = true);
}
