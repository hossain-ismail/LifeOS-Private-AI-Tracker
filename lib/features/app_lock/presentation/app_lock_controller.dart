import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../domain/app_lock_service.dart';
import '../domain/device_auth.dart';

/// Keeps the app lock: whether it is on, when to lock again, and the checks
/// the lock screens ask for. Screens hold no rules of their own.
class AppLockController extends GetxController with WidgetsBindingObserver {
  AppLockController({
    required AppLockService service,
    required DeviceAuth deviceAuth,
    DateTime Function()? now,
  }) : _service = service,
       _deviceAuth = deviceAuth,
       _now = now ?? DateTime.now;

  /// How long the app may be out of sight before it asks for the PIN again.
  static const Duration lockAfter = Duration(seconds: 30);

  /// How long the phone's file window may stay open before the PIN is asked.
  static const Duration fileWindowAllowance = Duration(minutes: 5);

  /// Until when a return to the app counts as coming back from that window.
  DateTime? _fileWindowUntil;

  final AppLockService _service;
  final DeviceAuth _deviceAuth;
  final DateTime Function() _now;

  final RxBool enabled = false.obs;
  DateTime? _leftAt;

  /// Reads whether the lock is on. Call before the first screen.
  Future<void> load() async {
    enabled.value = await _service.isEnabled();
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // "inactive" also happens for the permission dialog and the phone's own
    // lock prompt, so only a real trip to the background counts.
    if (state == AppLifecycleState.paused) {
      _leftAt = _now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left != null && shouldLockAfter(_now().difference(left))) lockNow();
    }
  }

  /// True when the app was away long enough, and the lock is on.
  bool shouldLockAfter(Duration away) {
    final until = _fileWindowUntil;
    if (until != null && !_now().isAfter(until)) return false;
    return enabled.value && away >= lockAfter;
  }

  /// Runs [action], which opens a system window the user asked for.
  Future<T> whileChoosingFile<T>(Future<T> Function() action) async {
    final latest = _now().add(fileWindowAllowance);
    _fileWindowUntil = latest;
    try {
      return await action();
    } finally {
      // The app may only be told it resumed a moment after the answer.
      final soon = _now().add(const Duration(seconds: 2));
      _fileWindowUntil = soon.isBefore(latest) ? soon : latest;
    }
  }

  /// Puts the lock screen on top of whatever is open.
  void lockNow() {
    if (!enabled.value || Get.currentRoute == AppRoutes.lock) return;
    Get.toNamed<void>(AppRoutes.lock, arguments: {'resume': true});
  }

  Future<PinResult> check(String pin) => _service.verify(pin);

  Future<Duration?> waitLeft() => _service.waitLeft();

  /// Sets or changes the PIN, and turns the lock on.
  Future<void> setPin(String pin) async {
    await _service.setPin(pin);
    enabled.value = true;
  }

  Future<void> turnOff() async {
    await _service.disable();
    enabled.value = false;
  }

  Future<bool> phoneHasLock() => _deviceAuth.isAvailable();

  /// The phone's own prompt: the master way to reset a forgotten PIN.
  Future<bool> confirmOwner(String reason) => _deviceAuth.authenticate(reason);
}
