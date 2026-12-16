import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/device/device_profile.dart';
import '../../../../core/device/device_profile_source.dart';
import '../../../settings/domain/settings_repository.dart';
import '../domain/llm_engine.dart';
import '../domain/model_advisor.dart';
import '../domain/model_catalog.dart';
import '../domain/model_download.dart';
import '../domain/model_item.dart';
import '../domain/model_self_test.dart';
import '../domain/model_store.dart';

/// Drives the model screen: shows every model with what this phone can do,
/// downloads (one at a time), pauses, deletes, and picks the model to use.
class ModelManagerController extends GetxController {
  ModelManagerController({
    required this.catalog,
    required this.store,
    required this.downloader,
    required this.deviceSource,
    required this.engine,
    required this.settings,
    this.advisor = const ModelAdvisor(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Saved choice: the id of the model the user wants to use.
  static const String selectedKey = 'ai_selected_model_id';

  final ModelCatalog catalog;
  final ModelStore store;
  final ModelDownloader downloader;
  final DeviceProfileSource deviceSource;
  final LlmEngine engine;
  final SettingsRepository settings;
  final ModelAdvisor advisor;
  final DateTime Function() _now;

  final RxList<ModelItem> items = <ModelItem>[].obs;
  final Rxn<DeviceProfile> device = Rxn<DeviceProfile>();
  final RxBool loaded = false.obs;

  /// Set when the selected model could not be loaded.
  final RxnString loadError = RxnString();
  final RxBool ready = false.obs;

  /// The last self-test of the loaded model, and whether one is running.
  final Rxn<ModelTestResult> testResult = Rxn<ModelTestResult>();
  final RxBool testing = false.obs;

  final Map<String, CancelToken> _tokens = {};
  final Map<String, Future<void>> _running = {};
  final Map<String, DownloadFailure> _failures = {};
  String? _selectedId;

  @override
  void onInit() {
    super.onInit();
    unawaited(reload());
  }

  Future<void> reload() async {
    loaded.value = engine.isLoaded;
    final saved = await settings.get(selectedKey);
    _selectedId = (saved == null || saved.isEmpty) ? null : saved;
    device.value = await deviceSource.read();
    final installedIds = <String>{};
    final next = <ModelItem>[];
    for (final m in catalog.models) {
      final installed = await store.isInstalled(m);
      if (installed) installedIds.add(m.id);
      final partial = await store.partialBytes(m);
      final current = _item(m.id);
      // Keep the live state of a download that is running right now.
      if (current != null && current.isBusy) {
        next.add(current);
        continue;
      }
      final failure = installed ? null : _failures[m.id];
      next.add(
        ModelItem(
          entry: m,
          failure: failure,
          status: failure != null
              ? ModelItemStatus.failed
              : ModelItem.startStatus(
                  installed: installed,
                  partialBytes: partial,
                ),
          progress: installed ? 1 : partial / m.sizeBytes,
          isSelected: m.id == _selectedId && installed,
        ),
      );
    }
    final profile = device.value;
    final recommended = profile == null
        ? null
        : advisor.recommend(catalog, profile, installedIds: installedIds);
    // One replacement, so listeners never see an empty list in between.
    items.value = [
      for (final it in next)
        it.copyWith(
          isRecommended: it.entry.id == recommended?.id,
          fit: profile == null || it.isReady
              ? null
              : advisor.assess(
                  it.entry,
                  profile,
                  alreadyDownloadedBytes: (it.progress * it.entry.sizeBytes)
                      .round(),
                ),
          clearFit: profile == null || it.isReady,
        ),
    ];
    ready.value = true;
  }

  ModelItem? _item(String id) {
    for (final it in items) {
      if (it.entry.id == id) return it;
    }
    return null;
  }

  void _update(String id, ModelItem Function(ModelItem) change) {
    final i = items.indexWhere((e) => e.entry.id == id);
    if (i >= 0) items[i] = change(items[i]);
  }

  bool get anyBusy => items.any((i) => i.isBusy);

  /// Starts or resumes a download. Only one model downloads at a time.
  Future<void> download(String id) {
    final item = _item(id);
    if (item == null || item.isReady || anyBusy) return Future.value();
    final run = _download(item);
    _running[id] = run;
    return run.whenComplete(() => _running.remove(id));
  }

  Future<void> _download(ModelItem item) async {
    final id = item.entry.id;
    final profile = device.value;
    if (profile != null) {
      final partial = await store.partialBytes(item.entry);
      final fit = advisor.assess(
        item.entry,
        profile,
        alreadyDownloadedBytes: partial,
      );
      if (!fit.fits) {
        _update(id, (i) => i.copyWith(fit: fit));
        return;
      }
    }
    final token = CancelToken();
    _tokens[id] = token;
    _failures.remove(id);
    _update(
      id,
      (i) =>
          i.copyWith(status: ModelItemStatus.downloading, clearFailure: true),
    );
    try {
      final path = await downloader.download(
        item.entry,
        cancel: token,
        onProgress: (p) => _update(id, (i) => i.copyWith(progress: p.fraction)),
        onVerifying: () =>
            _update(id, (i) => i.copyWith(status: ModelItemStatus.verifying)),
      );
      if (path == null) {
        final partial = await store.partialBytes(item.entry);
        _update(
          id,
          (i) => i.copyWith(
            status: partial > 0
                ? ModelItemStatus.paused
                : ModelItemStatus.notDownloaded,
            progress: partial / item.entry.sizeBytes,
          ),
        );
      } else {
        _update(
          id,
          (i) => i.copyWith(
            status: ModelItemStatus.ready,
            progress: 1,
            clearFit: true,
          ),
        );
      }
    } on DownloadException catch (e) {
      _failures[id] = e.failure;
      final partial = await store.partialBytes(item.entry);
      _update(
        id,
        (i) => i.copyWith(
          status: ModelItemStatus.failed,
          failure: e.failure,
          progress: partial / item.entry.sizeBytes,
        ),
      );
    } finally {
      _tokens.remove(id);
    }
    await reload();
  }

  /// Stops a running download; the partial file is kept.
  void pause(String id) => _tokens[id]?.cancel();

  /// Removes a model from the phone (stopping its download first).
  Future<void> delete(String id) async {
    final item = _item(id);
    if (item == null) return;
    _tokens[id]?.cancel();
    await _running[id];
    if (_selectedId == id) {
      testResult.value = null;
      if (engine.isLoaded) await engine.unload();
      loaded.value = false;
      _selectedId = null;
      await settings.set(selectedKey, '');
    }
    _failures.remove(id);
    await store.delete(item.entry);
    await reload();
  }

  /// Chooses [id] as the model to use and loads it now.
  Future<void> select(String id) async {
    final item = _item(id);
    if (item == null || !item.isReady) return;
    loadError.value = null;
    testResult.value = null;
    final path = await store.pathOf(item.entry);
    if (path == null) {
      await reload();
      return;
    }
    try {
      if (engine.isLoaded) await engine.unload();
      loaded.value = false;
      await engine.load(path);
      loaded.value = true;
      _selectedId = id;
      await settings.set(selectedKey, id);
    } on LlmEngineException catch (e) {
      loadError.value = e.message;
    }
    await reload();
  }

  /// Stops using the model and frees its memory.
  Future<void> unselect() async {
    testResult.value = null;
    if (engine.isLoaded) await engine.unload();
    loaded.value = false;
    _selectedId = null;
    await settings.set(selectedKey, '');
    await reload();
  }

  /// Asks the loaded model a small fixed question and times the answer.
  Future<void> runSelfTest() async {
    if (testing.value || !engine.isLoaded) return;
    testing.value = true;
    testResult.value = null;
    final start = _now();
    ModelTestOutcome outcome;
    try {
      final answer = await engine.complete(ModelSelfTest.request);
      outcome = ModelSelfTest.judge(answer);
    } on LlmEngineException {
      outcome = ModelTestOutcome.failed;
    }
    testResult.value = ModelTestResult(outcome, _now().difference(start));
    testing.value = false;
  }
}
