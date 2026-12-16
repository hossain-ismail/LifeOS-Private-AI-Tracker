import 'package:lifeos/features/ai/voice/domain/speech_engine.dart';

/// A scripted recognizer.
class FakeSpeechEngine implements SpeechEngine {
  VoiceProblem? prepareResult;
  List<String> available = ['en_US', 'bn_BD'];
  bool throwOnStart = false;
  int prepareCalls = 0;
  int stopCalls = 0;
  String? startedLocale;

  void Function(String)? _onText;
  void Function(VoiceProblem)? _onProblem;
  void Function()? _onStopped;

  @override
  Future<VoiceProblem?> prepare() async {
    prepareCalls++;
    return prepareResult;
  }

  @override
  Future<List<String>> locales() async => available;

  @override
  Future<void> start({
    required String localeId,
    required void Function(String text) onText,
    required void Function(VoiceProblem problem) onProblem,
    required void Function() onStopped,
  }) async {
    if (throwOnStart) throw StateError('boom');
    startedLocale = localeId;
    _onText = onText;
    _onProblem = onProblem;
    _onStopped = onStopped;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _onStopped?.call();
  }

  // ---- what the test makes the "user" do ----
  void hear(String text) => _onText!(text);
  void problem(VoiceProblem p) => _onProblem!(p);
  void finish() => _onStopped!();
}
