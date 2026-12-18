import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/core/device/network_source.dart';
import 'package:lifeos/features/ai/models/domain/ai_setup_status.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/presentation/ai_setup_controller.dart';
import 'package:lifeos/features/ai/models/presentation/model_manager_controller.dart';

import '../../finance/fakes.dart';
import 'fakes.dart';

const _mb = 1024 * 1024;
const _q4 = 'qwen3-0.6b-q4km';
const _q8 = 'qwen3-0.6b-q8';

class _Network implements NetworkSource {
  bool? unmetered = true;
  int asked = 0;

  @override
  Future<bool?> isUnmetered() async {
    asked++;
    return unmetered;
  }
}

void main() {
  final catalog = ModelCatalog.parse(
    File('assets/models/model_catalog.json').readAsStringSync(),
  );
  late FakeModelStore store;
  late FakeModelDownloader downloader;
  late FakeDeviceProfileSource device;
  late FakeLlmEngine engine;
  late FakeSettingsRepository settings;
  late _Network network;

  DeviceProfile phone({int ramMb = 6000, int freeMb = 10000}) =>
      DeviceProfile(totalRamBytes: ramMb * _mb, freeStorageBytes: freeMb * _mb);

  AiSetupController make() {
    final manager = ModelManagerController(
      catalog: catalog,
      store: store,
      downloader: downloader,
      deviceSource: device,
      engine: engine,
      settings: settings,
    );
    final c = AiSetupController(
      manager: manager,
      settings: settings,
      network: network,
    );
    manager.onInit();
    c.onInit();
    return c;
  }

  setUp(() {
    store = FakeModelStore();
    downloader = FakeModelDownloader(store);
    device = FakeDeviceProfileSource(phone());
    engine = FakeLlmEngine();
    settings = FakeSettingsRepository();
    network = _Network();
  });

  test(
    'a capable phone on Wi-Fi downloads the light model and uses it',
    () async {
      final c = make();
      await c.start();
      expect(downloader.started, [_q4]);
      expect(c.status.value.kind, AiSetupKind.ready);
      expect(engine.isLoaded, isTrue);
      expect(await settings.get(AiSetupController.doneKey), '1');
      expect(await settings.get(ModelManagerController.selectedKey), _q4);
      expect(c.needsNotice.value, isFalse);
    },
  );

  test('it never starts the bigger model by itself', () async {
    final c = make();
    await c.start();
    expect(downloader.started, isNot(contains(_q8)));
  });

  test('mobile data waits for the user; "download now" then goes', () async {
    network.unmetered = false;
    final c = make();
    await c.start();
    expect(downloader.started, isEmpty);
    expect(c.status.value.kind, AiSetupKind.waitingForWifi);
    await c.downloadNow();
    expect(downloader.started, [_q4]);
    expect(c.status.value.kind, AiSetupKind.ready);
  });

  test(
    'when the phone cannot tell the connection, it just downloads',
    () async {
      network.unmetered = null;
      final c = make();
      await c.start();
      expect(downloader.started, [_q4]);
    },
  );

  test(
    'not enough space: nothing is downloaded and the notice is due',
    () async {
      device.profile = phone(freeMb: 300);
      final c = make();
      await c.start();
      expect(downloader.started, isEmpty);
      expect(network.asked, 0);
      expect(c.status.value.kind, AiSetupKind.unavailable);
      expect(c.status.value.problem, AiProblem.notEnoughStorage);
      expect(c.needsNotice.value, isTrue);
      expect(await settings.get(AiSetupController.doneKey), isNull);
    },
  );

  test('not enough memory gives its own reason', () async {
    device.profile = phone(ramMb: 1500);
    final c = make();
    await c.start();
    expect(c.status.value.problem, AiProblem.notEnoughRam);
    expect(c.needsNotice.value, isTrue);
  });

  test('confirming the notice closes it and it is not shown again', () async {
    device.profile = phone(freeMb: 300);
    final first = make();
    await first.start();
    await first.acknowledgeNotice();
    expect(first.needsNotice.value, isFalse);
    expect(first.status.value.kind, AiSetupKind.unavailable);
    // Something changes later (the model list reloads): still no pop-up.
    await first.manager.reload();
    expect(first.needsNotice.value, isFalse);

    // Next launch: still unavailable, but no second pop-up.
    final second = make();
    await second.start();
    expect(second.status.value.kind, AiSetupKind.unavailable);
    expect(second.needsNotice.value, isFalse);
    expect(downloader.started, isEmpty);
  });

  test('a phone that could not be checked is not blocked', () async {
    device.profile = null;
    final c = make();
    await c.start();
    expect(downloader.started, [_q4]);
  });

  test('a model already on the phone is just loaded', () async {
    store.installed.add(_q4);
    final c = make();
    await c.start();
    expect(downloader.started, isEmpty);
    expect(c.status.value.kind, AiSetupKind.ready);
    expect(engine.isLoaded, isTrue);
    expect(await settings.get(AiSetupController.doneKey), '1');
  });

  test(
    'another installed model counts; the light one is not fetched',
    () async {
      store.installed.add(_q8);
      final c = make();
      await c.start();
      expect(downloader.started, isEmpty);
      expect(c.status.value.kind, AiSetupKind.ready);
    },
  );

  test(
    'a model the user deleted is not downloaded again behind their back',
    () async {
      await settings.set(AiSetupController.doneKey, '1');
      final c = make();
      await c.start();
      expect(downloader.started, isEmpty);
      expect(c.status.value.kind, AiSetupKind.notDownloaded);
      // They can still ask for it.
      await c.downloadNow();
      expect(downloader.started, [_q4]);
      expect(c.status.value.kind, AiSetupKind.ready);
    },
  );

  test('a download that broke carries on at the next launch', () async {
    downloader.outcome = 'network';
    downloader.leaveBehind = 100 * _mb;
    final first = make();
    await first.start();
    expect(first.status.value.kind, AiSetupKind.waitingForConnection);
    expect(await settings.get(AiSetupController.doneKey), isNull);

    downloader.outcome = 'ok';
    final second = make();
    await second.start();
    expect(downloader.started, [_q4, _q4]);
    expect(second.status.value.kind, AiSetupKind.ready);
  });

  test('"try again" after a broken connection works', () async {
    downloader.outcome = 'network';
    final c = make();
    await c.start();
    downloader.outcome = 'ok';
    await c.downloadNow();
    expect(c.status.value.kind, AiSetupKind.ready);
  });

  test('a damaged file is a problem, not a quiet wait', () async {
    downloader.outcome = 'hash';
    final c = make();
    await c.start();
    expect(c.status.value.kind, AiSetupKind.failed);
    expect(c.status.value.problem, AiProblem.damagedFile);
    expect(engine.isLoaded, isFalse);
    expect(await settings.get(AiSetupController.doneKey), isNull);
  });

  test('calling start twice downloads once', () async {
    final c = make();
    await Future.wait([c.start(), c.start()]);
    expect(downloader.started, [_q4]);
  });

  test(
    'asking again while a download runs does not start a second one',
    () async {
      downloader.gate = Completer<void>();
      final c = make();
      final run = c.start();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      await c.downloadNow();
      expect(downloader.started, [_q4]);
      downloader.gate!.complete();
      await run;
      expect(downloader.started, [_q4]);
    },
  );

  test('shows progress while the download runs', () async {
    downloader.gate = Completer<void>();
    final c = make();
    final run = c.start();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.status.value.kind, AiSetupKind.downloading);
    expect(c.status.value.progress, closeTo(0.5, 0.01));
    downloader.gate!.complete();
    await run;
    expect(c.status.value.kind, AiSetupKind.ready);
  });
}
