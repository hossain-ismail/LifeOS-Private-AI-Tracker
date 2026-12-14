import 'dart:math';

/// A random 64-character hex key for a test. A new one every time, so no
/// key is written anywhere in the project.
String randomTestKey() {
  final random = Random.secure();
  return List.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
