import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/shared/widgets/content_width.dart';

import '../support/open_screen.dart';

void main() {
  tearDown(Get.reset);

  /// The big button of a page spans the content column, so its position and
  /// width show where the column is.
  Rect buttonRect(WidgetTester tester) =>
      tester.getRect(find.byType(FilledButton));

  const pages = {
    'Welcome': AppRoutes.welcome,
    'Profile setup': AppRoutes.profileSetup,
  };

  for (final entry in pages.entries) {
    group(entry.key, () {
      testWidgets('on a phone the content fills the width minus the gutters', (
        tester,
      ) async {
        await openScreen(tester, entry.value, size: const Size(411, 914));
        final r = buttonRect(tester);
        expect(r.left, closeTo(20, 0.5));
        expect(r.width, closeTo(411 - 40, 0.5));
      });

      for (final width in [600.0, 820.0, 1280.0]) {
        testWidgets('at $width dp wide the content is a centred column of '
            '520 (560 with gutters)', (tester) async {
          await openScreen(tester, entry.value, size: Size(width, 900));
          final r = buttonRect(tester);

          expect(r.width, closeTo(width < 560 ? width - 40 : 520, 0.5));
          expect(
            r.center.dx,
            closeTo(width / 2, 0.5),
            reason: 'centred on the screen',
          );
        });
      }

      testWidgets('the whole page content stays inside the column', (
        tester,
      ) async {
        await openScreen(tester, entry.value, size: const Size(1280, 800));
        const left = (1280 - 520) / 2;
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          final rect = tester.getRect(find.byWidget(text));
          expect(
            rect.left,
            greaterThanOrEqualTo(left - 1),
            reason: '${text.data}',
          );
          expect(rect.right, lessThanOrEqualTo(left + 520 + 1));
        }
      });
    });
  }

  test('the constants match what the design guidance says', () {
    expect(ContentWidth.max, 560);
    expect(ContentWidth.gutter, 20);
  });
}
