/// Why voice input could not start or stopped without text.
enum VoiceProblem {
  /// The microphone permission is off.
  noPermission,

  /// The phone has no speech recognizer at all.
  unavailable,

  /// The recognizer has no offline speech for the chosen language. LifeOS
  /// never falls back to an online recognizer, so the user must install it.
  languageMissing,

  /// Nothing was heard.
  noSpeech,

  /// Anything else.
  failed,
}

/// Turns speech into text, on the phone. The real one wraps the phone's own
/// recognizer; tests use a fake.
abstract class SpeechEngine {
  /// Asks for the microphone permission if needed and checks that a
  /// recognizer exists. Null when ready to listen.
  Future<VoiceProblem?> prepare();

  /// The language ids the recognizer knows, like `bn_BD` or `en_US`.
  Future<List<String>> locales();

  /// Starts listening. [onText] gets the whole text heard so far (not just
  /// the new part) each time it changes. [onProblem] says why nothing came of
  /// it. [onStopped] is called when listening ends, however it ends.
  Future<void> start({
    required String localeId,
    required void Function(String text) onText,
    required void Function(VoiceProblem problem) onProblem,
    required void Function() onStopped,
  });

  /// Stops listening; text already heard is kept.
  Future<void> stop();
}

/// Maps the recognizer's error codes to [VoiceProblem].
class VoiceProblems {
  const VoiceProblems._();

  static VoiceProblem fromError(String code) {
    switch (code) {
      case 'error_permission':
        return VoiceProblem.noPermission;
      case 'error_language_not_supported':
      case 'error_language_unavailable':
        return VoiceProblem.languageMissing;
      case 'error_no_match':
      case 'error_speech_timeout':
        return VoiceProblem.noSpeech;
      case 'error_recognizer_unavailable':
      case 'error_server_disconnected':
        return VoiceProblem.unavailable;
      default:
        return VoiceProblem.failed;
    }
  }
}

/// Which language id to listen in.
class VoiceLocale {
  const VoiceLocale._();

  /// The best of [available] for [languageCode] (`bn` or `en`), or null when
  /// the recognizer has none. Prefers the country the language is most used
  /// in for LifeOS's users; accepts `_` or `-` between language and country.
  static String? pick(List<String> available, String languageCode) {
    final preferred = switch (languageCode) {
      'bn' => ['bn_BD', 'bn_IN'],
      'en' => ['en_US', 'en_GB', 'en_IN', 'en_BD'],
      _ => const <String>[],
    };
    String norm(String s) => s.replaceAll('-', '_');
    final byNorm = {for (final a in available) norm(a): a};
    for (final p in preferred) {
      if (byNorm.containsKey(p)) return byNorm[p];
    }
    for (final entry in byNorm.entries) {
      if (entry.key == languageCode ||
          entry.key.startsWith('${languageCode}_')) {
        return entry.value;
      }
    }
    return null;
  }
}

/// How spoken text joins what is already in the box.
class VoiceText {
  const VoiceText._();

  /// [before] (what was typed when listening started) followed by [spoken].
  /// One space between them, none when either is empty.
  static String join(String before, String spoken) {
    final s = spoken.trim();
    if (s.isEmpty) return before;
    final b = before.trimRight();
    if (b.isEmpty) return s;
    return '$b $s';
  }
}
