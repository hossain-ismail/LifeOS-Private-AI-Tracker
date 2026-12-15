import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/finance/presentation/user_context.dart';
import 'package:lifeos/features/settings/data/settings_repository_impl.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';

void main() {
  tearDown(Get.reset);

  group('the rule', () {
    test('Saturday unless the user chose otherwise', () {
      expect(WeekStart.defaultDay, DateTime.saturday);
      expect(WeekStart.parse(null), DateTime.saturday);
    });

    test('a saved day from 1 to 7 is used', () {
      for (var d = 1; d <= 7; d++) {
        expect(WeekStart.parse('$d'), d);
      }
    });

    test('a damaged setting falls back to Saturday, never breaks', () {
      for (final bad in ['0', '8', '-1', 'x', '', '1.5', '3 days']) {
        expect(WeekStart.parse(bad), DateTime.saturday, reason: '"$bad"');
      }
    });

    test('stray spaces around a valid day are tolerated', () {
      expect(WeekStart.parse(' 3 '), DateTime.wednesday);
    });

    test('the choices are all seven days, Saturday first, each once', () {
      expect(WeekStart.choices.first, DateTime.saturday);
      expect(WeekStart.choices.toSet(), {1, 2, 3, 4, 5, 6, 7});
      expect(WeekStart.choices, hasLength(7));
    });
  });

  group('saving it (a real database)', () {
    late AppDatabase db;
    late SettingsRepositoryImpl repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = SettingsRepositoryImpl(db.appSettingsDao);
    });
    tearDown(() => db.close());

    test('nothing saved gives Saturday', () async {
      expect(await WatchWeekStart(repo)().first, DateTime.saturday);
    });

    test('a chosen day is saved and read back', () async {
      await SetWeekStart(repo)(DateTime.monday);
      expect(await WatchWeekStart(repo)().first, DateTime.monday);
      expect(await repo.get(WeekStart.settingKey), '1');
    });

    test(
      'changing it again updates the one row, never adds a second',
      () async {
        await SetWeekStart(repo)(DateTime.monday);
        await SetWeekStart(repo)(DateTime.sunday);
        final rows = await db.select(db.appSettings).get();
        expect(
          rows.where((r) => r.settingKey == WeekStart.settingKey),
          hasLength(1),
        );
        expect(await WatchWeekStart(repo)().first, DateTime.sunday);
      },
    );

    test('two saves at once still leave one row', () async {
      await Future.wait([
        SetWeekStart(repo)(DateTime.tuesday),
        SetWeekStart(repo)(DateTime.wednesday),
      ]);
      final rows = await db.select(db.appSettings).get();
      expect(
        rows.where((r) => r.settingKey == WeekStart.settingKey),
        hasLength(1),
      );
    });

    test('the live value follows changes', () async {
      final seen = <int>[];
      final sub = WatchWeekStart(repo)().listen(seen.add);
      addTearDown(sub.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await SetWeekStart(repo)(DateTime.friday);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen.first, DateTime.saturday);
      expect(seen.last, DateTime.friday);
    });

    test('a day that is not a day is refused and nothing is saved', () async {
      expect(() => SetWeekStart(repo)(0), throwsArgumentError);
      expect(() => SetWeekStart(repo)(8), throwsArgumentError);
      expect(await repo.get(WeekStart.settingKey), isNull);
    });

    test('other settings are left alone', () async {
      await repo.set('something_else', 'keep');
      await SetWeekStart(repo)(DateTime.monday);
      expect(await repo.get('something_else'), 'keep');
    });
  });

  group('in Settings', () {
    Future<void> settle(WidgetTester tester) async =>
        tester.pumpAndSettle(const Duration(milliseconds: 100));

    testWidgets('shows Saturday until changed', (tester) async {
      await openScreen(tester, AppRoutes.settings);
      await settle(tester);
      expect(find.text('First day of the week'), findsOneWidget);
      expect(find.text('Saturday'), findsOneWidget);
    });

    testWidgets('picking Monday saves it and the app knows at once', (
      tester,
    ) async {
      final settings = FakeSettingsRepository();
      await openScreen(tester, AppRoutes.settings, settings: settings);
      await settle(tester);
      await tester.tap(find.text('First day of the week'));
      await settle(tester);
      // Seven days are offered.
      for (final day in [
        'Saturday',
        'Sunday',
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
      ]) {
        expect(find.text(day), findsWidgets, reason: day);
      }
      await tester.tap(find.text('Monday').last);
      await settle(tester);
      expect(settings.values[WeekStart.settingKey], '1');
      expect(Get.find<UserContext>().weekStart.value, DateTime.monday);
      expect(find.text('Monday'), findsOneWidget, reason: 'now on the row');
    });

    testWidgets('a saved choice shows when the screen opens', (tester) async {
      final settings = FakeSettingsRepository()
        ..values[WeekStart.settingKey] = '7';
      await openScreen(tester, AppRoutes.settings, settings: settings);
      await settle(tester);
      expect(find.text('Sunday'), findsOneWidget);
    });

    testWidgets('in Bengali', (tester) async {
      await openScreen(
        tester,
        AppRoutes.settings,
        phoneLocale: const Locale('bn', 'BD'),
      );
      await settle(tester);
      expect(find.text('সপ্তাহের প্রথম দিন'), findsOneWidget);
      expect(find.text('শনিবার'), findsOneWidget);
    });
  });
}
