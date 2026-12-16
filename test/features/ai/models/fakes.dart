import 'dart:async';
import 'dart:io';

import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/core/device/device_profile_source.dart';
import 'package:lifeos/features/ai/models/domain/llm_engine.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/domain/model_download.dart';
import 'package:lifeos/features/ai/models/domain/model_entry.dart';
import 'package:lifeos/features/ai/models/domain/model_store.dart';

class FakeModelStore implements ModelStore {
  final Set<String> installed = {};
  final Map<String, int> partial = {};
  final List<String> deleted = [];

  @override
  Future<bool> isInstalled(ModelEntry model) async =>
      installed.contains(model.id);

  @override
  Future<String?> pathOf(ModelEntry model) async =>
      installed.contains(model.id) ? '/models/${model.fileName}' : null;

  @override
  Future<int> partialBytes(ModelEntry model) async => partial[model.id] ?? 0;

  @override
  Future<void> delete(ModelEntry model) async {
    installed.remove(model.id);
    partial.remove(model.id);
    deleted.add(model.id);
  }
}

/// A downloader the test steers by hand.
class FakeModelDownloader implements ModelDownloader {
  FakeModelDownloader(this.store);

  final FakeModelStore store;
  final List<String> started = [];

  /// Completed when the test lets the current download carry on.
  Completer<void>? gate;

  /// Holds the download in its "checking the file" step.
  Completer<void>? verifyGate;

  /// What to do once the gate opens: 'ok', or a failure name.
  String outcome = 'ok';

  /// Bytes to report as left behind when it stops.
  int leaveBehind = 0;

  @override
  Future<String?> download(
    ModelEntry model, {
    void Function(DownloadProgress progress)? onProgress,
    void Function()? onVerifying,
    CancelToken? cancel,
  }) async {
    started.add(model.id);
    onProgress?.call(DownloadProgress(model.sizeBytes ~/ 2, model.sizeBytes));
    if (gate != null) await gate!.future;
    if (cancel?.isCancelled ?? false) {
      store.partial[model.id] = model.sizeBytes ~/ 4;
      return null;
    }
    switch (outcome) {
      case 'ok':
        onProgress?.call(DownloadProgress(model.sizeBytes, model.sizeBytes));
        onVerifying?.call();
        if (verifyGate != null) await verifyGate!.future;
        store.partial.remove(model.id);
        store.installed.add(model.id);
        return '/models/${model.fileName}';
      case 'network':
        store.partial[model.id] = leaveBehind;
        throw const DownloadException(DownloadFailure.network);
      case 'hash':
        store.partial.remove(model.id);
        throw const DownloadException(DownloadFailure.hashMismatch);
    }
    throw StateError('unknown outcome $outcome');
  }
}

class FakeDeviceProfileSource implements DeviceProfileSource {
  FakeDeviceProfileSource(this.profile);
  DeviceProfile? profile;

  @override
  Future<DeviceProfile?> read() async => profile;
}

class FakeLlmEngine implements LlmEngine {
  bool loadedNow = false;
  String? path;
  String? failWith;
  int unloads = 0;
  final List<String> loads = [];

  /// What complete() returns, and an optional gate to hold it back.
  String answer = '{"amount":250}';
  bool failComplete = false;
  Completer<void>? completeGate;
  final List<LlmRequest> requests = [];

  /// Answers handed out one by one before falling back to [answer].
  final List<String> answers = [];

  @override
  bool get isLoaded => loadedNow;

  @override
  Future<void> load(String path) async {
    if (failWith != null) throw LlmEngineException(failWith!);
    loadedNow = true;
    this.path = path;
    loads.add(path);
  }

  @override
  Future<String> complete(LlmRequest request) async {
    requests.add(request);
    if (completeGate != null) await completeGate!.future;
    if (failComplete) throw const LlmEngineException('boom');
    return answers.isNotEmpty ? answers.removeAt(0) : answer;
  }

  @override
  Future<void> unload() async {
    loadedNow = false;
    unloads++;
  }
}

/// Everything the model screen needs, on in-memory fakes.
class AiModelFakes {
  AiModelFakes({DeviceProfile? device})
    : catalog = ModelCatalog.parse(
        File('assets/models/model_catalog.json').readAsStringSync(),
      ) {
    store = FakeModelStore();
    downloader = FakeModelDownloader(store);
    deviceSource = FakeDeviceProfileSource(
      device ??
          const DeviceProfile(
            totalRamBytes: 6000 * 1024 * 1024,
            freeStorageBytes: 20000 * 1024 * 1024,
          ),
    );
    engine = FakeLlmEngine();
  }

  final ModelCatalog catalog;
  late final FakeModelStore store;
  late final FakeModelDownloader downloader;
  late final FakeDeviceProfileSource deviceSource;
  late final FakeLlmEngine engine;
}
