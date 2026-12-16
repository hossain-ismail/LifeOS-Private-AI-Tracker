import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/translations/strings.dart';
import '../../../../core/layout/scale.dart';
import '../../../../shared/widgets/segmented_choice.dart';
import '../domain/speech_engine.dart';
import 'voice_controller.dart';

/// The microphone button and the spoken-language switch under a text box.
/// What is heard is typed into [text]; the user reads it and sends it.
class VoiceBar extends StatefulWidget {
  const VoiceBar({super.key, required this.text});

  final TextEditingController text;

  @override
  State<VoiceBar> createState() => _VoiceBarState();
}

class _VoiceBarState extends State<VoiceBar> with WidgetsBindingObserver {
  final VoiceController _c = Get.find<VoiceController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.stop();
    super.dispose();
  }

  /// Never listen while the app is out of sight.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _c.stop();
  }

  void _put(String text) {
    widget.text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _tap() async {
    if (!_c.isListening && await _c.needsExplanation()) {
      if (!mounted) return;
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          title: Text(Strings.voiceExplainTitle.text),
          content: Text(Strings.voiceExplainBody.text),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: Text(Strings.voiceExplainNotNow.text),
            ),
            FilledButton(
              onPressed: () => Navigator.of(c).pop(true),
              child: Text(Strings.voiceExplainContinue.text),
            ),
          ],
        ),
      );
      if (yes != true) return;
      await _c.markExplained();
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    await _c.toggle(currentText: widget.text.text, onText: _put);
  }

  String _problemText(VoiceProblem p) => switch (p) {
    VoiceProblem.noPermission => Strings.voiceErrPermission.text,
    VoiceProblem.unavailable => Strings.voiceErrUnavailable.text,
    VoiceProblem.languageMissing => Strings.voiceErrLanguage.withParams({
      'language': _c.language.value == 'bn'
          ? Strings.voiceLangBn.text
          : Strings.voiceLangEn.text,
    }),
    VoiceProblem.noSpeech => Strings.voiceErrNoSpeech.text,
    VoiceProblem.failed => Strings.voiceErrFailed.text,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final listening = _c.isListening;
      final problem = _c.problem.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: listening
                    ? Strings.voiceStop.text
                    : Strings.voiceMic.text,
                excludeSemantics: true,
                child: IconButton.filled(
                  constraints: BoxConstraints(
                    minWidth: tapSize(),
                    minHeight: tapSize(),
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: listening
                        ? scheme.error
                        : scheme.primaryContainer,
                    foregroundColor: listening
                        ? scheme.onError
                        : scheme.onPrimaryContainer,
                  ),
                  onPressed: _c.state.value == VoiceState.starting
                      ? null
                      : _tap,
                  icon: Icon(listening ? Icons.stop : Icons.mic, size: 22.w),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Semantics(
                  label: Strings.voiceSpokenLanguage.text,
                  child: SegmentedChoice<String>(
                    selected: _c.language.value,
                    onChanged: _c.setLanguage,
                    options: [
                      ('bn', Strings.voiceLangBn.text),
                      ('en', Strings.voiceLangEn.text),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (listening || problem != null)
            Padding(
              padding: EdgeInsets.only(top: 8.w),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  problem != null
                      ? _problemText(problem)
                      : Strings.voiceListening.text,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    height: 1.4,
                    color: problem == null ? scheme.primary : scheme.error,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
