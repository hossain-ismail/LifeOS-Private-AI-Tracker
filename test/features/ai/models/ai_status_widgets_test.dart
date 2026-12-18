import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/core/device/network_source.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/presentation/ai_setup_controller.dart';
import 'package:lifeos/features/ai/models/presentation/ai_status_widgets.dart';
import 'package:lifeos/features/ai/models/presentation/model_manager_controller.dart';

import '../../../support/pump_app.dart';
import '../../finance/fakes.dart';
import 'fakes.dart';

const _mb = 1024 * 1024;

class _Network implements NetworkSource {
  bool? unmetered = true;
  @override
  Future<bool?> isUnmetered() async => unmetered;
}

void main() {
  final catalog = ModelCatalog.parse(
    File('assets/models/model_catalog.json').readAsStringSync(),
  );
  late FakeModelStore store;
  late FakeModelDownloader downloader;
  late FakeDeviceProfileSource device;
  late FakeSettingsRepository settings;
  late _Network network;
  late AiSetupController setup;

  DeviceProfile phone({int ramMb = 6000, int freeMb = 10000}) =>
      DeviceProfile(totalRamBytes: ramMb * _mb, freeStorageBytes: freeMb * _mb);

  void build() {
    final manager = ModelManagerController(
      catalog: catalog,
      store: store,
      downloader: downloader,
      deviceSource: device,
      engine: FakeLlmEngine(),
      settings: settings,
    );
    setup = AiSetupController(
      manager: manager,
      settings: settings,
      network: network,
    );
    manager.onInit();
    setup.onInit();
    Get.put<AiSetupController>(setup);
  }

  setUp(() {
    store = FakeModelStore();
    downloader = FakeModelDownloader(store);
    device = FakeDeviceProfileSource(phone());
    settings = FakeSettingsRepository();
    network = _Network();
  });
  tearDown(Get.reset);

  Future<void> show(
    WidgetTester tester,
    Widget w, {
    Locale locale = const Locale('en'),
    double scale = 1,
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await pumpInApp(tester, w, locale: locale);
  }

  Finder problem() => find.byKey(const Key('ai.banner.problem'));
  Finder busy() => find.byKey(const Key('ai.banner.busy'));

  group('chat banner', () {
    testWidgets('shows nothing while the model is ready', (tester) async {
      store.installed.add('qwen3-0.6b-q4km');
      build();
      await show(tester, const AiChatBanner());
      await setup.start();
      await tester.pump();
      expect(problem(), findsNothing);
      expect(busy(), findsNothing);
    });

    testWidgets('shows nothing before the first look', (tester) async {
      build();
      await show(tester, const AiChatBanner());
      expect(problem(), findsNothing);
      expect(busy(), findsNothing);
    });

    testWidgets('red, with the reason, when there is not enough space', (
      tester,
    ) async {
      device.profile = phone(freeMb: 300);
      build();
      await show(tester, const AiChatBanner());
      await setup.start();
      await tester.pump();
      expect(problem(), findsOneWidget);
      expect(find.text('AI model is not downloaded'), findsOneWidget);
      expect(find.textContaining('not enough free space'), findsOneWidget);
      expect(find.textContaining('about 642 MB free'), findsOneWidget);
      expect(
        find.text(
          'Simple questions still work. Harder messages need the AI model.',
        ),
        findsOneWidget,
      );
      // Nothing to press: the phone cannot take it.
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('red, with the reason, when memory is too small', (
      tester,
    ) async {
      device.profile = phone(ramMb: 1500);
      build();
      await show(tester, const AiChatBanner());
      await setup.start();
      await tester.pump();
      expect(problem(), findsOneWidget);
      expect(find.textContaining('enough memory'), findsOneWidget);
    });

    testWidgets('amber with a progress bar while it downloads', (tester) async {
      downloader.gate = Completer<void>();
      build();
      await show(tester, const AiChatBanner());
      final run = setup.start();
      await tester.pump();
      await tester.pump();
      expect(busy(), findsOneWidget);
      expect(problem(), findsNothing);
      expect(find.text('AI model is downloading'), findsOneWidget);
      expect(find.textContaining('50% done'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      downloader.gate!.complete();
      await run;
      await tester.pump();
      expect(busy(), findsNothing);
    });

    testWidgets('on mobile data it offers to go on, and goes on when asked', (
      tester,
    ) async {
      network.unmetered = false;
      build();
      await show(tester, const AiChatBanner());
      await setup.start();
      await tester.pump();
      expect(find.text('AI model is waiting for Wi-Fi'), findsOneWidget);
      expect(find.textContaining('about 485 MB'), findsOneWidget);
      expect(downloader.started, isEmpty);
      await tester.tap(find.text('Use mobile data'));
      await tester.pump();
      await tester.pump();
      expect(downloader.started, ['qwen3-0.6b-q4km']);
      expect(busy(), findsNothing);
    });

    testWidgets('a broken connection says it will carry on, with Try again', (
      tester,
    ) async {
      downloader.outcome = 'network';
      build();
      await show(tester, const AiChatBanner());
      await setup.start();
      await tester.pump();
      expect(busy(), findsOneWidget);
      expect(find.text('AI model download is paused'), findsOneWidget);
      expect(find.textContaining('There is no internet'), findsOneWidget);
      downloader.outcome = 'ok';
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(busy(), findsNothing);
      expect(problem(), findsNothing);
    });

    testWidgets('a damaged file is red with Try again', (tester) async {
      downloader.outcome = 'hash';
      build();
      await show(tester, const AiChatBanner());
      await setup.start();
      await tester.pump();
      expect(problem(), findsOneWidget);
      expect(find.textContaining('damaged'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('speaks Bangla in Bangla', (tester) async {
      device.profile = phone(freeMb: 300);
      build();
      await show(tester, const AiChatBanner(), locale: const Locale('bn'));
      await setup.start();
      await tester.pump();
      expect(find.text('এআই মডেল ডাউনলোড করা হয়নি'), findsOneWidget);
      expect(find.textContaining('খালি জায়গা নেই'), findsOneWidget);
      // Digits are Bengali too.
      expect(find.textContaining('৬৪২'), findsOneWidget);
    });

    for (final scale in [1.0, 2.0]) {
      for (final size in [const Size(320, 640), const Size(800, 1200)]) {
        testWidgets('fits at text x$scale on ${size.width.toInt()} wide', (
          tester,
        ) async {
          network.unmetered = false;
          build();
          await show(
            tester,
            const SingleChildScrollView(child: AiChatBanner()),
            scale: scale,
            size: size,
          );
          await setup.start();
          await tester.pump();
          expect(tester.takeException(), isNull);
          final button = tester.getSize(find.byType(TextButton));
          expect(button.height, greaterThanOrEqualTo(48));
        });
      }
    }
  });

  group('home card notice', () {
    testWidgets('shows the status inside the card and hides when ready', (
      tester,
    ) async {
      device.profile = phone(freeMb: 300);
      build();
      await show(tester, const AiHomeNotice());
      expect(find.byKey(const Key('ai.homeNotice')), findsNothing);
      await setup.start();
      await tester.pump();
      expect(find.byKey(const Key('ai.homeNotice')), findsOneWidget);
      expect(find.text('AI model is not downloaded'), findsOneWidget);
    });

    testWidgets('offers Download once the user left it for later', (
      tester,
    ) async {
      await settings.set(AiSetupController.doneKey, '1');
      build();
      await show(tester, const AiHomeNotice());
      await setup.start();
      await tester.pump();
      expect(find.text('Download it to use every AI feature.'), findsOneWidget);
      await tester.tap(find.text('Download'));
      await tester.pump();
      await tester.pump();
      expect(downloader.started, ['qwen3-0.6b-q4km']);
      expect(find.byKey(const Key('ai.homeNotice')), findsNothing);
    });
  });

  group('first-run message', () {
    testWidgets('a phone that cannot take it is told once, and must confirm', (
      tester,
    ) async {
      device.profile = phone(freeMb: 300);
      build();
      await show(tester, const AiSetupGate(child: SizedBox()));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('AI model cannot be downloaded'), findsOneWidget);
      expect(find.textContaining('not enough free space'), findsOneWidget);
      expect(find.textContaining('normal app'), findsOneWidget);
      await tester.tap(find.text('Continue without AI'));
      await tester.pumpAndSettle();
      expect(find.text('AI model cannot be downloaded'), findsNothing);
      expect(await settings.get(AiSetupController.doneKey), '1');
      expect(downloader.started, isEmpty);
    });

    testWidgets('tapping outside the box is not a confirmation', (
      tester,
    ) async {
      device.profile = phone(freeMb: 300);
      build();
      await show(tester, const AiSetupGate(child: SizedBox()));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('AI model cannot be downloaded'), findsNothing);
      expect(await settings.get(AiSetupController.doneKey), isNull);
    });

    testWidgets('a capable phone sees no message and gets the download', (
      tester,
    ) async {
      build();
      await show(tester, const AiSetupGate(child: SizedBox()));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('AI model cannot be downloaded'), findsNothing);
      expect(downloader.started, ['qwen3-0.6b-q4km']);
    });

    testWidgets('the message reads in Bangla', (tester) async {
      device.profile = phone(ramMb: 1500);
      build();
      await show(
        tester,
        const AiSetupGate(child: SizedBox()),
        locale: const Locale('bn'),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('এআই মডেল ডাউনলোড করা যাচ্ছে না'), findsOneWidget);
      expect(find.text('এআই ছাড়াই চালিয়ে যান'), findsOneWidget);
    });
  });
}
