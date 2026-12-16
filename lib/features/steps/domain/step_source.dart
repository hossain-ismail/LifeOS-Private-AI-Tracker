/// The phone's step sensor.
abstract class StepSource {
  /// Whether the app may read it now, without asking.
  Future<bool> granted();

  /// Asks the user. False when refused.
  Future<bool> request();

  /// Steps since the phone restarted, each time the sensor speaks. Errors
  /// when the phone has no step sensor.
  Stream<int> counts();
}
