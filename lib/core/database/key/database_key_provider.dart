/// Supplies the encryption key for the local database.
///
/// The app uses `KeystoreKeyProvider`, which keeps the key in the Android
/// Keystore. Tests use their own.
abstract class DatabaseKeyProvider {
  /// A 64-character hex string (a 32-byte raw key).
  Future<String> readKey();
}
