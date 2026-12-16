import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../domain/app_lock_service.dart';
import 'app_lock_controller.dart';
import 'pin_pad.dart';

/// What the person is asked to type.
enum PinStep { current, choose, confirm }

/// One run of asking for PINs: the title, the dots and pad, the messages for
/// a wrong PIN, and the wait after too many wrong tries. The screens around
/// it (the lock screen and the settings flows) decide what happens at the end.
class PinFlow extends StatefulWidget {
  const PinFlow({
    super.key,
    required this.steps,
    required this.onDone,
    this.allowForgot = false,
    this.currentTitle,
  });

  /// In order. `current` asks for the existing PIN; `choose` then `confirm`
  /// ask for a new one twice.
  final List<PinStep> steps;

  /// Called at the end. [newPin] is the confirmed new PIN, or null when only
  /// the current PIN was asked.
  final Future<void> Function(String? newPin) onDone;

  /// Shows "Forgot PIN?", which uses the phone's own screen lock to start
  /// again with a new PIN.
  final bool allowForgot;

  /// Replaces "Enter your PIN to unlock" for the `current` step.
  final String? currentTitle;

  @override
  State<PinFlow> createState() => _PinFlowState();
}

class _PinFlowState extends State<PinFlow> {
  final AppLockController _c = Get.find<AppLockController>();
  late List<PinStep> _steps = widget.steps;
  int _index = 0;
  String _entered = '';
  String? _first;
  String? _message;
  bool _error = false;
  bool _busy = false;
  Duration? _wait;
  Timer? _ticker;

  PinStep get _step => _steps[_index];

  @override
  void initState() {
    super.initState();
    _refreshWait();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _refreshWait() async {
    final left = await _c.waitLeft();
    if (!mounted) return;
    _setWait(left);
  }

  void _setWait(Duration? left) {
    _ticker?.cancel();
    setState(() => _wait = left);
    if (left == null) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final next = (_wait ?? Duration.zero) - const Duration(seconds: 1);
      if (!mounted) return;
      if (next <= Duration.zero) {
        _ticker?.cancel();
        setState(() {
          _wait = null;
          _message = null;
        });
      } else {
        setState(() => _wait = next);
      }
    });
  }

  void _digit(String d) {
    if (_busy || _wait != null) return;
    setState(() {
      _entered += d;
      _error = false;
    });
    if (_entered.length == AppLockService.pinLength) _complete();
  }

  void _delete() {
    if (_busy || _entered.isEmpty) return;
    setState(() => _entered = _entered.substring(0, _entered.length - 1));
  }

  Future<void> _complete() async {
    final pin = _entered;
    _busy = true;
    try {
      switch (_step) {
        case PinStep.current:
          final r = await _c.check(pin);
          if (!mounted) return;
          switch (r.check) {
            case PinCheck.ok:
              if (_index + 1 < _steps.length) {
                _next();
              } else {
                await widget.onDone(null);
              }
            case PinCheck.wrong:
              setState(() {
                _entered = '';
                _error = true;
                _message = Strings.lockWrongPin.withParams({
                  'left': NumberText.digits(
                    '${r.attemptsLeft}',
                    currentLanguage(),
                  ),
                });
              });
            case PinCheck.lockedOut:
              setState(() {
                _entered = '';
                _error = true;
              });
              _setWait(r.lockedFor);
          }
        case PinStep.choose:
          _first = pin;
          _next();
        case PinStep.confirm:
          if (pin == _first) {
            await widget.onDone(pin);
          } else {
            setState(() {
              _entered = '';
              _first = null;
              _index = _steps.indexOf(PinStep.choose);
              _error = true;
              _message = Strings.lockMismatch.text;
            });
          }
      }
    } finally {
      _busy = false;
    }
  }

  void _next() {
    setState(() {
      _index++;
      _entered = '';
      _error = false;
      _message = null;
    });
  }

  Future<void> _forgot() async {
    if (_busy) return;
    _busy = true;
    final ok = await _c.confirmOwner(Strings.lockConfirmReason.text);
    _busy = false;
    if (!mounted) return;
    if (ok) {
      // The phone's own lock confirmed it: choose a new PIN, no waiting.
      _ticker?.cancel();
      setState(() {
        _steps = const [PinStep.choose, PinStep.confirm];
        _index = 0;
        _entered = '';
        _first = null;
        _wait = null;
        _error = false;
        _message = null;
      });
    } else {
      setState(() => _message = Strings.lockNotConfirmed.text);
    }
  }

  String get _title => switch (_step) {
    PinStep.current => widget.currentTitle ?? Strings.lockEnterPin.text,
    PinStep.choose => Strings.lockChooseTitle.text,
    PinStep.confirm => Strings.lockConfirmTitle.text,
  };

  String? get _subtitle => switch (_step) {
    PinStep.current => null,
    PinStep.choose => Strings.lockChooseSub.text,
    PinStep.confirm => Strings.lockConfirmSub.text,
  };

  String _mmss(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return NumberText.digits('$m:$s', currentLanguage());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final wait = _wait;
    final note = wait != null
        ? Strings.lockWait.withParams({'time': _mmss(wait)})
        : _message;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15.sp,
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (_subtitle != null)
          Padding(
            padding: EdgeInsets.only(top: 4.w),
            child: Text(
              _subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5.sp,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        SizedBox(height: 18.w),
        PinPad(
          entered: _entered.length,
          onDigit: _digit,
          onDelete: _delete,
          enabled: wait == null && !_busy,
          error: _error,
        ),
        SizedBox(height: 14.w),
        // Always reserve the line, so the pad does not jump.
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: 36.w),
          child: Semantics(
            liveRegion: true,
            child: Text(
              note ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600,
                color: scheme.error,
              ),
            ),
          ),
        ),
        if (widget.allowForgot && _step == PinStep.current)
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: Size(tapSize(), tapSize()),
              foregroundColor: scheme.primary,
            ),
            onPressed: _forgot,
            child: Text(
              Strings.lockForgot.text,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}
