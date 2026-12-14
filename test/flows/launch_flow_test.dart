import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/shell/shell_page.dart';
import 'package:lifeos/app/splash/splash_page.dart';
import 'package:lifeos/features/onboarding/presentation/welcome_page.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/profile/presentation/profile_setup_controller.dart';
import 'package:lifeos/features/profile/presentation/profile_setup_page.dart';

import '../features/profile/fakes.dart';
import '../support/open_screen.dart';

/// Moves time forward, drawing every frame, like a phone does.
Future<void> advance(WidgetTester tester, int ms) async {
  var left = ms;
  while (left > 0) {
    final step = left < 100 ? left : 100;
    await tester.pump(Duration(milliseconds: step));
    left -= step;
  }
}

/// A repository that cannot be read the first time.
class _UnreadableOnce extends FakeProfileRepository {
  _UnreadableOnce(super.saved);

  int reads = 0;

  @override
  Future<UserProfile?> get() async {
    reads++;
    if (reads == 1) throw StateError('database is locked');
    return super.get();
  }
}

/// Text of a tab in the bottom bar (not a page title with the same word).
Finder barTab(String label) =>
    find.descendant(of: find.byType(AppBottomBar), matching: find.text(label));

void main() {
  tearDown(Get.reset);

  /// The splash lasts at least 3 seconds.
  const splashTime = 3300;

  group('a new user', () {
    testWidgets('splash, welcome, profile, then the app with only the chosen '
        'modules', (tester) async {
      final repo = await openScreen(tester, AppRoutes.splash);

      // 1. The splash, for about 3 seconds.
      expect(find.byType(SplashPage), findsOneWidget);
      await advance(tester, 2500);
      expect(find.byType(SplashPage), findsOneWidget, reason: 'still showing');

      // 2. Nobody has set up a profile yet, so: the welcome screen.
      await advance(tester, splashTime - 2500);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(ShellPage), findsNothing);

      // 3. Get started opens the profile setup.
      await tester.tap(find.text('Get started'));
      await advance(tester, 600);
      expect(find.byType(ProfileSetupPage), findsOneWidget);

      // 4. A name, and Time and Health switched off.
      await tester.enterText(find.byType(TextField), 'Rina');
      await tester.tap(find.text('Time'));
      await tester.tap(find.text('Health'));
      await tester.pump();
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await advance(tester, 800);

      // 5. The app opens, and its bar has only Home and Money.
      expect(find.byType(ShellPage), findsOneWidget);
      expect(find.byType(ProfileSetupPage), findsNothing);
      expect(barTab('Home'), findsOneWidget);
      expect(barTab('Money'), findsOneWidget);
      expect(barTab('Time'), findsNothing);
      expect(barTab('Health'), findsNothing);

      // 6. And what they chose was saved.
      expect(repo.saved!.name, 'Rina');
      expect(repo.saved!.modules, {AppModule.money});
    });

    testWidgets('Back from the app does not go back to the setup screens', (
      tester,
    ) async {
      await openScreen(tester, AppRoutes.splash);
      await advance(tester, splashTime);
      await tester.tap(find.text('Get started'));
      await advance(tester, 600);
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await advance(tester, 800);
      expect(find.byType(ShellPage), findsOneWidget);

      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      expect(navigator.canPop(), isFalse, reason: 'nothing behind the app');
    });

    testWidgets('choosing বাংলা on the profile screen carries into the app', (
      tester,
    ) async {
      final repo = await openScreen(tester, AppRoutes.splash);
      await advance(tester, splashTime);
      await tester.tap(find.text('Get started'));
      await advance(tester, 600);

      // Changing the language redraws the app and needs frames drawn by us.
      final controller = Get.find<ProfileSetupController>();
      unawaited(controller.setLanguage(AppLanguage.bengali));
      await advance(tester, 400);
      expect(find.text('চালিয়ে যান'), findsOneWidget);

      await tester.ensureVisible(find.text('চালিয়ে যান'));
      await tester.tap(find.text('চালিয়ে যান'));
      await advance(tester, 800);

      expect(find.byType(ShellPage), findsOneWidget);
      expect(barTab('হোম'), findsOneWidget);
      expect(barTab('অর্থ'), findsOneWidget);
      expect(repo.saved!.language, AppLanguage.bengali);
    });
  });

  group('a returning user', () {
    testWidgets('goes straight to the app with their modules', (tester) async {
      final repo = FakeProfileRepository(
        UserProfile.defaults().copyWith(
          modules: {AppModule.money, AppModule.health},
        ),
      );
      await openScreen(tester, AppRoutes.splash, repository: repo);

      await advance(tester, splashTime);

      expect(find.byType(WelcomePage), findsNothing, reason: 'already set up');
      expect(find.byType(ProfileSetupPage), findsNothing);
      expect(find.byType(ShellPage), findsOneWidget);
      expect(barTab('Home'), findsOneWidget);
      expect(barTab('Money'), findsOneWidget);
      expect(barTab('Health'), findsOneWidget);
      expect(barTab('Time'), findsNothing);
    });

    testWidgets('sees the app in the language they chose, not the phone\'s', (
      tester,
    ) async {
      // English phone, Bengali chosen when they set up.
      final repo = FakeProfileRepository(
        UserProfile.defaults(language: AppLanguage.bengali),
      );
      await openScreen(tester, AppRoutes.splash, repository: repo);

      await advance(tester, splashTime);
      await advance(tester, 600); // the redraw for the new language

      expect(Get.locale?.languageCode, 'bn');
      expect(find.byType(ShellPage), findsOneWidget);
      expect(barTab('হোম'), findsOneWidget);
      expect(barTab('Home'), findsNothing);
    });

    testWidgets('a Bengali phone and a Bengali choice: the app is Bengali', (
      tester,
    ) async {
      final repo = FakeProfileRepository(
        UserProfile.defaults(language: AppLanguage.bengali),
      );
      await openScreen(
        tester,
        AppRoutes.splash,
        repository: repo,
        phoneLocale: const Locale('bn', 'BD'),
      );

      await advance(tester, splashTime);

      expect(find.byType(ShellPage), findsOneWidget);
      expect(barTab('হোম'), findsOneWidget);
    });
  });

  group('when the profile cannot be read', () {
    testWidgets('the splash explains, and Try again then gets in', (
      tester,
    ) async {
      final repo = _UnreadableOnce(UserProfile.defaults());
      await openScreen(tester, AppRoutes.splash, repository: repo);

      await advance(tester, 300);
      expect(
        find.textContaining("couldn't open your private data"),
        findsOneWidget,
      );
      expect(find.byType(ShellPage), findsNothing);

      // Let the first attempt's timer run out, then retry.
      await advance(tester, 3200);
      await tester.tap(find.text('Try again'));
      await advance(tester, splashTime);

      expect(find.byType(ShellPage), findsOneWidget);
      expect(repo.reads, 2);
    });
  });
}
