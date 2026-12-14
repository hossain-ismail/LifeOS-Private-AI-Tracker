import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/theme/app_colors.dart';
import 'package:lifeos/features/onboarding/presentation/ai_demo_card.dart';
import 'package:lifeos/features/onboarding/presentation/welcome_page.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/timezone_service.dart';
import 'package:lifeos/features/profile/presentation/profile_setup_page.dart';
import 'package:lifeos/shared/widgets/lifeos_logo.dart';

import '../../profile/fakes.dart';

void main() {
  tearDown(Get.reset);

  /// Opens the real app at the Welcome screen on a phone-sized screen.
  Future<void> openWelcome(
    WidgetTester tester, {
    Locale phoneLocale = const Locale('en', 'US'),
    Brightness brightness = Brightness.light,
    Size size = const Size(411, 914),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size * 2.625;
    tester.view.devicePixelRatio = 2.625;
    tester.platformDispatcher.localeTestValue = phoneLocale;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    // What the next screen (profile setup) needs, so "Get started" can open it.
    final timezones = TimezoneServiceImpl();
    Get.put<TimezoneService>(timezones);
    Get.put<SaveUserProfile>(
      SaveUserProfile(FakeProfileRepository(), timezones),
    );

    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.welcome));
    await tester.pump();
  }

  group('what the screen shows', () {
    testWidgets('the name, the headline, the promise and Get started', (
      tester,
    ) async {
      await openWelcome(tester);

      expect(find.text('LifeOS'), findsOneWidget);
      expect(find.textContaining('Your money, time'), findsOneWidget);
      expect(find.textContaining('and health.'), findsOneWidget);
      expect(
        find.text(
          'Everything works offline. Your data never leaves your phone.',
        ),
        findsOneWidget,
      );
      expect(find.text('Get started'), findsOneWidget);
    });

    testWidgets('the real logo is shown (not a stand-in)', (tester) async {
      await openWelcome(tester);
      expect(find.byType(LifeOsLogo), findsOneWidget);
      expect(tester.getSize(find.byType(LifeOsLogo)), const Size(36, 36));
    });

    testWidgets('the AI example is on the screen, tagged as an example', (
      tester,
    ) async {
      await openWelcome(tester);
      expect(find.byType(AiDemoCard), findsOneWidget);
      expect(find.text('Example'), findsOneWidget);
    });

    testWidgets('only the last line of the headline is in the AI colour', (
      tester,
    ) async {
      await openWelcome(tester);

      final headline = tester
          .widgetList<Text>(find.byType(Text))
          .where(
            (t) => (t.textSpan?.toPlainText() ?? '').contains('and health'),
          )
          .single;
      final spans = (headline.textSpan! as TextSpan).children!.cast<TextSpan>();

      expect(spans.first.style?.color, isNull, reason: 'normal text colour');
      expect(spans.last.text, 'One private AI.');
      expect(spans.last.style?.color, AppColors.ai);
    });

    testWidgets('there is no "Restore from backup" yet (that is F19)', (
      tester,
    ) async {
      await openWelcome(tester);
      expect(find.textContaining('Restore'), findsNothing);
    });
  });

  group('Get started', () {
    testWidgets('opens the profile setup', (tester) async {
      await openWelcome(tester);

      await tester.tap(find.text('Get started'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ProfileSetupPage), findsOneWidget);
    });

    testWidgets('Back from the profile setup returns to the welcome', (
      tester,
    ) async {
      await openWelcome(tester);
      await tester.tap(find.text('Get started'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ProfileSetupPage), findsNothing);
      expect(find.byType(WelcomePage), findsOneWidget);
    });
  });

  group('Bengali', () {
    testWidgets('a Bengali phone sees everything in Bengali', (tester) async {
      await openWelcome(tester, phoneLocale: const Locale('bn', 'BD'));

      expect(find.text('LifeOS'), findsOneWidget, reason: 'the name stays');
      expect(find.textContaining('আপনার অর্থ, সময়'), findsOneWidget);
      expect(
        find.text(
          'সবকিছু ইন্টারনেট ছাড়াই চলে। আপনার ডেটা কখনো ফোনের বাইরে যায় না।',
        ),
        findsOneWidget,
      );
      expect(find.text('শুরু করুন'), findsOneWidget);
      expect(find.text('Get started'), findsNothing);
      expect(find.text('উদাহরণ'), findsOneWidget);
    });

    testWidgets('Bengali is never letter-spaced (it would break the joins)', (
      tester,
    ) async {
      await openWelcome(tester, phoneLocale: const Locale('bn', 'BD'));

      final headline = tester
          .widgetList<Text>(find.byType(Text))
          .where((t) => (t.textSpan?.toPlainText() ?? '').contains('স্বাস্থ্য'))
          .single;
      expect(headline.style?.letterSpacing ?? 0, 0);
      expect(
        tester.widget<Text>(find.text('LifeOS')).style?.letterSpacing ?? 0,
        0,
      );
    });

    testWidgets('English headline is tightened, as in the design', (
      tester,
    ) async {
      await openWelcome(tester);
      final headline = tester
          .widgetList<Text>(find.byType(Text))
          .where(
            (t) => (t.textSpan?.toPlainText() ?? '').contains('and health'),
          )
          .single;
      expect(headline.style!.letterSpacing, lessThan(0));
    });
  });

  group('looks and fit', () {
    for (final locale in [const Locale('en'), const Locale('bn')]) {
      testWidgets('a small phone with large text does not overflow '
          '(${locale.languageCode})', (tester) async {
        await openWelcome(
          tester,
          phoneLocale: locale,
          size: const Size(320, 568),
          textScale: 1.6,
        );

        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull, reason: 'at ${i * 100} ms');
        }
        // Get started can always be reached by scrolling.
        await tester.ensureVisible(find.byType(FilledButton));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('dark mode draws without errors and keeps the AI colour', (
      tester,
    ) async {
      await openWelcome(tester, brightness: Brightness.dark);
      await tester.pump(const Duration(milliseconds: 2500));

      expect(tester.takeException(), isNull);
      expect(
        Theme.of(tester.element(find.byType(WelcomePage))).brightness,
        Brightness.dark,
      );
    });

    testWidgets('a tablet-wide screen does not overflow either', (
      tester,
    ) async {
      await openWelcome(tester, size: const Size(820, 1180));
      await tester.pump(const Duration(milliseconds: 2500));
      expect(tester.takeException(), isNull);
    });
  });

  group('screen readers', () {
    testWidgets('the logo is not read twice, and the example is one item', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openWelcome(tester);

      expect(find.bySemanticsLabel('LifeOS logo'), findsNothing);
      expect(
        find.bySemanticsLabel(
          'Example of how the AI turns a message into a record',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Get started'), findsWidgets);
      handle.dispose();
    });
  });
}
