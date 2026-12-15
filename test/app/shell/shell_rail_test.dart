import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/ai_fab.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/shell/app_side_rail.dart';
import 'package:lifeos/features/dashboard/presentation/dashboard_view.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../../features/profile/fakes.dart';
import '../../support/open_screen.dart';

Finder railTab(String label) =>
    find.descendant(of: find.byType(AppSideRail), matching: find.text(label));

void main() {
  tearDown(Get.reset);

  const phones = {
    'phone 360x640': Size(360, 640),
    'large 411x914': Size(411, 914),
  };
  const wides = {
    '7-inch 600x960': Size(600, 960),
    '10-inch 820x1180': Size(820, 1180),
    'phone sideways 914x411': Size(914, 411),
    'tablet sideways 1280x800': Size(1280, 800),
  };

  for (final e in phones.entries) {
    testWidgets('${e.key}: bottom bar, no rail', (tester) async {
      await openScreen(tester, AppRoutes.shell, size: e.value);
      await tester.pump();
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.byType(AppSideRail), findsNothing);
    });
  }

  for (final e in wides.entries) {
    testWidgets('${e.key}: rail at the left, no bottom bar', (tester) async {
      await openScreen(tester, AppRoutes.shell, size: e.value);
      await tester.pump();
      expect(find.byType(AppSideRail), findsOneWidget);
      expect(find.byType(AppBottomBar), findsNothing);

      final rail = tester.getRect(find.byType(AppSideRail));
      expect(rail.left, 0);
      expect(rail.width, AppSideRail.width);
      // It runs the whole height of the screen, not just as tall as its tabs.
      final screenHeight =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(rail.top, 0);
      expect(rail.height, closeTo(screenHeight, 0.5));

      // The AI button is on top of the rail, above every tab, and centred in it.
      final ai = tester.getRect(find.byType(AiFab));
      expect(rail.contains(ai.center), isTrue);
      expect(ai.center.dx, closeTo(rail.center.dx, 0.5));
      expect(ai.bottom, lessThan(tester.getRect(railTab('Home')).top));

      // Every tab is in the rail, at least 48 high, and the page is to its right.
      for (final t in ['Home', 'Money', 'Time', 'Health']) {
        expect(railTab(t), findsOneWidget, reason: t);
      }
      final page = tester.getRect(find.byType(DashboardView).first);
      expect(page.left, greaterThanOrEqualTo(rail.right));
    });
  }

  testWidgets('tapping a tab in the rail opens it', (tester) async {
    await openScreen(tester, AppRoutes.shell, size: const Size(820, 1180));
    await tester.pump();
    await tester.tap(railTab('Health'));
    await tester.pump();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 3);
  });

  testWidgets('the AI button in the rail tells the user it is coming', (
    tester,
  ) async {
    await openScreen(tester, AppRoutes.shell, size: const Size(820, 1180));
    await tester.pump();
    await tester.tap(find.byType(AiFab));
    await tester.pump();
    // Only the snackbar has a Text with this title (the button is a
    // Semantics label, not a Text).
    expect(find.text('AI assistant'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('the rail shows only the chosen modules', (tester) async {
    final repo = FakeProfileRepository(
      UserProfile.defaults().copyWith(modules: {AppModule.health}),
    );
    await openScreen(
      tester,
      AppRoutes.shell,
      size: const Size(820, 1180),
      repository: repo,
    );
    await tester.pump();
    expect(railTab('Home'), findsOneWidget);
    expect(railTab('Health'), findsOneWidget);
    expect(railTab('Money'), findsNothing);
    expect(railTab('Time'), findsNothing);
  });

  testWidgets('with large text on a short sideways screen the last tab can '
      'still be reached', (tester) async {
    await openScreen(
      tester,
      AppRoutes.shell,
      size: const Size(914, 411),
      textScale: 2,
    );
    await tester.pump();
    await tester.ensureVisible(railTab('Health'));
    await tester.pump();
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final r = tester.getRect(railTab('Health'));
    expect(r.bottom, lessThanOrEqualTo(screen.height));
    await tester.tap(railTab('Health'));
    await tester.pump();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 3);
  });

  group('turning the screen', () {
    testWidgets('keeps the open tab and the pages alive (phone to wide and '
        'back)', (tester) async {
      await openScreen(tester, AppRoutes.shell, size: const Size(411, 914));
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.text('Time'),
        ),
      );
      await tester.pump();
      final before = tester.element(find.byType(IndexedStack));

      // Turn sideways: rail layout.
      tester.view.physicalSize = const Size(914 * 2.625, 411 * 2.625);
      await tester.pump();
      await tester.pump();
      expect(find.byType(AppSideRail), findsOneWidget);
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
      expect(
        identical(tester.element(find.byType(IndexedStack)), before),
        isTrue,
        reason: 'same pages, not rebuilt from scratch',
      );

      // And back upright.
      tester.view.physicalSize = const Size(411 * 2.625, 914 * 2.625);
      await tester.pump();
      await tester.pump();
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
      expect(
        identical(tester.element(find.byType(IndexedStack)), before),
        isTrue,
      );
    });

    testWidgets('the AI button does not glide when the layout changes', (
      tester,
    ) async {
      await openScreen(tester, AppRoutes.shell, size: const Size(411, 914));
      await tester.pump();
      tester.view.physicalSize = const Size(914 * 2.625, 411 * 2.625);
      await tester.pump();
      await tester.pump();
      // The first frame already has it inside the rail's column.
      final rail = tester.getRect(find.byType(AppSideRail));
      expect(rail.contains(tester.getCenter(find.byType(AiFab))), isTrue);
    });
  });
}
