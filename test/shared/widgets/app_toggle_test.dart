import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/theme/app_colors.dart';
import 'package:lifeos/shared/widgets/app_toggle.dart';

import '../../support/pump_app.dart';

void main() {
  tearDown(Get.reset);

  Color trackColour(WidgetTester tester) {
    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(AppToggle),
        matching: find.byType(AnimatedContainer),
      ),
    );
    return (box.decoration! as BoxDecoration).color!;
  }

  testWidgets('has the design size 47 x 28', (tester) async {
    await pumpInApp(tester, const Center(child: AppToggle(value: true)));
    expect(tester.getSize(find.byType(AppToggle)), const Size(47, 28));
  });

  testWidgets('on: green track, thumb on the right', (tester) async {
    await pumpInApp(tester, const Center(child: AppToggle(value: true)));
    await tester.pumpAndSettle();

    expect(trackColour(tester), AppColors.primary);
    final toggle = tester.getRect(find.byType(AppToggle));
    final thumb = tester.getRect(find.byKey(const ValueKey('toggle-thumb')));
    expect(thumb.right, closeTo(toggle.right - 3, 0.5));
    expect(thumb.size, const Size(22, 22));
  });

  testWidgets('off: grey track, thumb on the left', (tester) async {
    await pumpInApp(tester, const Center(child: AppToggle(value: false)));
    await tester.pumpAndSettle();

    expect(trackColour(tester), AppColors.lightToggleOff);
    final toggle = tester.getRect(find.byType(AppToggle));
    final thumb = tester.getRect(find.byKey(const ValueKey('toggle-thumb')));
    expect(thumb.left, closeTo(toggle.left + 3, 0.5));
  });

  testWidgets('it animates between off and on', (tester) async {
    var on = false;
    late StateSetter update;
    await pumpInApp(
      tester,
      Center(
        child: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return AppToggle(value: on);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = tester.getRect(find.byKey(const ValueKey('toggle-thumb')));

    update(() => on = true);
    await tester.pump(); // the animation starts on this frame
    await tester.pump(const Duration(milliseconds: 100));
    final midway = tester.getRect(find.byKey(const ValueKey('toggle-thumb')));
    await tester.pumpAndSettle();
    final after = tester.getRect(find.byKey(const ValueKey('toggle-thumb')));

    expect(midway.left, greaterThan(before.left));
    expect(midway.left, lessThan(after.left));
  });

  testWidgets('is not announced on its own (the row carries the meaning)', (
    tester,
  ) async {
    await pumpInApp(tester, const Center(child: AppToggle(value: true)));
    expect(
      find.descendant(
        of: find.byType(AppToggle),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
  });
}
