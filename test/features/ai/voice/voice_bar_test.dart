import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/ai/voice/domain/speech_engine.dart';

import '../../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  late FakeSpeechEngine engine;

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> open(
    WidgetTester t, {
    bool bengali = false,
    bool withVoice = true,
    Size size = const Size(411, 914),
  }) async {
    engine = FakeSpeechEngine();
    await openScreen(
      t,
      AppRoutes.quickAdd,
      size: size,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      quickAdd: true,
      voice: withVoice ? engine : null,
    );
    await settle(t);
  }

  Finder mic() => find.byIcon(Icons.mic);
  Finder stopIcon() => find.byIcon(Icons.stop);
  String box(WidgetTester t) => t
      .widget<TextField>(find.byKey(const Key('quick_input')))
      .controller!
      .text;

  /// Taps the microphone and accepts the first-time explanation.
  Future<void> startListening(WidgetTester t) async {
    await t.tap(mic());
    await settle(t);
    if (find.text('Continue').evaluate().isNotEmpty) {
      await t.tap(find.text('Continue'));
      await settle(t);
    }
  }

  testWidgets('without a speech engine there is no microphone', (t) async {
    await open(t, withVoice: false);
    expect(mic(), findsNothing);
  });

  testWidgets(
    'the first tap explains the microphone; Not now does not listen',
    (t) async {
      await open(t);
      await t.tap(mic());
      await settle(t);
      expect(find.text('Use your voice?'), findsOneWidget);
      expect(find.textContaining('never sent to a server'), findsOneWidget);
      await t.tap(find.text('Not now'));
      await settle(t);
      expect(engine.prepareCalls, 0);
      expect(stopIcon(), findsNothing);
    },
  );

  testWidgets(
    'Continue starts listening, and the explanation is not shown again',
    (t) async {
      await open(t);
      await startListening(t);
      expect(stopIcon(), findsOneWidget);
      expect(find.textContaining('Listening'), findsOneWidget);
      expect(engine.prepareCalls, 1);
      await t.tap(stopIcon());
      await settle(t);
      await t.tap(mic());
      await settle(t);
      expect(find.text('Use your voice?'), findsNothing);
      expect(engine.prepareCalls, 2);
    },
  );

  testWidgets(
    'what is heard appears in the box, after what was typed, and nothing is sent',
    (t) async {
      await open(t);
      await t.enterText(find.byKey(const Key('quick_input')), 'lunch 250 taka');
      await startListening(t);
      engine.hear('rickshaw');
      engine.hear('rickshaw 80');
      await t.pump();
      expect(box(t), 'lunch 250 taka rickshaw 80');
      // Speaking alone does not run Quick add: no cards, no answer.
      expect(find.text('Save'), findsNothing);
    },
  );

  testWidgets('the cursor stays at the end of what was heard', (t) async {
    await open(t);
    await startListening(t);
    engine.hear('lunch 250');
    await t.pump();
    final c = t
        .widget<TextField>(find.byKey(const Key('quick_input')))
        .controller!;
    expect(c.selection.isCollapsed, isTrue);
    expect(c.selection.baseOffset, 'lunch 250'.length);
  });

  testWidgets(
    'stopping keeps the words so they can be edited, then Add works on them',
    (t) async {
      await open(t);
      await startListening(t);
      engine.hear('lunch 250 taka bkash');
      await t.pump();
      await t.tap(stopIcon());
      await settle(t);
      expect(box(t), 'lunch 250 taka bkash');
      expect(mic(), findsOneWidget);
      await t.tap(find.text('Add'));
      await settle(t);
      expect(find.text('Save'), findsWidgets);
    },
  );

  testWidgets('the spoken language can be switched before listening', (
    t,
  ) async {
    await open(t);
    await t.tap(find.text('Bangla'));
    await settle(t);
    await startListening(t);
    expect(engine.startedLocale, 'bn_BD');
  });

  testWidgets('permission refused shows how to turn it on', (t) async {
    await open(t);
    engine.prepareResult = VoiceProblem.noPermission;
    await startListening(t);
    expect(
      find.textContaining('Settings, Apps, LifeOS, Permissions'),
      findsOneWidget,
    );
    expect(mic(), findsOneWidget);
  });

  testWidgets(
    'a missing offline language names it and says audio never goes online',
    (t) async {
      await open(t);
      engine.available = ['en_US'];
      await t.tap(find.text('Bangla'));
      await settle(t);
      await startListening(t);
      expect(
        find.textContaining('Speech recognition for Bangla'),
        findsOneWidget,
      );
      expect(
        find.textContaining('never sends your voice online'),
        findsOneWidget,
      );
    },
  );

  testWidgets('nothing heard says so', (t) async {
    await open(t);
    await startListening(t);
    engine.problem(VoiceProblem.noSpeech);
    await t.pump();
    expect(find.text('I did not hear anything. Try again.'), findsOneWidget);
  });

  testWidgets('leaving the app stops listening', (t) async {
    await open(t);
    await startListening(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(engine.stopCalls, 1);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(stopIcon(), findsNothing);
  });

  testWidgets('Bangla: texts and the Bangla language is the default', (
    t,
  ) async {
    await open(t, bengali: true);
    await t.tap(mic());
    await settle(t);
    expect(find.text('কথা বলে লিখবেন?'), findsOneWidget);
    await t.tap(find.text('চালিয়ে যান'));
    await settle(t);
    expect(engine.startedLocale, 'bn_BD');
    expect(find.textContaining('শুনছি'), findsOneWidget);
    engine.hear('দুপুরে ভাত ২৫০ টাকা');
    await t.pump();
    expect(box(t), 'দুপুরে ভাত ২৫০ টাকা');
  });
}
