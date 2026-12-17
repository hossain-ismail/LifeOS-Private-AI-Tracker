import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/ai_fab.dart';
import 'package:lifeos/app/shell/shell_controller.dart';
import 'package:lifeos/app/shell/shell_tab.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/theme/app_colors.dart';
import 'package:lifeos/app/shell/placeholder_tab.dart';

/// These tests are about the phone layout (bottom bar), so use a phone-sized
/// window. The wide layout is tested in shell_rail_test.dart.
void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(411 * 2.625, 914 * 2.625);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

void main() {
  group('back button', backButtonTests);
  tearDown(Get.reset);

  Finder tabLabel(String label) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
  );

  testWidgets('shows the four tabs and the centre AI button', (tester) async {
    phone(tester);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

    for (final label in ['Home', 'Money', 'Time', 'Health', 'AI assistant']) {
      expect(tabLabel(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('opens on Home and switches tab when tapped', (tester) async {
    phone(tester);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

    // The Home placeholder is the visible one.
    expect(find.widgetWithText(PlaceholderTab, 'Home'), findsOneWidget);

    await tester.tap(tabLabel('Money'));
    await tester.pump();

    final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
    expect(stack.index, 1);
  });

  testWidgets('keeps every tab alive when switching', (tester) async {
    phone(tester);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

    expect(find.byType(PlaceholderTab, skipOffstage: false), findsNWidgets(4));
    await tester.tap(tabLabel('Health'));
    await tester.pump();
    expect(find.byType(PlaceholderTab, skipOffstage: false), findsNWidgets(4));
  });

  testWidgets('AI button rises above the top line of the bar', (tester) async {
    phone(tester);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

    final bar = tester.getRect(find.byType(AppBottomBar));
    final button = tester.getRect(tabLabel('AI assistant'));

    // It straddles the bar's top line: part above it, most of it below it.
    expect(button.top, lessThan(bar.top));
    expect(button.bottom, greaterThan(bar.top));
    expect(button.center.dy, greaterThan(bar.top));
    // And it is centred horizontally.
    expect(button.center.dx, closeTo(bar.center.dx, 0.5));
  });

  testWidgets('AI button has a ring in the page colour, as in the design', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    phone(tester);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

    final ring = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(AiFab),
            matching: find.byType(Container),
          ),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color)
        .whereType<Color>();
    expect(ring, contains(AppColors.lightBackground));
    expect(AppColors.lightBackground, const Color(0xFFF6FBF7));
  });

  testWidgets(
    'with a Bengali phone the tabs and the AI button are in Bengali',
    (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('bn', 'BD');
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      phone(tester);
      await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

      for (final label in ['হোম', 'অর্থ', 'সময়', 'স্বাস্থ্য', 'এআই সহকারী']) {
        expect(tabLabel(label), findsOneWidget, reason: label);
      }
      // And none of the English labels is left behind.
      for (final label in ['Home', 'Money', 'Time', 'Health', 'AI assistant']) {
        expect(tabLabel(label), findsNothing, reason: label);
      }

      await tester.tap(tabLabel('এআই সহকারী'));
      await tester.pump();
      expect(find.text('শীঘ্রই আসছে'), findsWidgets);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    },
  );

  testWidgets('AI button tells the user it is coming', (tester) async {
    phone(tester);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));

    await tester.tap(tabLabel('AI assistant'));
    await tester.pump();

    // Only the snackbar has a Text with this title (the button is a Semantics
    // label, not a Text), so this fails if the snackbar does not appear.
    expect(find.text('AI assistant'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}

void backButtonTests() {
  tearDown(Get.reset);

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('back from another tab goes Home, then asks before closing', (
    tester,
  ) async {
    phone(tester);
    var closed = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') closed++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));
    await tester.pumpAndSettle();
    final shell = Get.find<ShellController>();

    shell.select(ShellTab.health);
    await tester.pump();
    await pressBack(tester);
    expect(shell.currentTab.value, ShellTab.home);
    expect(find.text('Close LifeOS?'), findsNothing);
    expect(closed, 0);

    await pressBack(tester);
    expect(find.text('Close LifeOS?'), findsOneWidget);
    expect(closed, 0);

    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.text('Close LifeOS?'), findsNothing);
    expect(closed, 0);

    // Tapping outside the dialog means "stay", not "close".
    await pressBack(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Close LifeOS?'), findsNothing);
    expect(closed, 0);

    await pressBack(tester);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(closed, 1);
  });
}
