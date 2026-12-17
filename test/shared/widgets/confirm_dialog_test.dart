import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/shared/widgets/confirm_dialog.dart';

import '../../support/pump_app.dart';

void main() {
  tearDown(Get.reset);

  Future<void> open(
    WidgetTester tester, {
    required void Function(bool?) onResult,
    String body = 'Do you want to close the app?',
  }) async {
    await pumpInApp(
      tester,
      Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () async => onResult(
              await showConfirmDialog(
                context,
                icon: Icons.logout_rounded,
                color: Colors.red,
                title: 'Close LifeOS?',
                body: body,
                cancelLabel: 'Stay',
                confirmLabel: 'Close',
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('the safe answer is the filled button and returns false', (
    tester,
  ) async {
    bool? result;
    await open(tester, onResult: (r) => result = r);
    expect(find.widgetWithText(FilledButton, 'Stay'), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('the other button returns true', (tester) async {
    bool? result;
    await open(tester, onResult: (r) => result = r);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('tapping outside returns null, not true', (tester) async {
    bool? result = true;
    await open(tester, onResult: (r) => result = r);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('a small screen with huge text and long words still fits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(
      tester,
      onResult: (_) {},
      body: List.filled(12, 'আপনি কি অ্যাপটি বন্ধ করতে চান?').join(' '),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Stay'), findsOneWidget);
  });
}
