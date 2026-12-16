import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../features/profile/fakes.dart';
import '../support/open_screen.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('choosing a language switches the app and is saved', (
    tester,
  ) async {
    final profiles = FakeProfileRepository()..saved = UserProfile.defaults();
    await openScreen(tester, AppRoutes.settings, repository: profiles);
    await tester.pumpAndSettle();

    Future<void> choose(String row, String language) async {
      await tester.ensureVisible(find.text(row));
      await tester.pumpAndSettle();
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      await tester.tap(find.text(language).last);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
    }

    await choose('Language', 'বাংলা');
    expect(Get.locale?.languageCode, 'bn');
    expect(profiles.saved!.language, AppLanguage.bengali);
    expect(find.text('ভাষা'), findsOneWidget);
    expect(find.text('Language'), findsNothing);

    await choose('ভাষা', 'English');
    expect(profiles.saved!.language, AppLanguage.english);
    expect(find.text('Language'), findsOneWidget);
  });
}
