import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/settings/domain/theme_choice.dart';

import '../features/finance/fakes.dart';
import '../support/open_screen.dart';

void main() {
  tearDown(Get.reset);

  test('an unknown saved value follows the phone', () {
    expect(ThemeChoice.parse(null), ThemeChoice.system);
    expect(ThemeChoice.parse('blue'), ThemeChoice.system);
    expect(ThemeChoice.parse('dark'), ThemeChoice.dark);
  });

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.text('Appearance'))).brightness;

  testWidgets('choosing dark and light changes the app and is saved', (
    tester,
  ) async {
    final settings = FakeSettingsRepository();
    await openScreen(tester, AppRoutes.settings, settings: settings);
    await tester.pumpAndSettle();
    expect(shown(tester), Brightness.light);

    Future<void> choose(String name) async {
      await tester.ensureVisible(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    await choose('Dark');
    expect(settings.values[ThemeChoice.settingKey], 'dark');
    expect(shown(tester), Brightness.dark);

    await choose('Light');
    expect(shown(tester), Brightness.light);
  });

  testWidgets('the saved choice is applied when the app opens', (tester) async {
    final settings = FakeSettingsRepository();
    await settings.set(ThemeChoice.settingKey, 'dark');
    await openScreen(tester, AppRoutes.settings, settings: settings);
    await tester.pumpAndSettle();
    expect(shown(tester), Brightness.dark);
  });
}
