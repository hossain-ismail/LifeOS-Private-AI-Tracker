import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';

import '../support/open_screen.dart';

/// Every screen of the app, opened at every phone and tablet size, at normal
/// and double text size, in English and Bengali. Flutter reports a layout
/// overflow as an exception, so "no exception" means the layout fits.
///
/// A new screen gets a line here as soon as it exists.
const Map<String, String> screens = {
  'Splash': AppRoutes.splash,
  'Welcome': AppRoutes.welcome,
  'Profile setup': AppRoutes.profileSetup,
  'App shell': AppRoutes.shell,
};

void main() {
  tearDown(Get.reset);

  /// Plays the screen for about 2.7 seconds (animations run through their
  /// phases), failing on the first layout error.
  Future<void> playAndCheck(WidgetTester tester) async {
    for (var i = 0; i < 22; i++) {
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull, reason: 'at ${i * 120} ms');
    }
  }

  /// Lets the splash finish its timer so no timer is left running.
  Future<void> letSplashEnd(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  }

  group('light, every size', () {
    for (final screen in screens.entries) {
      for (final size in testScreenSizes.entries) {
        for (final scale in [1.0, 2.0]) {
          for (final bengali in [false, true]) {
            final label =
                '${screen.key} · ${size.key} · text ×$scale · '
                '${bengali ? 'বাংলা' : 'English'}';
            testWidgets(label, (tester) async {
              await openScreen(
                tester,
                screen.value,
                size: size.value,
                textScale: scale,
                phoneLocale: bengali
                    ? const Locale('bn', 'BD')
                    : const Locale('en', 'US'),
              );
              expect(tester.takeException(), isNull, reason: 'first frame');
              await playAndCheck(tester);

              // The page's main button is reachable by scrolling and is a
              // proper tap target.
              final button = find.byType(FilledButton);
              if (button.evaluate().isNotEmpty) {
                await tester.ensureVisible(button.first);
                await tester.pump();
                final rect = tester.getRect(button.first);
                final screenRect = Offset.zero & size.value;
                expect(
                  screenRect.contains(rect.center),
                  isTrue,
                  reason: 'the main button is on the screen after scrolling',
                );
                expect(rect.height, greaterThanOrEqualTo(48));
              }

              if (screen.value == AppRoutes.splash) await letSplashEnd(tester);
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }
  });

  group('dark mode, the extremes', () {
    for (final screen in screens.entries) {
      for (final size in [
        testScreenSizes['small phone 320x568']!,
        testScreenSizes['10-inch tablet 820x1180']!,
        testScreenSizes['phone sideways 914x411']!,
      ]) {
        testWidgets(
          '${screen.key} · ${size.width.toInt()}x${size.height.toInt()}'
          ' · dark · text ×2 · বাংলা',
          (tester) async {
            await openScreen(
              tester,
              screen.value,
              size: size,
              textScale: 2,
              phoneLocale: const Locale('bn', 'BD'),
              brightness: Brightness.dark,
            );
            await playAndCheck(tester);
            if (screen.value == AppRoutes.splash) await letSplashEnd(tester);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
