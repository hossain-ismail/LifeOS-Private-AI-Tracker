import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/shell/shell_page.dart';
import 'package:lifeos/app/splash/splash_page.dart';
import 'package:lifeos/app/startup/app_startup.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/app/theme/app_colors.dart';

import '../../features/profile/fakes.dart';
import 'fake_startup.dart';

void main() {
  tearDown(Get.reset);

  /// A returning user by default, so the splash ends in the app.
  void useStartup(Future<void> Function() work, {UserProfile? profile}) {
    Get.put<AppStartup>(FakeStartup(work));
    Get.put<GetUserProfile>(
      GetUserProfile(FakeProfileRepository(profile ?? UserProfile.defaults())),
    );
  }

  /// Plays the splash to the end so no timer is left running.
  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 4000));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the name, tagline, legend and offline promise', (
    tester,
  ) async {
    useStartup(() async {});
    await tester.pumpWidget(const LifeOSApp());
    await tester.pump(const Duration(milliseconds: 1100));

    expect(find.text('LifeOS'), findsOneWidget);
    expect(find.textContaining('Your Money. Your Time.'), findsOneWidget);
    expect(find.textContaining('Your Health. Your AI.'), findsOneWidget);
    for (final label in ['Finance', 'Time', 'Health', 'AI']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(
      find.text('Private by design · No account · Works offline'),
      findsOneWidget,
    );

    await finish(tester);
  });

  testWidgets('stays on the splash for 3 seconds, then opens the shell', (
    tester,
  ) async {
    useStartup(() async {});
    await tester.pumpWidget(const LifeOSApp());

    // Startup is instant, yet the splash is still showing at 2.9 s. Time
    // moves in small steps so every frame is drawn, as on a real phone.
    for (var i = 0; i < 29; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(ShellPage), findsNothing);

    // ...and the app is already opening a moment after 3 s.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ShellPage), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(ShellPage), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });

  testWidgets('a failed startup shows a message and a retry that works', (
    tester,
  ) async {
    var attempts = 0;
    useStartup(() async {
      attempts++;
      if (attempts == 1) throw StateError('cannot open');
    });
    await tester.pumpWidget(const LifeOSApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.textContaining("couldn't open your private data"),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(ShellPage), findsNothing);
    // The first attempt's minimum-time timer must run out before we retry.
    await tester.pump(const Duration(milliseconds: 3100));

    await tester.tap(find.text('Try again'));
    await finish(tester);

    expect(attempts, 2);
    expect(find.byType(ShellPage), findsOneWidget);
  });

  Finder titleOpacity() => find
      .ancestor(of: find.text('LifeOS'), matching: find.byType(Opacity))
      .first;

  testWidgets('animates in: the title is not visible at the first frame', (
    tester,
  ) async {
    useStartup(() async {});
    await tester.pumpWidget(const LifeOSApp());
    await tester.pump();

    expect(tester.widget<Opacity>(titleOpacity()).opacity, 0);
    await finish(tester);
  });

  testWidgets('with reduce motion everything is visible at the first frame', (
    tester,
  ) async {
    useStartup(() async {});
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const LifeOSApp());
    await tester.pump();

    expect(tester.widget<Opacity>(titleOpacity()).opacity, 1);
    await finish(tester);
  });

  Color titleColour(WidgetTester tester) =>
      tester.widget<Text>(find.text('LifeOS')).style!.color!;

  testWidgets('light mode uses the design colours', (tester) async {
    useStartup(() async {});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const LifeOSApp());
    await tester.pump();

    expect(titleColour(tester), const Color(0xFF145C34));
    await finish(tester);
  });

  testWidgets('dark mode uses the dark palette', (tester) async {
    useStartup(() async {});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const LifeOSApp());
    await tester.pump();

    expect(titleColour(tester), AppColors.darkPrimary);
    await finish(tester);
  });

  testWidgets('with a Bengali phone the splash is in Bengali', (tester) async {
    useStartup(() async {});
    tester.platformDispatcher.localeTestValue = const Locale('bn', 'BD');
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const LifeOSApp());
    await tester.pump(const Duration(milliseconds: 1100));

    expect(find.text('LifeOS'), findsOneWidget, reason: 'the brand stays');
    expect(find.textContaining('আপনার অর্থ। আপনার সময়।'), findsOneWidget);
    expect(find.textContaining('আপনার স্বাস্থ্য। আপনার এআই।'), findsOneWidget);
    for (final label in ['অর্থ', 'সময়', 'স্বাস্থ্য', 'এআই']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(
      find.text('গোপনীয়তা সুরক্ষিত · কোনো অ্যাকাউন্ট লাগে না · অফলাইনেই চলে'),
      findsOneWidget,
    );
    // No English sentence is left on the screen.
    expect(find.textContaining('Your Money'), findsNothing);
    expect(find.textContaining('Private by design'), findsNothing);

    await finish(tester);
  });

  testWidgets('the error and retry button are in Bengali too', (tester) async {
    useStartup(() async => throw StateError('cannot open'));
    tester.platformDispatcher.localeTestValue = const Locale('bn', 'BD');
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const LifeOSApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('ব্যক্তিগত ডেটা খোলা যায়নি'), findsOneWidget);
    expect(find.text('আবার চেষ্টা করুন'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);

    // Let the first attempt's timer run out so no timer is left behind.
    await tester.pump(const Duration(milliseconds: 3100));
  });

  testWidgets('the loading bar is announced to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    useStartup(() async {});
    await tester.pumpWidget(const LifeOSApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    // The logo is decorative here: the word LifeOS already names the app.
    expect(find.bySemanticsLabel('LifeOS logo'), findsNothing);

    await finish(tester);
    handle.dispose();
  });
}
