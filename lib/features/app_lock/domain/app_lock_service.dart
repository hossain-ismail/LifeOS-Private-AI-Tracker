import '../../../core/security/secure_key_store.dart';
import 'pin_hasher.dart';

/// What happened when a PIN was tried.
enum PinCheck { ok, wrong, lockedOut }

class PinResult {
  const PinResult(this.check, {this.attemptsLeft = 0, this.lockedFor});

  final PinCheck check;

  /// Tries left before a waiting time starts (only after a wrong PIN).
  final int attemptsLeft;

  /// How long to wait (only when locked out).
  final Duration? lockedFor;
}

class PinException implements Exception {
  const PinException(this.message);
  final String message;
  @override
  String toString() => 'PinException: $message';
}

/// The app PIN: keeps it safely, checks it, and slows down guessing.
///
/// Nothing here knows about screens. The PIN is stored only as a salted hash,
/// in the Keystore-backed [SecureKeyStore].
class AppLockService {
  AppLockService({
    required SecureKeyStore store,
    DateTime Function()? now,
    String Function()? newSalt,
  }) : _store = store,
       _now = now ?? DateTime.now,
       _newSalt = newSalt ?? PinHasher.newSalt;

  static const int pinLength = 4;

  /// Wrong tries allowed before the waiting starts.
  static const int freeTries = 5;
  static const Duration firstWait = Duration(seconds: 30);
  static const Duration longestWait = Duration(minutes: 15);

  static const String _hashKey = 'applock.hash';
  static const String _saltKey = 'applock.salt';
  static const String _failedKey = 'applock.failed';
  static const String _untilKey = 'applock.until';

  final SecureKeyStore _store;
  final DateTime Function() _now;
  final String Function() _newSalt;

  static bool isValidPin(String pin) =>
      pin.length == pinLength && RegExp(r'^[0-9]+$').hasMatch(pin);

  Future<bool> isEnabled() async => (await _store.read(_hashKey)) != null;

  /// Sets (or changes) the PIN and clears any wrong tries.
  Future<void> setPin(String pin) async {
    if (!isValidPin(pin)) throw const PinException('PIN must be 4 digits');
    final salt = _newSalt();
    await _store.write(_saltKey, salt);
    await _store.write(_hashKey, PinHasher.hash(pin, salt));
    await _clearTries();
  }

  /// Turns the lock off and forgets the PIN.
  Future<void> disable() async {
    await _store.delete(_hashKey);
    await _store.delete(_saltKey);
    await _clearTries();
  }

  /// How long the user still has to wait, or null.
  Future<Duration?> waitLeft() async {
    final raw = await _store.read(_untilKey);
    final until = raw == null ? null : int.tryParse(raw);
    if (until == null) return null;
    final left = DateTime.fromMillisecondsSinceEpoch(until).difference(_now());
    return left > Duration.zero ? left : null;
  }

  Future<PinResult> verify(String pin) async {
    final wait = await waitLeft();
    if (wait != null) return PinResult(PinCheck.lockedOut, lockedFor: wait);

    final hash = await _store.read(_hashKey);
    final salt = await _store.read(_saltKey);
    if (hash == null || salt == null) return const PinResult(PinCheck.ok);

    if (isValidPin(pin) && PinHasher.matches(pin, salt, hash)) {
      await _clearTries();
      return const PinResult(PinCheck.ok);
    }

    final failed = (int.tryParse(await _store.read(_failedKey) ?? '') ?? 0) + 1;
    await _store.write(_failedKey, '$failed');
    if (failed >= freeTries) {
      final wait = _waitFor(failed);
      await _store.write(
        _untilKey,
        '${_now().add(wait).millisecondsSinceEpoch}',
      );
      return PinResult(PinCheck.lockedOut, lockedFor: wait);
    }
    return PinResult(PinCheck.wrong, attemptsLeft: freeTries - failed);
  }

  /// The wait doubles with every further wrong try: 30 s, 60 s, 2 min...
  /// and never passes 15 minutes.
  static Duration _waitFor(int failed) {
    var wait = firstWait;
    for (var i = freeTries; i < failed; i++) {
      wait *= 2;
      if (wait >= longestWait) return longestWait;
    }
    return wait;
  }

  Future<void> _clearTries() async {
    await _store.delete(_failedKey);
    await _store.delete(_untilKey);
  }
}
