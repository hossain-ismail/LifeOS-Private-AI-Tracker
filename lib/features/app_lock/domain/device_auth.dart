/// Asks the phone to confirm it is the owner, with the phone's own screen
/// lock (PIN, pattern, password or fingerprint). This is what lets a user who
/// forgot the app PIN set a new one.
abstract class DeviceAuth {
  /// True when the phone has a screen lock this can use.
  Future<bool> isAvailable();

  /// Shows the phone's own prompt. True only when the owner confirmed.
  Future<bool> authenticate(String reason);
}
