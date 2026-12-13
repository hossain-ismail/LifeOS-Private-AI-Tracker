import 'database_key_provider.dart';

/// TEMPORARY. A hardcoded key that only proves the encrypted pipeline works.
/// It gives no real protection because it is in the source code.
///
/// TODO(F03): replace with a Keystore-backed provider. Do not release the app
/// while this class is still used.
class TemporaryDevKeyProvider implements DatabaseKeyProvider {
  const TemporaryDevKeyProvider();

  @override
  Future<String> readKey() async =>
      '6c6966656f732d64'
      '65762d6b65792d6e'
      '6f742d7365637265'
      '742d313233343536';
}
