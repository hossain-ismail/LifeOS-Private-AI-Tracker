import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/edition.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/features/health/presentation/health_tab.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

/// In the Google Play edition the Health tab has no blood pressure, blood
/// sugar, heart rate or medicines, even when the phone holds such records.
void main() {
  tearDown(() {
    Edition.medical = true;
    Get.reset();
  });

  Future<void> openHealth(WidgetTester tester) async {
    await openScreen(
      tester,
      AppRoutes.shell,
      phoneLocale: const Locale('en', 'US'),
      health: FakeHealthRepository.sample(),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text('Health'),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(HealthTab), findsOneWidget);
  }

  testWidgets('the full edition shows blood pressure and the medicines card', (
    tester,
  ) async {
    await openHealth(tester);
    expect(find.text('120/80'), findsWidgets);
    expect(find.text('Medicines'), findsWidgets);
  });

  testWidgets('the Play edition shows neither, and the picker has no BP', (
    tester,
  ) async {
    Edition.medical = false;
    await openHealth(tester);
    expect(find.text('120/80'), findsNothing);
    expect(find.text('95 mg/dL'), findsNothing);
    expect(find.text('Medicines'), findsNothing);
    expect(find.text('72.50 kg'), findsWidgets); // weight is still there

    await tester.tap(find.bySemanticsLabel('Add health record'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    final rows = find.byKey(const Key('option_row'));
    expect(
      find.descendant(of: rows, matching: find.text('Blood pressure')),
      findsNothing,
    );
    expect(
      find.descendant(of: rows, matching: find.text('Blood sugar')),
      findsNothing,
    );
    expect(
      find.descendant(of: rows, matching: find.text('Weight')),
      findsOneWidget,
    );
  });
}
