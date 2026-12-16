import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import 'app_lock_controller.dart';
import 'pin_flow.dart';

/// What the settings screen wants done with the lock.
enum PinSetupMode { enable, change, disable }

/// Turns the lock on, changes the PIN, or turns the lock off. Closes itself
/// when done and says so in a short message.
class PinSetupPage extends StatefulWidget {
  const PinSetupPage({super.key});

  @override
  State<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends State<PinSetupPage> {
  final AppLockController _c = Get.find<AppLockController>();
  late final PinSetupMode _mode = _readMode();

  /// Null until we know whether the phone has a screen lock (enabling needs
  /// it, so a forgotten PIN can be reset).
  bool? _phoneHasLock;

  PinSetupMode _readMode() {
    final args = Get.arguments;
    final name = args is Map ? args['mode'] : null;
    return PinSetupMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => PinSetupMode.enable,
    );
  }

  @override
  void initState() {
    super.initState();
    if (_mode == PinSetupMode.enable) {
      _c.phoneHasLock().then((ok) {
        if (mounted) setState(() => _phoneHasLock = ok);
      });
    } else {
      _phoneHasLock = true;
    }
  }

  List<PinStep> get _steps => switch (_mode) {
    PinSetupMode.enable => const [PinStep.choose, PinStep.confirm],
    PinSetupMode.change => const [
      PinStep.current,
      PinStep.choose,
      PinStep.confirm,
    ],
    PinSetupMode.disable => const [PinStep.current],
  };

  Future<void> _done(String? newPin) async {
    final String message;
    if (_mode == PinSetupMode.disable) {
      await _c.turnOff();
      message = Strings.lockIsOff.text;
    } else {
      await _c.setPin(newPin!);
      message = _mode == PinSetupMode.enable
          ? Strings.lockIsOn.text
          : Strings.lockChanged.text;
    }
    // Taken before closing, so the message shows on the page underneath.
    final messenger = ScaffoldMessenger.of(context);
    Get.back<void>();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    final title = _mode == PinSetupMode.change
        ? Strings.settingsChangePin.text
        : Strings.settingsAppLock.text;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            PageHeader(title: title),
            SizedBox(height: 28.w),
            if (_phoneHasLock == null)
              const SizedBox.shrink()
            else if (_phoneHasLock == false)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24.w),
                child: Text(
                  Strings.lockNeedPhoneLock.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.sp,
                    height: 1.45,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Center(
                child: PinFlow(
                  steps: _steps,
                  onDone: _done,
                  currentTitle: _mode == PinSetupMode.disable
                      ? Strings.lockDisableTitle.text
                      : Strings.lockCurrentTitle.text,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
