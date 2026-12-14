import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/ai_fab.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/shell/shell_controller.dart';
import 'package:lifeos/app/shell/shell_tab.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../../features/profile/fakes.dart';
import '../../support/open_screen.dart';

/// A tab on the bar (not the page title with the same word).
Finder barItem(String label) =>
    find.descendant(of: find.byType(AppBottomBar), matching: find.text(label));

/// A repository whose profile arrives only when the test says so.
class _LateRepository extends FakeProfileRepository {
  _LateRepository(super.saved);

  final arrive = Completer<void>();

  @override
  Stream<UserProfile?> watch() async* {
    await arrive.future;
    yield* super.watch();
  }
}

UserProfile profileWith(Set<AppModule> modules) =>
    UserProfile.defaults().copyWith(modules: modules);

void main() {
  tearDown(Get.reset);

  group('ShellTab.forModules', () {
    test('Home is always first, then Money, Time, Health in that order', () {
      expect(ShellTab.forModules(AppModule.main), [
        ShellTab.home,
        ShellTab.money,
        ShellTab.time,
        ShellTab.health,
      ]);
    });

    test('only the modules that are on get a tab', () {
      expect(ShellTab.forModules({AppModule.time}), [
        ShellTab.home,
        ShellTab.time,
      ]);
      expect(ShellTab.forModules({AppModule.health, AppModule.money}), [
        ShellTab.home,
        ShellTab.money,
        ShellTab.health,
      ]);
    });

    test('Medicines has no tab', () {
      expect(ShellTab.forModules({AppModule.money, AppModule.medicines}), [
        ShellTab.home,
        ShellTab.money,
      ]);
      expect(ShellTab.forModules({AppModule.medicines}), [ShellTab.home]);
    });
  });

  group('ShellController with a profile', () {
    late StreamController<UserProfile?> profile;
    late ShellController controller;

    setUp(() {
      profile = StreamController<UserProfile?>.broadcast();
      controller = ShellController(profile: profile.stream)..onInit();
    });

    tearDown(() async {
      controller.onClose();
      await profile.close();
    });

    test('is not ready until the first profile arrives', () async {
      expect(controller.ready.value, isFalse);

      profile.add(profileWith({AppModule.money}));
      await pumpEventQueue();

      expect(controller.ready.value, isTrue);
      expect(controller.tabs, [ShellTab.home, ShellTab.money]);
    });

    test('without any profile the shell shows every main module', () async {
      profile.add(null);
      await pumpEventQueue();

      expect(controller.ready.value, isTrue);
      expect(controller.tabs, ShellTab.forModules(AppModule.defaults));
    });

    test('a controller with no profile source is ready at once', () {
      final plain = ShellController();
      expect(plain.ready.value, isTrue);
      expect(plain.tabs, ShellTab.forModules(AppModule.defaults));
    });

    test('the tabs follow the profile as it changes', () async {
      profile.add(profileWith({AppModule.money}));
      await pumpEventQueue();
      expect(controller.tabs, [ShellTab.home, ShellTab.money]);

      profile.add(profileWith({AppModule.time, AppModule.health}));
      await pumpEventQueue();
      expect(controller.tabs, [ShellTab.home, ShellTab.time, ShellTab.health]);
    });

    test('an open tab that is switched off falls back to Home', () async {
      profile.add(profileWith(AppModule.main));
      await pumpEventQueue();
      controller.select(ShellTab.time);
      expect(controller.currentTab.value, ShellTab.time);

      profile.add(profileWith({AppModule.money, AppModule.health}));
      await pumpEventQueue();

      expect(controller.currentTab.value, ShellTab.home);
    });

    test('an open tab that stays on is kept', () async {
      profile.add(profileWith(AppModule.main));
      await pumpEventQueue();
      controller.select(ShellTab.health);

      profile.add(profileWith({AppModule.money, AppModule.health}));
      await pumpEventQueue();

      expect(controller.currentTab.value, ShellTab.health);
    });

    test('selecting a tab that is not on the bar does nothing', () async {
      profile.add(profileWith({AppModule.money}));
      await pumpEventQueue();

      controller.select(ShellTab.health);

      expect(controller.currentTab.value, ShellTab.home);
    });

    test('after the controller closes, profile changes are ignored', () async {
      profile.add(profileWith({AppModule.money}));
      await pumpEventQueue();

      controller.onClose();
      profile.add(profileWith(AppModule.main));
      await pumpEventQueue();

      expect(controller.tabs, [ShellTab.home, ShellTab.money]);
    });
  });

  group('the bottom bar', () {
    /// The centre of each tab label, and of the AI button.
    ({List<double> left, List<double> right, double ai}) layout(
      WidgetTester tester,
      List<String> labels,
    ) {
      final ai = tester.getCenter(find.byType(AiFab)).dx;
      final left = <double>[];
      final right = <double>[];
      for (final label in labels) {
        final x = tester.getCenter(barItem(label)).dx;
        (x < ai ? left : right).add(x);
      }
      return (left: left, right: right, ai: ai);
    }

    Future<void> openWith(
      WidgetTester tester,
      Set<AppModule> modules, {
      Locale phoneLocale = const Locale('en', 'US'),
    }) async {
      await openScreen(
        tester,
        AppRoutes.shell,
        repository: FakeProfileRepository(profileWith(modules)),
        phoneLocale: phoneLocale,
      );
      await tester.pump();
    }

    testWidgets('four tabs: two each side of the AI button', (tester) async {
      await openWith(tester, AppModule.main);
      final l = layout(tester, ['Home', 'Money', 'Time', 'Health']);
      expect(l.left.length, 2);
      expect(l.right.length, 2);
    });

    testWidgets('three tabs: two on the left, one on the right', (
      tester,
    ) async {
      await openWith(tester, {AppModule.money, AppModule.time});
      final l = layout(tester, ['Home', 'Money', 'Time']);
      expect(l.left.length, 2);
      expect(l.right.length, 1);
      expect(barItem('Health'), findsNothing);
    });

    testWidgets('two tabs: one each side of the AI button', (tester) async {
      await openWith(tester, {AppModule.health});
      final l = layout(tester, ['Home', 'Health']);
      expect(l.left.length, 1);
      expect(l.right.length, 1);
      expect(barItem('Money'), findsNothing);
      expect(barItem('Time'), findsNothing);
    });

    for (final entry in {
      '4 tabs': AppModule.main,
      '3 tabs': {AppModule.money, AppModule.time},
      '2 tabs': {AppModule.health},
    }.entries) {
      testWidgets('the AI button is exactly in the middle (${entry.key})', (
        tester,
      ) async {
        await openWith(tester, entry.value);
        final ai = tester.getCenter(find.byType(AiFab)).dx;
        expect(ai, closeTo(411 / 2, 0.5));
      });
    }

    testWidgets('Medicines on adds no tab', (tester) async {
      await openWith(tester, {AppModule.money, AppModule.medicines});
      expect(barItem('Medicines'), findsNothing);
      layout(tester, ['Home', 'Money']);
    });

    testWidgets('every tab is a proper tap target', (tester) async {
      await openWith(tester, AppModule.main);
      for (final label in ['Home', 'Money', 'Time', 'Health']) {
        final rect = tester.getRect(
          find
              .ancestor(of: barItem(label), matching: find.byType(InkWell))
              .first,
        );
        expect(rect.height, greaterThanOrEqualTo(48), reason: label);
        expect(rect.width, greaterThanOrEqualTo(48), reason: label);
      }
    });

    testWidgets('in Bengali the same tabs show, in Bengali', (tester) async {
      await openWith(tester, {
        AppModule.money,
        AppModule.health,
      }, phoneLocale: const Locale('bn', 'BD'));
      for (final label in ['হোম', 'অর্থ', 'স্বাস্থ্য']) {
        expect(barItem(label), findsOneWidget, reason: label);
      }
      expect(barItem('সময়'), findsNothing);
    });
  });

  group('waiting for the profile', () {
    testWidgets('nothing flashes before the profile arrives, and the AI '
        'button never glides in', (tester) async {
      final late = _LateRepository(profileWith({AppModule.money}));
      await openScreen(tester, AppRoutes.shell, repository: late);
      await tester.pump(const Duration(milliseconds: 100));

      // Not ready: no bar, no button, no tabs.
      expect(find.byType(AppBottomBar), findsNothing);
      expect(find.byType(AiFab), findsNothing);

      late.arrive.complete();
      // The profile takes a frame or two to reach the screen. Wait until the
      // button is first drawn; that frame is where a glide would start.
      for (var i = 0; i < 6 && find.byType(AiFab).evaluate().isEmpty; i++) {
        await tester.pump();
      }

      // From that very first frame the button is in the middle, and it stays
      // there for the next half second (it does not slide from the corner).
      for (var i = 0; i < 10; i++) {
        expect(find.byType(AiFab), findsOneWidget, reason: 'frame $i');
        expect(
          tester.getCenter(find.byType(AiFab)).dx,
          closeTo(411 / 2, 0.5),
          reason: 'frame $i',
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      // And the bar is already the right one: Home and Money only.
      expect(barItem('Home'), findsOneWidget);
      expect(barItem('Money'), findsOneWidget);
      expect(barItem('Time'), findsNothing);
      expect(barItem('Health'), findsNothing);
    });
  });

  group('choosing a tab', () {
    testWidgets('shows the matching page, even when a tab in between is off', (
      tester,
    ) async {
      await openScreen(
        tester,
        AppRoutes.shell,
        repository: FakeProfileRepository(
          profileWith({AppModule.money, AppModule.health}),
        ),
      );
      await tester.pump();

      // The bar is Home, Money, Health. The third page must be Health's.
      await tester.tap(barItem('Health'));
      await tester.pump();

      final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
      expect(stack.index, 2);
      final shown = stack.children[stack.index!];
      expect(shown.key, const ValueKey(ShellTab.health));
    });

    testWidgets('changing modules while the app runs updates the bar', (
      tester,
    ) async {
      final repo = await openScreen(tester, AppRoutes.shell);
      await tester.pump();
      expect(barItem('Time'), findsOneWidget);

      await repo.save(profileWith({AppModule.money}));
      await tester.pump();
      await tester.pump();

      expect(barItem('Time'), findsNothing);
      expect(barItem('Health'), findsNothing);
      expect(barItem('Money'), findsOneWidget);
    });

    testWidgets('a tab that is switched off while open sends the user Home', (
      tester,
    ) async {
      final repo = await openScreen(tester, AppRoutes.shell);
      await tester.pump();
      await tester.tap(barItem('Time'));
      await tester.pump();

      await repo.save(profileWith({AppModule.money, AppModule.health}));
      await tester.pump();
      await tester.pump();

      final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
      expect(stack.index, 0);
    });
  });
}
