/// Supplies the encryption key for the local database.
///
/// F01 ships [TemporaryDevKeyProvider]. F03 replaces it with an implementation
/// that keeps the key in the Android Keystore.
abstract class DatabaseKeyProvider {
  /// A 64-character hex string (a 32-byte raw key).
  Future<String> readKey();
}
