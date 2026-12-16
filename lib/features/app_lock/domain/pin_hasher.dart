import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Turns a PIN into something that can be kept: never the PIN itself.
///
/// The PIN is mixed with a random salt and hashed many times. The result is
/// kept in the Android Keystore store, so it is protected twice. A 4 digit
/// PIN has only 10,000 possibilities, so the hash alone could not stop
/// someone who had the phone's storage; the Keystore and the lock-out after
/// wrong tries are what protect it.
class PinHasher {
  const PinHasher._();

  static const int rounds = 20000;

  /// A new random salt, as text.
  static String newSalt([Random? random]) {
    final r = random ?? Random.secure();
    return base64Url.encode([for (var i = 0; i < 16; i++) r.nextInt(256)]);
  }

  static String hash(String pin, String salt) {
    List<int> bytes = utf8.encode('$salt:$pin');
    for (var i = 0; i < rounds; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64Url.encode(bytes);
  }

  /// Compares in the same time whatever the PINs are, so the time taken says
  /// nothing about how many digits were right.
  static bool matches(String pin, String salt, String expected) {
    final a = utf8.encode(hash(pin, salt));
    final b = utf8.encode(expected);
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
