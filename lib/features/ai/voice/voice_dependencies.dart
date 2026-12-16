import 'package:get/get.dart';

import 'data/platform_speech_engine.dart';
import 'domain/speech_engine.dart';

/// The phone's speech recognizer, made only when first used. Safe to call
/// again.
void registerVoiceDependencies() {
  if (Get.isRegistered<SpeechEngine>()) return;
  Get.put<SpeechEngine>(PlatformSpeechEngine(), permanent: true);
}
