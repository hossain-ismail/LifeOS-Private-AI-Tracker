import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/shell/app_side_rail.dart';
import 'package:lifeos/features/profile/presentation/profile_setup_controller.dart';

import '../support/open_screen.dart';

void main() {
  tearDown(Get.reset);

  group('every tab is a proper tap target', () {
    for (final size in testScreenSizes.entries) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('${size.key} · text ×$scale', (tester) async {
          await openScreen(
            tester,
            AppRoutes.shell,
            size: size.value,
            textScale: scale,
          );
          await tester.pump();

          final bar = find.byType(AppBottomBar);
          final rail = find.byType(AppSideRail);
          final nav = bar.evaluate().isNotEmpty ? bar : rail;
          expect(nav, findsOneWidget);

          final items = find.descendant(
            of: nav,
            matching: find.byType(InkWell),
          );
          expect(items, findsNWidgets(4));
          for (var i = 0; i < 4; i++) {
            await tester.ensureVisible(items.at(i));
            final r = tester.getRect(items.at(i));
            expect(r.height, greaterThanOrEqualTo(48), reason: 'tab $i height');
            expect(r.width, greaterThanOrEqualTo(48), reason: 'tab $i width');
          }
        });
      }
    }
  });

  group('the currency and time zone sheets fit', () {
    for (final size in testScreenSizes.entries) {
      for (final scale in [1.0, 2.0]) {
        for (final bengali in [false, true]) {
          testWidgets(
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}',
            (tester) async {
              await openScreen(
                tester,
                AppRoutes.profileSetup,
                size: size.value,
                textScale: scale,
                phoneLocale: bengali
                    ? const Locale('bn', 'BD')
                    : const Locale('en', 'US'),
              );
              await tester.pump();

              for (final field in ['BDT', 'Asia/Dhaka']) {
                final f = find.textContaining(field).first;
                await tester.ensureVisible(f);
                await tester.pump();
                await tester.tap(f);
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull, reason: field);
                expect(find.byType(BottomSheet), findsOneWidget, reason: field);

                final sheet = tester.getRect(find.byType(BottomSheet));
                final screen = Offset.zero & size.value;
                expect(
                  screen.inflate(0.5).contains(sheet.topLeft) &&
                      screen.inflate(0.5).contains(sheet.bottomRight),
                  isTrue,
                  reason: '$field sheet $sheet inside $screen',
                );
                // Close it again.
                await tester.tapAt(const Offset(2, 2));
                await tester.pumpAndSettle();
                expect(find.byType(BottomSheet), findsNothing);
              }
            },
          );
        }
      }
    }
  });

  group('turning the screen keeps what was typed', () {
    for (final turn in {
      'upright → sideways': [const Size(411, 914), const Size(914, 411)],
      'phone → tablet': [const Size(360, 640), const Size(820, 1180)],
      'upright → sideways → upright': [
        const Size(411, 914),
        const Size(914, 411),
        const Size(411, 914),
      ],
    }.entries) {
      testWidgets(turn.key, (tester) async {
        await openScreen(
          tester,
          AppRoutes.profileSetup,
          size: turn.value.first,
        );
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'Rina Akter');
        await tester.ensureVisible(find.text('Time'));
        await tester.tap(find.text('Time')); // switch Time off
        await tester.pump();
        final controller = Get.find<ProfileSetupController>();
        final modulesBefore = controller.modules.toSet();

        for (final size in turn.value.skip(1)) {
          tester.view.physicalSize = size * 2.625;
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);
        }

        expect(find.text('Rina Akter'), findsOneWidget, reason: 'shown');
        expect(controller.modules.toSet(), modulesBefore);
        expect(controller.name.value, 'Rina Akter');
      });
    }
  });
}
