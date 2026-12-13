import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/theme/app_colors.dart';
import 'package:lifeos/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

void main() {
  group('AppTheme', () {
    test('light theme uses the design primary colour', () {
      expect(AppTheme.light.colorScheme.brightness, Brightness.light);
      expect(AppTheme.light.colorScheme.primary, AppColors.primary);
    });

    test('dark theme is dark and readable', () {
      expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
      expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.darkBackground);
    });
  });

  group('LifeOSApp', () {
    testWidgets('follows the system light setting', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

      final context = tester.element(find.byType(Scaffold));
      expect(Theme.of(context).brightness, Brightness.light);
    });

    testWidgets('follows the system dark setting', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

      final context = tester.element(find.byType(Scaffold));
      expect(Theme.of(context).brightness, Brightness.dark);
    });
  });
}
