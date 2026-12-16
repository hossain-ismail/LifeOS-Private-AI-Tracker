import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../domain/speech_engine.dart';

/// The phone's own recognizer, asked to work on the phone only
/// (`onDevice: true`): no audio is sent to any server by LifeOS, and if the
/// phone cannot recognize offline in that language the user is told so.
class PlatformSpeechEngine implements SpeechEngine {
  PlatformSpeechEngine([SpeechToText? speech])
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _ready = false;
  void Function(VoiceProblem)? _onProblem;
  void Function()? _onStopped;

  @override
  Future<VoiceProblem?> prepare() async {
    if (_ready) return null;
    final ok = await _speech.initialize(
      onError: _error,
      onStatus: _status,
      options: [SpeechToText.androidNoBluetooth],
    );
    if (ok) {
      _ready = true;
      return null;
    }
    return await _speech.hasPermission
        ? VoiceProblem.unavailable
        : VoiceProblem.noPermission;
  }

  void _error(SpeechRecognitionError e) =>
      _onProblem?.call(VoiceProblems.fromError(e.errorMsg));

  void _status(String status) {
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      _onStopped?.call();
    }
  }

  @override
  Future<List<String>> locales() async => [
    for (final l in await _speech.locales()) l.localeId,
  ];

  @override
  Future<void> start({
    required String localeId,
    required void Function(String text) onText,
    required void Function(VoiceProblem problem) onProblem,
    required void Function() onStopped,
  }) async {
    _onProblem = onProblem;
    _onStopped = onStopped;
    await _speech.listen(
      onResult: (r) => onText(r.recognizedWords),
      localeId: localeId,
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 4),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        onDevice: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  @override
  Future<void> stop() => _speech.stop();
}
