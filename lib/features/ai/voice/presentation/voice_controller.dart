import 'package:get/get.dart';

import '../../../settings/domain/settings_repository.dart';
import '../domain/speech_engine.dart';

enum VoiceState { idle, starting, listening }

/// Voice input for the chat box: tap to listen, the words appear in the box,
/// the user reads them and presses Add. Nothing is ever sent or saved by
/// speaking alone.
class VoiceController extends GetxController {
  VoiceController({
    required SpeechEngine engine,
    required SettingsRepository settings,
    required String initialLanguage,
  }) : _engine = engine,
       _settings = settings,
       language = (initialLanguage == 'bn' ? 'bn' : 'en').obs;

  static const explainedKey = 'voice_explained';

  final SpeechEngine _engine;
  final SettingsRepository _settings;

  final Rx<VoiceState> state = VoiceState.idle.obs;
  final Rxn<VoiceProblem> problem = Rxn<VoiceProblem>();

  /// The language being spoken: `bn` or `en`.
  final RxString language;

  bool get isListening => state.value == VoiceState.listening;
  bool get isBusy => state.value != VoiceState.idle;

  /// True until the user has read why the microphone is needed.
  Future<bool> needsExplanation() async =>
      await _settings.get(explainedKey) != 'yes';

  Future<void> markExplained() => _settings.set(explainedKey, 'yes');

  void setLanguage(String code) {
    if (isBusy) return;
    language.value = code == 'bn' ? 'bn' : 'en';
    problem.value = null;
  }

  void clearProblem() => problem.value = null;

  /// Starts listening, or stops if already listening. [currentText] is what is
  /// in the box now; [onText] receives the box's whole new text each time
  /// more is heard.
  Future<void> toggle({
    required String currentText,
    required void Function(String text) onText,
  }) async {
    if (state.value == VoiceState.starting) return;
    if (isListening) {
      await _engine.stop();
      state.value = VoiceState.idle;
      return;
    }
    problem.value = null;
    state.value = VoiceState.starting;
    try {
      final failure = await _engine.prepare();
      if (failure != null) {
        problem.value = failure;
        state.value = VoiceState.idle;
        return;
      }
      final localeId = VoiceLocale.pick(
        await _engine.locales(),
        language.value,
      );
      if (localeId == null) {
        problem.value = VoiceProblem.languageMissing;
        state.value = VoiceState.idle;
        return;
      }
      var heard = false;
      state.value = VoiceState.listening;
      await _engine.start(
        localeId: localeId,
        onText: (spoken) {
          if (spoken.trim().isNotEmpty) heard = true;
          onText(VoiceText.join(currentText, spoken));
        },
        onProblem: (p) {
          // "Nothing heard" after some words were heard is just the end.
          if (p == VoiceProblem.noSpeech && heard) return;
          problem.value = p;
        },
        onStopped: () => state.value = VoiceState.idle,
      );
    } catch (_) {
      problem.value = VoiceProblem.failed;
      state.value = VoiceState.idle;
    }
  }

  /// Stops listening (leaving the screen, the app going to the background).
  Future<void> stop() async {
    if (!isListening) return;
    try {
      await _engine.stop();
    } finally {
      state.value = VoiceState.idle;
    }
  }

  @override
  void onClose() {
    stop();
    super.onClose();
  }
}
