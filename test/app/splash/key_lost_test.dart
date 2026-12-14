import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/shell_page.dart';
import 'package:lifeos/app/splash/splash_controller.dart';
import 'package:lifeos/core/database/key/keystore_key_provider.dart';
import 'package:lifeos/features/onboarding/presentation/welcome_page.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../../support/open_screen.dart';
import 'fake_startup.dart';

/// The splash never stops animating, so pumpAndSettle would never return.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  tearDown(Get.reset);

  group('the controller', () {
    late List<String> events;
    setUp(() => events = []);

    SplashController make(FakeStartup startup, {UserProfile? profile}) =>
        SplashController(
          startup: startup,
          minimumDuration: const Duration(milliseconds: 10),
          readProfile: () async => profile,
          applyLanguage: (l) async => events.add('language:${l.code}'),
          navigateTo: (r) => events.add('go:$r'),
        );

    test('a lost key is its own status, not an ordinary error', () async {
      final c = make(
        FakeStartup(() async => throw const DatabaseKeyLostException()),
      );
      await c.start();
      expect(c.status.value, SplashStatus.keyLost);
      expect(events, isEmpty);
    });

    test('any other failure is still an ordinary error', () async {
      final c = make(FakeStartup(() async => throw StateError('x')));
      await c.start();
      expect(c.status.value, SplashStatus.error);
    });

    test('start fresh erases first, then starts again and moves on', () async {
      var lost = true;
      final c = make(
        FakeStartup(
          () async {
            events.add('open');
            if (lost) throw const DatabaseKeyLostException();
          },
          onErase: () async {
            events.add('erase');
            lost = false;
          },
        ),
      );
      await c.start();
      await c.startFresh();
      expect(events, ['open', 'erase', 'open', 'go:${AppRoutes.welcome}']);
    });

    test(
      'if erasing fails, the ordinary error shows and nothing starts',
      () async {
        final c = make(
          FakeStartup(() async {
            events.add('open');
            throw const DatabaseKeyLostException();
          }, onErase: () async => throw StateError('disk')),
        );
        await c.start();
        await c.startFresh();
        expect(c.status.value, SplashStatus.error);
        expect(events, ['open']);
      },
    );
  });

  group('the screen', () {
    Future<List<String>> openLost(
      WidgetTester tester, {
      Size size = const Size(411, 914),
      double textScale = 1,
      Locale locale = const Locale('en', 'US'),
      Brightness brightness = Brightness.light,
    }) async {
      final calls = <String>[];
      var lost = true;
      await openScreen(
        tester,
        AppRoutes.splash,
        size: size,
        textScale: textScale,
        phoneLocale: locale,
        brightness: brightness,
        startup: FakeStartup(
          () async {
            calls.add('open');
            if (lost) throw const DatabaseKeyLostException();
          },
          onErase: () async {
            calls.add('erase');
            lost = false;
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      return calls;
    }

    testWidgets('explains it, offers only Start fresh (no Try again)', (
      tester,
    ) async {
      await openLost(tester);
      expect(
        find.textContaining('key to your data is missing'),
        findsOneWidget,
      );
      expect(find.text('Start fresh'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Start fresh asks first, and Cancel erases nothing', (
      tester,
    ) async {
      final calls = await openLost(tester);
      await tester.tap(find.text('Start fresh'));
      await settle(tester);
      expect(find.text('Erase all data?'), findsOneWidget);
      expect(calls, ['open'], reason: 'nothing erased yet');

      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(find.text('Erase all data?'), findsNothing);
      expect(calls, ['open']);
      expect(find.text('Start fresh'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('confirming erases, starts again and opens Welcome', (
      tester,
    ) async {
      final calls = await openLost(tester);
      await tester.tap(find.text('Start fresh'));
      await settle(tester);
      await tester.tap(find.text('Erase'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);

      expect(calls, ['open', 'erase', 'open']);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(ShellPage), findsNothing);
    });

    testWidgets('tapping outside the dialog does not erase', (tester) async {
      final calls = await openLost(tester);
      await tester.tap(find.text('Start fresh'));
      await settle(tester);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(find.text('Erase all data?'), findsNothing);
      expect(calls, ['open']);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('in Bengali', (tester) async {
      await openLost(tester, locale: const Locale('bn', 'BD'));
      expect(find.text('নতুন করে শুরু করুন'), findsOneWidget);
      await tester.tap(find.text('নতুন করে শুরু করুন'));
      await settle(tester);
      expect(find.text('সব ডেটা মুছে ফেলবেন?'), findsOneWidget);
      expect(find.text('বাতিল'), findsOneWidget);
      expect(find.text('মুছে ফেলুন'), findsOneWidget);
      await tester.tap(find.text('বাতিল'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 4));
    });

    for (final size in testScreenSizes.entries) {
      for (final scale in [1.0, 2.0]) {
        for (final bn in [false, true]) {
          testWidgets(
            'fits: ${size.key} · text ×$scale · ${bn ? 'বাংলা' : 'English'}',
            (tester) async {
              await openLost(
                tester,
                size: size.value,
                textScale: scale,
                locale: bn
                    ? const Locale('bn', 'BD')
                    : const Locale('en', 'US'),
                brightness: bn ? Brightness.dark : Brightness.light,
              );
              expect(tester.takeException(), isNull);
              final button = find.byType(FilledButton);
              await tester.ensureVisible(button);
              await tester.pump();
              expect(
                tester.getRect(button).height,
                greaterThanOrEqualTo(47.99),
              );

              await tester.tap(button);
              await settle(tester);
              expect(tester.takeException(), isNull, reason: 'dialog');
              expect(find.byType(AlertDialog), findsOneWidget);
              final dialog = tester.getRect(find.byType(AlertDialog));
              expect(
                (Offset.zero & size.value)
                        .inflate(0.5)
                        .contains(dialog.topLeft) &&
                    (Offset.zero & size.value)
                        .inflate(0.5)
                        .contains(dialog.bottomRight),
                isTrue,
                reason: 'dialog $dialog inside the screen',
              );
              await tester.tapAt(const Offset(1, 1));
              await settle(tester);
              await tester.pump(const Duration(seconds: 4));
            },
          );
        }
      }
    }
  });
}
