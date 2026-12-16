import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/settings/data/change_currency_impl.dart';
import 'package:lifeos/features/settings/domain/change_currency.dart';

import '../support/open_screen.dart';

class _Fake implements ChangeCurrency {
  final List<String> asked = [];

  @override
  Future<void> call(Currency to) async => asked.add(to.code);
}

void main() {
  tearDown(Get.reset);

  group('the stored amounts', () {
    late AppDatabase db;

    Future<void> run(String sql) => db.customStatement(sql);

    Future<List<Object?>> column(String sql) async => [
      for (final row in await db.customSelect(sql).get()) row.data.values.first,
    ];

    const base = "created_at, updated_at";
    const at = "'2026-12-01T00:00:00.000Z', '2026-12-01T00:00:00.000Z'";

    Currency money(String code) => Currencies.byCode(code)!;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.ensureOpen();
      await run(
        'INSERT INTO user_profile (id, $base, currency_code, timezone_id, '
        "language_code, enabled_modules) VALUES ('p', $at, 'BDT', "
        "'Asia/Dhaka', 'en', 'money')",
      );
      for (final (id, code, opening) in [
        ('taka', 'BDT', -150),
        ('dollar', 'USD', 1250),
      ]) {
        await run(
          'INSERT INTO accounts (id, $base, name, type, currency_code, '
          "opening_balance_minor) VALUES ('$id', $at, '$id', 'cash', "
          "'$code', $opening)",
        );
      }
      for (final (id, account, amount) in [
        ('t1', 'taka', 50049),
        ('t2', 'taka', 40),
        ('t3', 'dollar', 1299),
      ]) {
        await run(
          'INSERT INTO transactions (id, $base, account_id, type, '
          "amount_minor, occurred_at) VALUES ('$id', $at, '$account', "
          "'expense', $amount, '2026-12-01T00:00:00.000Z')",
        );
        await run(
          'INSERT INTO transaction_items (id, $base, transaction_id, name, '
          "amount_minor) VALUES ('i$id', $at, '$id', 'x', $amount)",
        );
      }
      await run(
        'INSERT INTO budgets (id, $base, amount_minor, period, currency_code, '
        "start_date) VALUES ('b', $at, 1200000, 'monthly', 'BDT', "
        "'2026-12-01')",
      );
      for (final (id, metric, target, code) in [
        ('save', 'saving', 500000, "'BDT'"),
        ('study', 'timeLogged', 120, 'NULL'),
      ]) {
        await run(
          'INSERT INTO goals (id, $base, metric, period, target_value, '
          "currency_code, start_date) VALUES ('$id', $at, '$metric', "
          "'monthly', $target, $code, '2026-12-01')",
        );
      }
    });

    tearDown(() => db.close());

    Future<List<Object?>> all() async => [
      ...await column('SELECT currency_code FROM user_profile'),
      ...await column(
        "SELECT currency_code || ' ' || opening_balance_minor FROM accounts "
        'ORDER BY id DESC',
      ),
      ...await column('SELECT amount_minor FROM transactions ORDER BY id'),
      ...await column('SELECT amount_minor FROM transaction_items ORDER BY id'),
      ...await column(
        "SELECT currency_code || ' ' || amount_minor FROM budgets",
      ),
      ...await column(
        "SELECT IFNULL(currency_code, '-') || ' ' || target_value FROM goals "
        'ORDER BY id',
      ),
    ];

    test('same decimals: only the currency changes, others are left', () async {
      await ChangeCurrencyImpl(db)(money('EUR'));
      expect(await all(), [
        'EUR',
        'EUR -150',
        'USD 1250',
        50049,
        40,
        1299,
        50049,
        40,
        1299,
        'EUR 1200000',
        'EUR 500000',
        '- 120',
      ]);
    });

    test('to yen the numbers stay, rounded, never to nothing', () async {
      await ChangeCurrencyImpl(db)(money('JPY'));
      expect(await all(), [
        'JPY',
        'JPY -2',
        'USD 1250',
        500,
        1,
        1299,
        500,
        1,
        1299,
        'JPY 12000',
        'JPY 5000',
        '- 120',
      ]);
      // And back: the same numbers in a currency with decimals.
      await ChangeCurrencyImpl(db)(money('BDT'));
      expect((await all()).sublist(0, 5), [
        'BDT',
        'BDT -200',
        'USD 1250',
        50000,
        100,
      ]);
    });

    test('choosing the same currency changes nothing', () async {
      final before = await all();
      await ChangeCurrencyImpl(db)(money('BDT'));
      expect(await all(), before);
    });
  });

  group('in Settings', () {
    Future<_Fake> open(WidgetTester tester) async {
      final fake = _Fake();
      await openScreen(tester, AppRoutes.settings, changeCurrency: fake);
      await tester.pumpAndSettle();
      return fake;
    }

    Future<void> pick(WidgetTester tester, String name) async {
      await tester.tap(find.text('Currency'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining(name),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(name));
      await tester.pumpAndSettle();
    }

    testWidgets('asks first, and Cancel changes nothing', (tester) async {
      final fake = await open(tester);
      await pick(tester, 'US dollar');
      expect(find.textContaining(r'৳500 will show as $500'), findsOneWidget);
      expect(find.textContaining('rounded'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(fake.asked, isEmpty);
    });

    testWidgets('warns about rounding, and Change changes', (tester) async {
      final fake = await open(tester);
      await pick(tester, 'Japanese yen');
      expect(find.textContaining('rounded'), findsOneWidget);
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(fake.asked, ['JPY']);
    });
  });
}
