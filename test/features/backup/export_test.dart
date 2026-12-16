import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/backup/domain/backup_files.dart';
import 'package:lifeos/features/backup/domain/backup_service.dart';
import 'package:lifeos/features/backup/domain/backup_store.dart';
import 'package:lifeos/features/backup/domain/csv.dart';
import 'package:lifeos/features/backup/presentation/spreadsheets.dart';
import 'package:lifeos/features/finance/domain/item_unit.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import '../health/fakes.dart';
import '../time/fakes.dart';

class _Store implements BackupStore {
  @override
  int get schemaVersion => 11;
  @override
  Future<Map<String, Object?>> dump() async => {};
  @override
  Future<void> restore(Map<String, Object?> tables) async {}
}

class _Files implements BackupFiles {
  String? name;
  String? type;
  Uint8List? bytes;

  @override
  Future<bool> save(
    String name,
    Uint8List bytes, {
    String mimeType = 'application/octet-stream',
  }) async {
    this.name = name;
    this.bytes = bytes;
    type = mimeType;
    return true;
  }

  @override
  Future<Uint8List?> pick() async => null;
}

void main() {
  tearDown(Get.reset);

  group('the file', () {
    String text(List<List<String>> rows) =>
        utf8.decode(Csv.encode(rows).sublist(3));

    test('marked as UTF-8 for Excel', () {
      expect(Csv.encode([]).sublist(0, 3), [0xEF, 0xBB, 0xBF]);
    });
    test('commas, quotes and new lines are quoted', () {
      expect(
        text([
          ['a,b', 'say "hi"', 'two\nlines', 'চা'],
        ]),
        '"a,b","say ""hi""","two\nlines",চা\r\n',
      );
    });
    test('typed text cannot run as a formula', () {
      expect(
        text([
          ['=1+1', '+88', '-5', '@x', '5-1'],
        ]),
        "'=1+1,'+88,'-5,'@x,5-1\r\n",
      );
    });
  });

  late _Files files;

  Future<void> open(
    WidgetTester tester, {
    FakeTransactionRepository? transactions,
    FakeAccountRepository? accounts,
    FakeTimeRepository? time,
    FakeHealthRepository? health,
  }) async {
    files = _Files();
    Get.put(BackupService(_Store(), now: () => DateTime(2026, 12, 13)));
    Get.put<BackupFiles>(files);
    await openScreen(
      tester,
      AppRoutes.backup,
      accounts: accounts,
      transactions: transactions,
      timeEntries: time,
      health: health,
    );
    await tester.pumpAndSettle();
  }

  Future<List<List<String>>> rows(WidgetTester tester, SheetKind kind) async =>
      (await tester.runAsync(
        () => const Spreadsheets().rows(kind, AppLanguage.english),
      ))!;

  testWidgets('money: oldest first, plain numbers, items', (tester) async {
    final accounts = FakeAccountRepository.sample();
    Transaction tx(
      int day,
      int minor, {
      List<TransactionItem> items = const [],
    }) => Transaction(
      id: 't$day',
      type: TransactionType.expense,
      accountId: 'a1',
      categoryId: 'c-food',
      amountMinor: minor,
      direction: null,
      occurredAt: DateTime.utc(2026, 12, day, 8, 30),
      note: 'lunch',
      transferGroupId: null,
      source: TransactionSource.manual,
      items: items,
    );
    await open(
      tester,
      accounts: accounts,
      transactions: FakeTransactionRepository(accounts, [
        tx(12, 123450),
        tx(
          10,
          4500,
          items: const [
            TransactionItem(
              name: 'egg',
              quantityMilli: 4000,
              unit: ItemUnit.pcs,
              amountMinor: 4500,
            ),
          ],
        ),
      ]),
    );
    final sheet = await rows(tester, SheetKind.money);
    expect(sheet.first, [
      'Date',
      'Time',
      'Type',
      'Account',
      'Category',
      'Amount',
      'Currency',
      'Note',
      'Items',
    ]);
    expect(sheet[1].sublist(0, 8), [
      '2026-12-10',
      '2:30 PM',
      'Expense',
      'bKash',
      'Food',
      '45',
      'BDT',
      'lunch',
    ]);
    expect(sheet[1][8], startsWith('egg 4 '));
    expect(sheet[1][8], endsWith('= 45'));
    expect(sheet[2][5], '1234.50');
  });

  testWidgets('time and health', (tester) async {
    await open(
      tester,
      time: FakeTimeRepository([
        TimeEntry(
          id: 'e',
          categoryId: 'k-learning',
          topic: 'Kotlin',
          minutes: 90,
          day: const CalendarDay(2026, 12, 9),
          note: null,
        ),
      ]),
      health: FakeHealthRepository([
        BpRecord(
          id: 'b',
          recordedAt: DateTime.utc(2026, 12, 11, 3),
          note: null,
          systolic: 120,
          diastolic: 80,
          pulse: 70,
        ),
      ]),
    );
    expect((await rows(tester, SheetKind.time))[1], [
      '2026-12-09',
      'Learning',
      'Kotlin',
      '90',
      '',
    ]);
    final health = await rows(tester, SheetKind.health);
    expect(health, hasLength(2));
    expect(health[1], [
      '2026-12-11',
      '9:00 AM',
      'Blood pressure',
      '120/80',
      '70 bpm',
      '',
    ]);
  });

  testWidgets('health rows are in time order, whatever their kind', (
    tester,
  ) async {
    BpRecord bp(int day) => BpRecord(
      id: 'b$day',
      recordedAt: DateTime.utc(2026, 12, day, 3),
      note: null,
      systolic: 120,
      diastolic: 80,
    );
    await open(tester, health: FakeHealthRepository([bp(12), bp(8), bp(10)]));
    final health = await rows(tester, SheetKind.health);
    expect(health.skip(1).map((r) => r.first), [
      '2026-12-08',
      '2026-12-10',
      '2026-12-12',
    ]);
  });

  testWidgets('an archived account keeps its name', (tester) async {
    final accounts = FakeAccountRepository.sample();
    await open(
      tester,
      accounts: accounts,
      transactions: FakeTransactionRepository(accounts, [
        Transaction(
          id: 'old',
          type: TransactionType.expense,
          accountId: 'a4',
          categoryId: null,
          amountMinor: 100,
          direction: null,
          occurredAt: DateTime.utc(2026, 12, 1, 6),
          note: null,
          transferGroupId: null,
          source: TransactionSource.manual,
          items: const [],
        ),
      ]),
    );
    expect((await rows(tester, SheetKind.money))[1][3], 'Old wallet');
  });

  testWidgets('a row on the screen saves that sheet', (tester) async {
    final accounts = FakeAccountRepository.sample();
    await open(
      tester,
      accounts: accounts,
      transactions: FakeTransactionRepository.sample(accounts),
    );
    await tester.ensureVisible(find.text('Money'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Money'));
    await tester.pumpAndSettle();
    expect(files.name, startsWith('lifeos-money-'));
    expect(files.name, endsWith('.csv'));
    expect(files.type, 'text/csv');
    expect(find.text('File saved.'), findsOneWidget);
  });

  testWidgets('nothing to export: no file', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.text('Health'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health'));
    await tester.pumpAndSettle();
    expect(files.name, isNull);
    expect(find.text('There is nothing to export yet.'), findsOneWidget);
  });
}
