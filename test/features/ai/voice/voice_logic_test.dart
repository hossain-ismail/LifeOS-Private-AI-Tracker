import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/features/ai/voice/domain/speech_engine.dart';
import 'package:lifeos/features/ai/voice/presentation/voice_controller.dart';

import '../../finance/fakes.dart';
import 'fakes.dart';

void main() {
  group('VoiceProblems.fromError', () {
    test('known codes', () {
      expect(
        VoiceProblems.fromError('error_permission'),
        VoiceProblem.noPermission,
      );
      expect(
        VoiceProblems.fromError('error_language_not_supported'),
        VoiceProblem.languageMissing,
      );
      expect(
        VoiceProblems.fromError('error_language_unavailable'),
        VoiceProblem.languageMissing,
      );
      expect(VoiceProblems.fromError('error_no_match'), VoiceProblem.noSpeech);
      expect(
        VoiceProblems.fromError('error_speech_timeout'),
        VoiceProblem.noSpeech,
      );
      expect(
        VoiceProblems.fromError('error_recognizer_unavailable'),
        VoiceProblem.unavailable,
      );
      expect(
        VoiceProblems.fromError('error_server_disconnected'),
        VoiceProblem.unavailable,
      );
    });
    test('anything else is a plain failure', () {
      expect(VoiceProblems.fromError('error_network'), VoiceProblem.failed);
      expect(VoiceProblems.fromError(''), VoiceProblem.failed);
    });
  });

  group('VoiceLocale.pick', () {
    test('Bangladesh is preferred over India', () {
      expect(VoiceLocale.pick(['bn_IN', 'bn_BD', 'en_US'], 'bn'), 'bn_BD');
      expect(VoiceLocale.pick(['bn_IN', 'en_US'], 'bn'), 'bn_IN');
    });
    test('English: US, then GB, then any English', () {
      expect(VoiceLocale.pick(['en_GB', 'en_US'], 'en'), 'en_US');
      expect(VoiceLocale.pick(['en_AU', 'en_GB'], 'en'), 'en_GB');
      expect(VoiceLocale.pick(['en_AU', 'bn_BD'], 'en'), 'en_AU');
    });
    test('hyphens are accepted and the original id is returned', () {
      expect(VoiceLocale.pick(['bn-BD'], 'bn'), 'bn-BD');
    });
    test('a bare language id works', () {
      expect(VoiceLocale.pick(['bn'], 'bn'), 'bn');
    });
    test('no match is null, and a longer language code is not mistaken', () {
      expect(VoiceLocale.pick(['en_US'], 'bn'), isNull);
      expect(VoiceLocale.pick(['bng_BD'], 'bn'), isNull);
      expect(VoiceLocale.pick([], 'en'), isNull);
      expect(VoiceLocale.pick(['en_US'], 'fr'), isNull);
    });
  });

  group('VoiceText.join', () {
    test(
      'adds one space',
      () => expect(
        VoiceText.join('lunch 250', 'and rickshaw 80'),
        'lunch 250 and rickshaw 80',
      ),
    );
    test(
      'trailing space in the box is not doubled',
      () => expect(
        VoiceText.join('lunch 250  ', 'rickshaw'),
        'lunch 250 rickshaw',
      ),
    );
    test('empty box', () => expect(VoiceText.join('', 'hello'), 'hello'));
    test('nothing heard keeps the box as it was', () {
      expect(VoiceText.join('lunch ', ''), 'lunch ');
      expect(VoiceText.join('lunch ', '   '), 'lunch ');
    });
    test(
      'spoken text is trimmed',
      () => expect(VoiceText.join('', '  hi  '), 'hi'),
    );
  });

  group('VoiceController', () {
    late FakeSpeechEngine engine;
    late FakeSettingsRepository settings;
    late VoiceController c;
    late List<String> boxes;

    setUp(() {
      engine = FakeSpeechEngine();
      settings = FakeSettingsRepository();
      c = VoiceController(
        engine: engine,
        settings: settings,
        initialLanguage: 'en',
      );
      boxes = [];
    });
    tearDown(Get.reset);

    Future<void> tap([String box = '']) =>
        c.toggle(currentText: box, onText: boxes.add);

    test('listening puts the words in the box after what was typed', () async {
      await tap('lunch 250');
      expect(c.state.value, VoiceState.listening);
      engine.hear('and');
      engine.hear('and rickshaw');
      expect(boxes, ['lunch 250 and', 'lunch 250 and rickshaw']);
    });

    test('it listens in the chosen language', () async {
      await tap();
      expect(engine.startedLocale, 'en_US');
      engine.finish();
      c.setLanguage('bn');
      await tap();
      expect(engine.startedLocale, 'bn_BD');
    });

    test('the language cannot change while listening', () async {
      await tap();
      c.setLanguage('bn');
      expect(c.language.value, 'en');
    });

    test('an unknown initial language falls back to English', () {
      expect(
        VoiceController(
          engine: engine,
          settings: settings,
          initialLanguage: 'fr',
        ).language.value,
        'en',
      );
    });

    test('a second tap stops', () async {
      await tap();
      await tap();
      expect(engine.stopCalls, 1);
      expect(c.state.value, VoiceState.idle);
    });

    test('the engine ending listening returns to idle', () async {
      await tap();
      engine.finish();
      expect(c.state.value, VoiceState.idle);
    });

    test(
      'permission refused: a problem, not listening, nothing started',
      () async {
        engine.prepareResult = VoiceProblem.noPermission;
        await tap();
        expect(c.problem.value, VoiceProblem.noPermission);
        expect(c.state.value, VoiceState.idle);
        expect(engine.startedLocale, isNull);
      },
    );

    test('no offline speech for the language: asked to install, never falls back online', () async {
      engine.available = ['en_US'];
      c.setLanguage('bn');
      await tap();
      expect(c.problem.value, VoiceProblem.languageMissing);
      expect(c.state.value, VoiceState.idle);
      expect(engine.startedLocale, isNull);
    });

    test('a recognizer that throws is a failure', () async {
      engine.throwOnStart = true;
      await tap();
      expect(c.problem.value, VoiceProblem.failed);
      expect(c.state.value, VoiceState.idle);
    });

    test('a new attempt clears the old problem', () async {
      engine.prepareResult = VoiceProblem.unavailable;
      await tap();
      engine.prepareResult = null;
      await tap();
      expect(c.problem.value, isNull);
    });

    test('"nothing heard" is shown when nothing was heard', () async {
      await tap();
      engine.problem(VoiceProblem.noSpeech);
      expect(c.problem.value, VoiceProblem.noSpeech);
    });

    test('"nothing heard" after words were heard is just the end', () async {
      await tap();
      engine.hear('lunch');
      engine.problem(VoiceProblem.noSpeech);
      expect(c.problem.value, isNull);
    });

    test('other problems are shown even after words', () async {
      await tap();
      engine.hear('lunch');
      engine.problem(VoiceProblem.failed);
      expect(c.problem.value, VoiceProblem.failed);
    });

    test(
      'stop() does nothing when not listening, and stops when listening',
      () async {
        await c.stop();
        expect(engine.stopCalls, 0);
        await tap();
        await c.stop();
        expect(engine.stopCalls, 1);
        expect(c.state.value, VoiceState.idle);
      },
    );

    test('the explanation is needed once', () async {
      expect(await c.needsExplanation(), isTrue);
      await c.markExplained();
      expect(await c.needsExplanation(), isFalse);
    });

    test('tapping while starting is ignored', () async {
      c.state.value = VoiceState.starting;
      await tap();
      expect(engine.prepareCalls, 0);
    });
  });
}
