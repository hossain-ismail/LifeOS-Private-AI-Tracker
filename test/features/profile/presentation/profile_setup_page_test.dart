import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/shell_page.dart';
import 'package:lifeos/app/theme/app_colors.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/timezone_service.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/profile/presentation/profile_setup_controller.dart';
import 'package:lifeos/features/profile/presentation/profile_setup_page.dart';
import 'package:lifeos/shared/widgets/app_toggle.dart';

import '../fakes.dart';

class _SlowRepository extends FakeProfileRepository {
  final release = Completer<void>();

  @override
  Future<void> save(UserProfile profile) async {
    await release.future;
    await super.save(profile);
  }
}

class _FlakyRepository extends FakeProfileRepository {
  bool shouldFail = true;

  @override
  Future<void> save(UserProfile profile) async {
    if (shouldFail) throw StateError('disk full');
    await super.save(profile);
  }
}

void main() {
  tearDown(Get.reset);

  /// Opens the real app at the profile screen, on a phone-sized screen, with
  /// the real time-zone data and the given repository behind "Continue".
  Future<FakeProfileRepository> openPage(
    WidgetTester tester, {
    FakeProfileRepository? repository,
    Locale phoneLocale = const Locale('en', 'US'),
    Brightness brightness = Brightness.light,
    Size size = const Size(411, 914),
    double textScale = 1,
    String initialRoute = AppRoutes.profileSetup,
    Future<void> Function(AppLanguage)? applyLanguage,
  }) async {
    tester.view.physicalSize = size * 2.625;
    tester.view.devicePixelRatio = 2.625;
    tester.platformDispatcher.localeTestValue = phoneLocale;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final repo = repository ?? FakeProfileRepository();
    final timezones = TimezoneServiceImpl();
    Get.put<TimezoneService>(timezones);
    final save = SaveUserProfile(repo, timezones);
    Get.put<SaveUserProfile>(save);
    if (applyLanguage != null) {
      // A controller whose language switch is replaced, registered before the
      // screen opens (the binding then keeps it).
      Get.put<ProfileSetupController>(
        ProfileSetupController(
          saveUserProfile: save,
          timezones: timezones,
          initialLanguage: AppLanguage.english,
          applyLanguage: applyLanguage,
        ),
      );
    }

    await tester.pumpWidget(LifeOSApp(initialRoute: initialRoute));
    await tester.pump();
    return repo;
  }

  List<bool> toggles(WidgetTester tester) => tester
      .widgetList<AppToggle>(find.byType(AppToggle))
      .map((t) => t.value)
      .toList();

  bool continueEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed != null;

  group('what the screen shows', () {
    testWidgets('the header, every field, the modules and Continue', (
      tester,
    ) async {
      await openPage(tester);

      for (final text in [
        'Set up your profile',
        'Takes less than a minute',
        'Name',
        'Your name (optional)',
        'Currency',
        'BDT ৳',
        'Language',
        'বাংলা',
        'EN',
        'Time zone',
        'Asia/Dhaka · GMT+6',
        'MODULES',
        'Money',
        'Expenses, income, budgets',
        'Time',
        'Work & learning log',
        'Health',
        'BP, sleep, food, walking',
        'Medicines',
        'Optional · off by default',
        'Continue',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('Money, Time and Health start on; Medicines starts off', (
      tester,
    ) async {
      await openPage(tester);
      expect(toggles(tester), [true, true, true, false]);
    });

    testWidgets('there is no letter or name yet, so a neutral person icon', (
      tester,
    ) async {
      await openPage(tester);
      expect(find.byIcon(Icons.person), findsOneWidget);
    });
  });

  group('the name', () {
    testWidgets('its first letter appears in the avatar', (tester) async {
      await openPage(tester);

      await tester.enterText(find.byType(TextField), 'rina');
      await tester.pump();

      expect(find.text('R'), findsOneWidget);
      expect(find.byIcon(Icons.person), findsNothing);
    });

    testWidgets('clearing the name brings the icon back', (tester) async {
      await openPage(tester);
      await tester.enterText(find.byType(TextField), 'rina');
      await tester.pump();

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();

      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('over 50 characters shows the message and blocks Continue', (
      tester,
    ) async {
      await openPage(tester);
      expect(continueEnabled(tester), isTrue);

      await tester.enterText(find.byType(TextField), 'a' * 51);
      await tester.pump();

      expect(find.text('Name can be at most 50 characters.'), findsOneWidget);
      expect(continueEnabled(tester), isFalse);

      await tester.enterText(find.byType(TextField), 'a' * 50);
      await tester.pump();
      expect(find.text('Name can be at most 50 characters.'), findsNothing);
      expect(continueEnabled(tester), isTrue);
    });
  });

  group('modules', () {
    testWidgets('tapping a row switches that module off and on', (
      tester,
    ) async {
      await openPage(tester);

      await tester.tap(find.text('Time'));
      await tester.pumpAndSettle();
      expect(toggles(tester), [true, false, true, false]);

      await tester.tap(find.text('Time'));
      await tester.pumpAndSettle();
      expect(toggles(tester), [true, true, true, false]);
    });

    testWidgets('the last of Money, Time and Health cannot be switched off', (
      tester,
    ) async {
      await openPage(tester);
      const hint = 'Keep at least one of Money, Time or Health on.';
      expect(find.text(hint), findsNothing);

      await tester.tap(find.text('Time'));
      await tester.tap(find.text('Health'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Money'));
      await tester.pumpAndSettle();

      expect(toggles(tester), [true, false, false, false]);
      expect(find.text(hint), findsOneWidget);

      // The message goes away once the user changes something.
      await tester.tap(find.text('Time'));
      await tester.pumpAndSettle();
      expect(find.text(hint), findsNothing);
    });

    testWidgets('Medicines can be switched on and off on its own', (
      tester,
    ) async {
      await openPage(tester);

      await tester.tap(find.text('Medicines'));
      await tester.pumpAndSettle();
      expect(toggles(tester), [true, true, true, true]);

      await tester.tap(find.text('Medicines'));
      await tester.pumpAndSettle();
      expect(toggles(tester), [true, true, true, false]);
    });
  });

  group('pickers', () {
    testWidgets('choosing a currency updates the field and closes', (
      tester,
    ) async {
      await openPage(tester);

      await tester.tap(find.text('BDT ৳'));
      await tester.pumpAndSettle();
      expect(find.text('Choose currency'), findsOneWidget);
      expect(find.text('Bangladeshi taka'), findsOneWidget);

      await tester.tap(find.text(r'USD $'));
      await tester.pumpAndSettle();

      expect(find.text('Choose currency'), findsNothing);
      expect(find.text(r'USD $'), findsOneWidget);
      expect(find.text('BDT ৳'), findsNothing);
    });

    testWidgets('a currency without its own symbol shows its code once', (
      tester,
    ) async {
      await openPage(tester);
      await tester.tap(find.text('BDT ৳'));
      await tester.pumpAndSettle();

      expect(find.text('SAR'), findsOneWidget);
      expect(find.text('SAR SAR'), findsNothing);
    });

    testWidgets('a currency can be found by its name in Bengali too', (
      tester,
    ) async {
      await openPage(tester);
      await tester.tap(find.text('BDT ৳'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).last, 'জাপানি');
      await tester.pump();

      expect(find.text('JPY ¥'), findsOneWidget);
      expect(find.text(r'USD $'), findsNothing);
    });

    testWidgets('choosing a time zone shows its offset', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('Asia/Dhaka · GMT+6'));
      await tester.pumpAndSettle();
      expect(find.text('Choose time zone'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'kolkata');
      await tester.pump();
      await tester.tap(find.text('Asia/Kolkata'));
      await tester.pumpAndSettle();

      expect(find.text('Asia/Kolkata · GMT+5:30'), findsOneWidget);
      expect(find.text('Asia/Dhaka · GMT+6'), findsNothing);
    });
  });

  group('language', () {
    testWidgets('tapping a language asks the app to switch to it', (
      tester,
    ) async {
      final asked = <AppLanguage>[];
      await openPage(tester, applyLanguage: (l) async => asked.add(l));

      await tester.tap(find.text('বাংলা'));
      await tester.pump();
      expect(asked, [AppLanguage.bengali]);

      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(asked, [AppLanguage.bengali, AppLanguage.english]);
    });

    testWidgets('the chosen language is the highlighted one', (tester) async {
      await openPage(tester, applyLanguage: (_) async {});

      Color? colourOf(String label) =>
          tester.widget<Text>(find.text(label)).style?.color;
      final green = AppColors.primary;

      expect(colourOf('EN'), green);
      expect(colourOf('বাংলা'), isNot(green));

      await tester.tap(find.text('বাংলা'));
      await tester.pump();
      expect(colourOf('বাংলা'), green);
      expect(colourOf('EN'), isNot(green));
    });

    testWidgets('switching the language re-draws the whole screen at once', (
      tester,
    ) async {
      await openPage(tester);
      final controller = Get.find<ProfileSetupController>();

      // The real switch finishes only after a frame is drawn, and in a test
      // only we draw frames: start it, then pump.
      unawaited(controller.setLanguage(AppLanguage.bengali));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(Get.locale?.languageCode, 'bn');
      expect(find.text('আপনার প্রোফাইল তৈরি করুন'), findsOneWidget);
      expect(find.text('চালিয়ে যান'), findsOneWidget);
      expect(find.text('Set up your profile'), findsNothing);

      unawaited(controller.setLanguage(AppLanguage.english));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(Get.locale?.languageCode, 'en');
      expect(find.text('Set up your profile'), findsOneWidget);
    });

    testWidgets('English letters are spaced out; Bengali letters are not', (
      tester,
    ) async {
      await openPage(tester);
      final english = tester.widget<Text>(find.text('MODULES')).style!;
      expect(english.letterSpacing, greaterThan(0));
    });

    testWidgets('Bengali is never letter-spaced (it would break the joins)', (
      tester,
    ) async {
      await openPage(tester, phoneLocale: const Locale('bn', 'BD'));
      for (final text in ['মডিউল', 'আপনার প্রোফাইল তৈরি করুন', 'চালিয়ে যান']) {
        // The style the text really gets: its own, on top of what it inherits
        // (the Continue button supplies its text style).
        final style = DefaultTextStyle.of(tester.element(find.text(text))).style
            .merge(tester.widget<Text>(find.text(text)).style);
        expect(style.letterSpacing ?? 0, 0, reason: text);
      }
    });

    testWidgets('a Bengali phone starts the screen in Bengali', (tester) async {
      await openPage(tester, phoneLocale: const Locale('bn', 'BD'));

      expect(find.text('আপনার প্রোফাইল তৈরি করুন'), findsOneWidget);
      for (final text in [
        'নাম',
        'মুদ্রা',
        'ভাষা',
        'সময় অঞ্চল',
        'মডিউল', // not capitalised or letter-spaced: Bengali has no capitals
        'অর্থ',
        'সময়',
        'স্বাস্থ্য',
        'ওষুধ',
        'চালিয়ে যান',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      for (final english in ['Continue', 'Money', 'Currency', 'Name']) {
        expect(find.text(english), findsNothing, reason: english);
      }
    });
  });

  group('saving', () {
    testWidgets('saves what was entered and opens the app', (tester) async {
      final repo = await openPage(tester);

      await tester.enterText(find.byType(TextField), '  Rina  ');
      await tester.tap(find.text('Medicines'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(repo.saved!.name, 'Rina');
      expect(repo.saved!.modules, {...AppModule.main, AppModule.medicines});
      expect(find.byType(ShellPage), findsOneWidget);
      expect(find.byType(ProfileSetupPage), findsNothing);
    });

    testWidgets('shows "Saving…" and ignores more taps while it saves', (
      tester,
    ) async {
      final slow = _SlowRepository();
      await openPage(tester, repository: slow);

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pump();

      expect(find.text('Saving…'), findsOneWidget);
      expect(continueEnabled(tester), isFalse);

      slow.release.complete();
      await tester.pumpAndSettle();
      expect(slow.saveCalls, 1);
      expect(find.byType(ShellPage), findsOneWidget);
    });

    testWidgets(
      'a failed save keeps the screen, explains, and can be retried',
      (tester) async {
        final flaky = _FlakyRepository();
        await openPage(tester, repository: flaky);

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(
          find.text("We couldn't save your profile. Please try again."),
          findsOneWidget,
        );
        expect(find.byType(ProfileSetupPage), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);

        flaky.shouldFail = false;
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.byType(ShellPage), findsOneWidget);
      },
    );
  });

  group('looks and fit', () {
    testWidgets('in dark mode the fields use the dark surface colour', (
      tester,
    ) async {
      await openPage(tester, brightness: Brightness.dark);

      final darkFields = find.byWidgetPredicate((w) {
        if (w is! Container || w.decoration is! BoxDecoration) return false;
        final d = w.decoration! as BoxDecoration;
        return d.color == AppColors.darkSurface &&
            d.borderRadius == BorderRadius.circular(14);
      });
      expect(darkFields, findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a small phone with large text does not overflow and scrolls '
        'to Continue', (tester) async {
      await openPage(tester, size: const Size(320, 568), textScale: 1.6);

      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('Bengali on a small phone with large text does not overflow', (
      tester,
    ) async {
      await openPage(
        tester,
        phoneLocale: const Locale('bn', 'BD'),
        size: const Size(320, 568),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('navigation and screen readers', () {
    testWidgets('the back button returns to the previous screen', (
      tester,
    ) async {
      await openPage(tester, initialRoute: AppRoutes.shell);
      unawaited(Get.toNamed<void>(AppRoutes.profileSetup));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSetupPage), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileSetupPage), findsNothing);
      expect(find.byType(ShellPage), findsOneWidget);
    });

    testWidgets('fields and module rows have full spoken labels', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openPage(tester);

      for (final label in [
        'Currency: BDT ৳',
        'Time zone: Asia/Dhaka · GMT+6',
        'Name',
        'Money, Expenses, income, budgets',
        'Medicines, Optional · off by default',
        'বাংলা',
        'English',
      ]) {
        expect(find.bySemanticsLabel(label), findsWidgets, reason: label);
      }
      handle.dispose();
    });
  });
}
