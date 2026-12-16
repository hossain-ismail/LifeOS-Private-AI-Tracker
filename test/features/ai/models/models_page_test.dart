import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/features/ai/models/domain/model_item.dart';
import 'package:lifeos/features/ai/models/presentation/model_manager_controller.dart';
import 'package:lifeos/features/ai/models/presentation/models_page.dart';

import '../../../support/open_screen.dart';
import '../../finance/fakes.dart';
import 'fakes.dart';

const _mb = 1024 * 1024;

Future<FakeSettingsRepository> _savedChoice() async {
  final s = FakeSettingsRepository();
  await s.set(ModelManagerController.selectedKey, 'qwen3-0.6b-q4km');
  return s;
}

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<AiModelFakes> open(
    WidgetTester tester, {
    AiModelFakes? fakes,
    bool bengali = false,
    String route = AppRoutes.aiModels,
  }) async {
    final f = fakes ?? AiModelFakes();
    await openScreen(
      tester,
      route,
      aiModels: f,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
    );
    await settle(tester);
    return f;
  }

  Finder text(String t) => find.text(t);

  /// Taps Download on the first model and agrees to the question.
  Future<void> startDownload(WidgetTester tester) async {
    await tester.tap(text('Download').first);
    await tester.pump();
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Download').last);
    await tester.pump();
  }

  testWidgets('lists both models with sizes, licence and a recommendation', (
    tester,
  ) async {
    await open(tester);
    expect(find.byType(ModelsPage), findsOneWidget);
    expect(text('AI model'), findsOneWidget);
    expect(find.textContaining('runs on your phone'), findsOneWidget);
    expect(find.textContaining('Qwen3 0.6B · Q4_K_M'), findsOneWidget);
    expect(find.textContaining('Qwen3 0.6B · Q8_0'), findsOneWidget);
    expect(find.textContaining('484 MB download'), findsOneWidget);
    expect(find.textContaining('805 MB download'), findsOneWidget);
    expect(find.textContaining('License: Apache-2.0'), findsNWidgets(2));
    expect(text('Recommended for your phone'), findsOneWidget);
    expect(text('Not downloaded'), findsNWidgets(2));
    expect(text('Download'), findsNWidgets(2));
    expect(find.textContaining("Could not check"), findsNothing);
    // A model that was never started has nothing to delete.
    expect(text('Delete'), findsNothing);
  });

  testWidgets('a paused download offers Resume and Delete', (tester) async {
    final f = AiModelFakes();
    f.store.partial['qwen3-0.6b-q4km'] = 200 * _mb;
    await open(tester, fakes: f);
    expect(find.textContaining('Paused at'), findsOneWidget);
    expect(text('Resume'), findsOneWidget);
    expect(text('Delete'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets(
    'while the file is checked there is no percentage and no button',
    (tester) async {
      final f = AiModelFakes();
      f.downloader.verifyGate = Completer<void>();
      await open(tester, fakes: f);
      await startDownload(tester);
      await tester.pump();
      await tester.pump();
      expect(text('Checking the file…'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, isNull);
      expect(text('Pause'), findsNothing);
      expect(find.textContaining('Downloading'), findsNothing);
      f.downloader.verifyGate!.complete();
      await settle(tester);
      expect(text('Downloaded'), findsOneWidget);
    },
  );

  testWidgets('Bengali shows Bengali digits and units', (tester) async {
    await open(tester, bengali: true);
    expect(find.textContaining('৪৮৪ এমবি'), findsOneWidget);
    expect(find.textContaining('৮০৫ এমবি'), findsOneWidget);
    expect(text('এআই মডেল'), findsOneWidget);
    expect(text('ডাউনলোড'), findsNWidgets(2));
  });

  testWidgets('a phone that cannot be checked shows a warning, not a block', (
    tester,
  ) async {
    final f = AiModelFakes()..deviceSource.profile = null;
    await open(tester, fakes: f);
    expect(
      find.textContaining("Could not check this phone's memory"),
      findsOneWidget,
    );
    expect(text('Recommended for your phone'), findsNothing);
    expect(text('Download'), findsNWidgets(2));
  });

  testWidgets('Download runs, shows progress and Pause, then Use this model', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.downloader.gate = Completer<void>();
    await open(tester, fakes: f);

    await startDownload(tester);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Downloading 50%'), findsOneWidget);
    expect(text('Pause'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // Only one download at a time: the other Download button is disabled.
    final other = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Download'),
    );
    expect(other.onPressed, isNull);

    f.downloader.gate!.complete();
    await settle(tester);
    expect(text('Downloaded'), findsOneWidget);
    expect(text('Use this model'), findsOneWidget);
    expect(text('Delete'), findsOneWidget);
  });

  testWidgets('a fresh download asks first and shows the size', (tester) async {
    final f = AiModelFakes();
    await open(tester, fakes: f);
    await tester.tap(text('Download').first);
    await settle(tester);
    expect(text('Download this model?'), findsOneWidget);
    expect(find.textContaining('It is 484 MB.'), findsOneWidget);
    expect(find.textContaining('mobile data'), findsOneWidget);
    expect(f.downloader.started, isEmpty);

    // Cancel: nothing starts.
    await tester.tap(text('Cancel'));
    await settle(tester);
    expect(f.downloader.started, isEmpty);
    expect(text('Not downloaded'), findsNWidgets(2));

    // Agree: it starts.
    await tester.tap(text('Download').first);
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Download').last);
    await settle(tester);
    expect(f.downloader.started, ['qwen3-0.6b-q4km']);
  });

  testWidgets('resuming a stopped download does not ask again', (tester) async {
    final f = AiModelFakes();
    f.store.partial['qwen3-0.6b-q4km'] = 200 * _mb;
    await open(tester, fakes: f);
    await tester.tap(text('Resume'));
    await settle(tester);
    expect(text('Download this model?'), findsNothing);
    expect(f.downloader.started, ['qwen3-0.6b-q4km']);
  });

  testWidgets('the question is in Bangla with Bangla digits', (tester) async {
    await open(tester, bengali: true);
    await tester.tap(text('ডাউনলোড').first);
    await settle(tester);
    expect(text('এই মডেল ডাউনলোড করবেন?'), findsOneWidget);
    expect(find.textContaining('৪৮৪ এমবি'), findsWidgets);
    expect(find.textContaining('মোবাইল ডেটা'), findsOneWidget);
  });

  testWidgets('Pause stops the download and offers Resume', (tester) async {
    final f = AiModelFakes();
    f.downloader.gate = Completer<void>();
    await open(tester, fakes: f);
    await startDownload(tester);
    await tester.pump();
    await tester.pump();
    await tester.tap(text('Pause'));
    f.downloader.gate!.complete();
    await settle(tester);
    expect(find.textContaining('Paused at 25%'), findsOneWidget);
    expect(text('Resume'), findsOneWidget);
  });

  testWidgets('Use this model loads it and shows In use; Stop using unloads', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    await open(tester, fakes: f);

    await tester.tap(text('Use this model'));
    await settle(tester);
    expect(f.engine.isLoaded, isTrue);
    expect(text('In use'), findsOneWidget);
    expect(text('Stop using'), findsOneWidget);

    await tester.tap(text('Stop using'));
    await settle(tester);
    expect(f.engine.isLoaded, isFalse);
    expect(text('In use'), findsNothing);
    expect(text('Use this model'), findsOneWidget);
  });

  testWidgets('a model that fails to start shows a plain message', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    f.engine.failWith = 'out of memory';
    await open(tester, fakes: f);
    await tester.tap(text('Use this model'));
    await settle(tester);
    expect(
      find.textContaining('could not start on this phone'),
      findsOneWidget,
    );
    // The technical text is not shown to the user.
    expect(find.textContaining('out of memory'), findsNothing);
    expect(text('In use'), findsNothing);
  });

  testWidgets('Delete asks first, then removes the model', (tester) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    await open(tester, fakes: f);

    await tester.tap(text('Delete'));
    await settle(tester);
    expect(text('Delete this model?'), findsOneWidget);
    expect(find.textContaining('frees 484 MB'), findsOneWidget);

    // Cancel keeps it.
    await tester.tap(text('Cancel'));
    await settle(tester);
    expect(f.store.deleted, isEmpty);

    await tester.tap(text('Delete'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);
    expect(f.store.deleted, ['qwen3-0.6b-q4km']);
    expect(text('Not downloaded'), findsNWidgets(2));
  });

  testWidgets('not enough storage is explained on the model', (tester) async {
    final f = AiModelFakes(
      device: const DeviceProfile(
        totalRamBytes: 6000 * _mb,
        freeStorageBytes: 300 * _mb,
      ),
    );
    await open(tester, fakes: f);
    expect(find.textContaining('It needs 642 MB free.'), findsOneWidget);
    expect(find.textContaining('It needs 962 MB free.'), findsOneWidget);
    expect(text('Recommended for your phone'), findsNothing);
    // The buttons are disabled, so a tap does nothing.
    for (final b in tester.widgetList<FilledButton>(
      find.byType(FilledButton),
    )) {
      expect(b.onPressed, isNull);
    }
    await tester.tap(text('Download').first, warnIfMissed: false);
    await settle(tester);
    expect(f.downloader.started, isEmpty);
  });

  testWidgets('too little memory is explained on the model', (tester) async {
    final f = AiModelFakes(
      device: const DeviceProfile(
        totalRamBytes: 2000 * _mb,
        freeStorageBytes: 20000 * _mb,
      ),
    );
    await open(tester, fakes: f);
    expect(find.textContaining('too little memory'), findsNWidgets(2));
    for (final b in tester.widgetList<FilledButton>(
      find.byType(FilledButton),
    )) {
      expect(b.onPressed, isNull);
    }
  });

  testWidgets('the progress bar has a visible track and a primary fill', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.downloader.gate = Completer<void>();
    await open(tester, fakes: f);
    await startDownload(tester);
    await tester.pump();
    await tester.pump();
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    final scheme = Theme.of(tester.element(find.byType(ModelsPage)))
        .colorScheme;
    expect(bar.color, scheme.primary);
    expect(bar.backgroundColor, isNotNull);
    expect(bar.backgroundColor, isNot(scheme.primary));
    f.downloader.gate!.complete();
    await settle(tester);
  });

  testWidgets(
    'a failed download shows the reason and a Resume/Download button',
    (tester) async {
      final f = AiModelFakes();
      f.downloader.outcome = 'hash';
      await open(tester, fakes: f);
      await startDownload(tester);
      await settle(tester);
      expect(find.textContaining('The file was damaged'), findsOneWidget);
      expect(text('Download'), findsNWidgets(2));
    },
  );

  testWidgets('Settings has an AI model row only when the manager exists', (
    tester,
  ) async {
    await open(tester, route: AppRoutes.settings);
    expect(text('AI model'), findsWidgets);
    await tester.tap(find.text('AI model').first);
    await settle(tester);
    expect(find.byType(ModelsPage), findsOneWidget);
  });

  testWidgets('Settings without the manager has no AI row', (tester) async {
    await openScreen(tester, AppRoutes.settings);
    await settle(tester);
    expect(find.text('AI model'), findsNothing);
  });

  testWidgets('the model in use can be tested and shows how long it took', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    await open(tester, fakes: f);
    // No test button until a model is in use.
    expect(text('Test the model'), findsNothing);

    await tester.tap(text('Use this model'));
    await settle(tester);
    expect(text('Test the model'), findsOneWidget);

    f.engine.completeGate = Completer<void>();
    await tester.tap(text('Test the model'));
    await tester.pump();
    await tester.pump();
    expect(text('Testing…'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Test the model'),
          )
          .onPressed,
      isNull,
    );

    f.engine.completeGate!.complete();
    await settle(tester);
    expect(
      find.textContaining(RegExp(r'Works: it answered in \d+\.\d seconds')),
      findsOneWidget,
    );
  });

  testWidgets('a wrong test answer tells the user to try another model', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    f.engine.answer = 'hello';
    await open(tester, fakes: f);
    await tester.tap(text('Use this model'));
    await settle(tester);
    await tester.tap(text('Test the model'));
    await settle(tester);
    expect(find.textContaining('not correctly'), findsOneWidget);
  });

  testWidgets('a failed test says so in plain words', (tester) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    f.engine.failComplete = true;
    await open(tester, fakes: f);
    await tester.tap(text('Use this model'));
    await settle(tester);
    await tester.tap(text('Test the model'));
    await settle(tester);
    expect(find.textContaining('could not run on this phone'), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
  });

  testWidgets('Bengali test result uses Bengali digits', (tester) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    await open(tester, fakes: f, bengali: true);
    await tester.tap(text('এই মডেল ব্যবহার করুন'));
    await settle(tester);
    await tester.tap(text('মডেল পরীক্ষা করুন'));
    await settle(tester);
    expect(find.textContaining('সেকেন্ডে উত্তর দিয়েছে'), findsOneWidget);
    final line = tester.widget<Text>(
      find.textContaining('সেকেন্ডে উত্তর দিয়েছে'),
    );
    expect(line.data, isNot(contains(RegExp('[0-9]'))));
    expect(line.data, contains(RegExp('[০-৯]')));
  });

  testWidgets('a saved choice that is not loaded does not say "In use"', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    // The choice was saved earlier, but the app was restarted: nothing loaded.
    await openScreen(
      tester,
      AppRoutes.aiModels,
      aiModels: f,
      settings: await _savedChoice(),
    );
    await settle(tester);
    expect(f.engine.isLoaded, isFalse);
    expect(text('In use'), findsNothing);
    expect(text('Use this model'), findsOneWidget);
    expect(text('Test the model'), findsNothing);
  });

  testWidgets('the controller reflects a model that is already loaded', (
    tester,
  ) async {
    final f = AiModelFakes();
    f.store.installed.add('qwen3-0.6b-q4km');
    f.engine.loadedNow = true;
    await open(tester, fakes: f);
    expect(Get.find<ModelManagerController>().loaded.value, isTrue);
    expect(
      Get.find<ModelManagerController>().items.first.status,
      ModelItemStatus.ready,
    );
  });
}
