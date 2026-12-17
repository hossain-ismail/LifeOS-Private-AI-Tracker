import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/ai/chat/presentation/assistant_page.dart';
import 'package:lifeos/features/ai/chat/presentation/chat_controller.dart';

import '../features/ai/voice/fakes.dart';
import '../features/documents/fakes.dart';
import '../features/finance/fakes.dart';
import '../features/health/fakes.dart';
import '../features/time/fakes.dart';
import '../support/open_screen.dart';

/// The assistant (chat and add) at every size, at normal and double text, in
/// both languages, light and dark. An overflow is an exception.
void main() {
  tearDown(Get.reset);

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        for (final dark in [false, true]) {
          testWidgets('${size.key} · ×$scale · ${bengali ? 'bn' : 'en'} · '
              '${dark ? 'dark' : 'light'}', (tester) async {
            final accounts = FakeAccountRepository.sample();
            await openScreen(
              tester,
              AppRoutes.assistant,
              size: size.value,
              textScale: scale,
              phoneLocale: bengali
                  ? const Locale('bn', 'BD')
                  : const Locale('en', 'US'),
              brightness: dark ? Brightness.dark : Brightness.light,
              accounts: accounts,
              transactions: FakeTransactionRepository(accounts),
              health: FakeHealthRepository(),
              timeEntries: FakeTimeRepository(),
              documents: FakeDocumentRepository(),
              quickAdd: true,
              voice: FakeSpeechEngine(),
            );
            Future<void> settle() =>
                tester.pumpAndSettle(const Duration(milliseconds: 100));
            await settle();
            expect(find.byType(AssistantPage), findsOneWidget);
            expect(tester.takeException(), isNull, reason: 'empty chat');
            // The chat has no voice controls.
            expect(find.byIcon(Icons.mic), findsNothing);

            // A long question and its answer must fit too.
            await Get.find<ChatController>().send(
              bengali
                  ? 'এই মাসে খাবার ও যাতায়াতে আমি মোট কত টাকা খরচ করেছি?'
                  : 'How much money did I spend on food and transport '
                        'this month?',
            );
            await Get.find<ChatController>().send('buy 4 pcs egg at 45');
            await settle();
            expect(tester.takeException(), isNull, reason: 'bubbles');

            // The egg card is part of the chat now, with its Save button.
            expect(find.textContaining('Egg'), findsWidgets);
            expect(tester.takeException(), isNull, reason: 'record card');
          });
        }
      }
    }
  }
}
