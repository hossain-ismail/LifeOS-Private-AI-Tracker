import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/device/network_source.dart';
import '../../../settings/domain/settings_repository.dart';
import '../domain/ai_setup_status.dart';
import '../domain/model_item.dart';
import 'model_manager_controller.dart';

/// Gets the AI model onto the phone without the user having to find it:
/// after the first screen it checks the phone, downloads the light model
/// (waiting for Wi-Fi first), and keeps a plain [status] for the screens
/// that want to tell the user where it stands.
class AiSetupController extends GetxController {
  AiSetupController({
    required this.manager,
    required this.settings,
    required this.network,
  });

  /// Saved once a model has been set up, so a model the user deletes later
  /// is not quietly downloaded again.
  static const String doneKey = 'ai_setup_done';

  /// Saved once the user has read the "this phone cannot take it" message.
  static const String noticeKey = 'ai_setup_notice_seen';

  final ModelManagerController manager;
  final SettingsRepository settings;
  final NetworkSource network;

  final Rx<AiSetupStatus> status = const AiSetupStatus(AiSetupKind.checking)
      .obs;

  /// True when the "this phone cannot take it" message should be shown now.
  final RxBool needsNotice = false.obs;

  bool _evaluated = false;
  bool _started = false;
  bool _waitingForWifi = false;
  Worker? _watch;

  @override
  void onInit() {
    super.onInit();
    _watch = ever(manager.items, (_) => _refresh());
  }

  @override
  void onClose() {
    _watch?.dispose();
    super.onClose();
  }

  ModelItem? get _offered {
    final id = manager.catalog.defaultModel?.id;
    for (final it in manager.items) {
      if (it.entry.id == id) return it;
    }
    return null;
  }

  void _refresh() {
    status.value = AiSetupStatus.of(
      evaluated: _evaluated,
      item: _offered,
      anyReady: manager.items.any((i) => i.isReady),
      waitingForWifi: _waitingForWifi,
    );
    final s = status.value;
    if (s.kind == AiSetupKind.unavailable &&
        _evaluated &&
        !_noticeSeen &&
        _startedFresh) {
      needsNotice.value = true;
    }
  }

  bool _noticeSeen = false;
  bool _startedFresh = false;

  /// Looks at the phone and, the first time, starts the download. Safe to
  /// call again; it only does its work once per launch.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await manager.reload();
    _noticeSeen = (await settings.get(noticeKey)) == '1';
    final done = (await settings.get(doneKey)) == '1';
    _startedFresh = !done;
    _evaluated = true;
    _refresh();
    final s = status.value;
    if (s.kind == AiSetupKind.ready) {
      await _markDone();
      await _useInstalled();
      return;
    }
    if (done || s.kind == AiSetupKind.unavailable) return;
    await _attempt(allowMobileData: false);
  }

  Future<void> _markDone() => settings.set(doneKey, '1');

  /// Loads the model the user can already use, if none is loaded yet.
  Future<void> _useInstalled() async {
    if (manager.engine.isLoaded) return;
    for (final it in manager.items) {
      if (it.isReady) {
        await manager.select(it.entry.id);
        return;
      }
    }
  }

  Future<void> _attempt({required bool allowMobileData}) async {
    final item = _offered;
    if (item == null || item.isReady || manager.anyBusy) return;
    if (!allowMobileData) {
      final free = await network.isUnmetered();
      if (free == false) {
        _waitingForWifi = true;
        _refresh();
        return;
      }
    }
    _waitingForWifi = false;
    _refresh();
    await manager.download(item.entry.id);
    if (_offered?.isReady ?? false) {
      await _markDone();
      await manager.select(item.entry.id);
    }
    _refresh();
  }

  /// "Download anyway" on mobile data, or "Try again" after a problem.
  Future<void> downloadNow() => _attempt(allowMobileData: true);

  /// The user has read the message about a phone that cannot take the model.
  Future<void> acknowledgeNotice() async {
    _noticeSeen = true;
    needsNotice.value = false;
    await settings.set(noticeKey, '1');
    await _markDone();
  }
}
