import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/finance/data/finance_repositories_impl.dart';
import 'package:lifeos/features/finance/data/transaction_repository_impl.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/finance_use_cases.dart';
import 'package:lifeos/features/finance/domain/report_math.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/domain/transaction_use_cases.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

void main() {
  final now = DateTime.utc(2026, 12, 13, 10);
  final clock = UserClock(TimezoneServiceImpl(), 'Asia/Dhaka', now: () => now);

  late AppDatabase db;
  late TransactionRepositoryImpl txs;
  late AddTransaction addTx;
  late AddTransfer addTransfer;
  late Account bkash;
  late Account cash;
  late Account usd;
  late Category food;
  late Category rent;
  late Category salary;
  late Category gift;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final accounts = AccountRepositoryImpl(db.accountDao);
    final categories = CategoryRepositoryImpl(db.categoryDao);
    txs = TransactionRepositoryImpl(db);
    addTx = AddTransaction(txs, accounts, categories, () => now);
    addTransfer = AddTransfer(txs, accounts, categories, () => now);
    Future<Account> acc(String n, Currency c) => AddAccount(accounts)(
      AccountDraft(name: n, type: AccountType.cash, currency: c),
    );
    bkash = await acc('bKash', Currencies.bdt);
    cash = await acc('Cash', Currencies.bdt);
    usd = await acc('PayPal', Currencies.byCode('USD')!);
    Future<Category> cat(String n, CategoryType t) => AddCategory(categories)(
      CategoryDraft(
        name: n,
        type: t,
        iconKey: 'coffee',
        colorValue: 0xFF000000,
      ),
    );
    food = await cat('Food', CategoryType.expense);
    rent = await cat('Rent', CategoryType.expense);
    salary = await cat('Salary', CategoryType.income);
    gift = await cat('Gift', CategoryType.income);
  });
  tearDown(() => db.close());

  Future<void> add(
    TransactionType type,
    int amount,
    Category category, {
    Account? account,
    DateTime? at,
  }) => addTx(
    TransactionDraft(
      type: type,
      accountId: (account ?? bkash).id,
      categoryId: category.id,
      amountMinor: amount,
      occurredAt: at ?? now,
    ),
  );

  const dec = CalendarMonth(2026, 12);
  Future<List<CategorySpend>> totals(
    TransactionType type, {
    CalendarMonth month = dec,
  }) => txs
      .watchCategoryTotals(
        type: type,
        fromUtc: clock.startOfMonth(month),
        toUtc: clock.endOfMonth(month),
      )
      .first;

  int of(List<CategorySpend> l, String? cat, [String code = 'BDT']) => l
      .where((s) => s.categoryId == cat && s.currencyCode == code)
      .fold(0, (a, s) => a + s.spentMinor);

  group('totals per category', () {
    test('expenses add up per category', () async {
      await add(TransactionType.expense, 25000, food);
      await add(TransactionType.expense, 5000, food, account: cash);
      await add(TransactionType.expense, 1200000, rent);
      final l = await totals(TransactionType.expense);
      expect(of(l, food.id), 30000);
      expect(of(l, rent.id), 1200000);
    });

    test('incomes add up per category, apart from expenses', () async {
      await add(TransactionType.income, 5000000, salary);
      await add(TransactionType.income, 100000, gift);
      await add(TransactionType.expense, 999, food);
      final inc = await totals(TransactionType.income);
      expect(of(inc, salary.id), 5000000);
      expect(of(inc, gift.id), 100000);
      expect(of(inc, food.id), 0, reason: 'an expense is not income');
      final exp = await totals(TransactionType.expense);
      expect(of(exp, salary.id), 0);
      expect(of(exp, food.id), 999);
    });

    test('transfers appear in neither', () async {
      await addTransfer(
        TransferDraft(
          fromAccountId: bkash.id,
          toAccountId: cash.id,
          amountMinor: 700000,
          occurredAt: now,
        ),
      );
      expect(await totals(TransactionType.expense), isEmpty);
      expect(await totals(TransactionType.income), isEmpty);
    });

    test('currencies are kept apart', () async {
      await add(TransactionType.expense, 1000, food);
      await add(TransactionType.expense, 5, food, account: usd);
      final l = await totals(TransactionType.expense);
      expect(of(l, food.id, 'BDT'), 1000);
      expect(of(l, food.id, 'USD'), 5);
    });

    test('only the month asked for, by the user\'s midnight', () async {
      await add(
        TransactionType.expense,
        100,
        food,
        at: DateTime.utc(2026, 11, 30, 18, 10),
      ); // 00:10 Dec 1
      await add(
        TransactionType.expense,
        900,
        food,
        at: DateTime.utc(2026, 11, 30, 17, 50),
      ); // Nov 30
      expect(of(await totals(TransactionType.expense), food.id), 100);
      expect(
        of(
          await totals(
            TransactionType.expense,
            month: const CalendarMonth(2026, 11),
          ),
          food.id,
        ),
        900,
      );
    });

    test('deleted ones do not count', () async {
      final t = await addTx(
        TransactionDraft(
          type: TransactionType.expense,
          accountId: bkash.id,
          categoryId: food.id,
          amountMinor: 4000,
          occurredAt: now,
        ),
      );
      await DeleteTransaction(txs)(t.id);
      expect(await totals(TransactionType.expense), isEmpty);
    });

    test('asking for transfers is a mistake in the code', () {
      expect(
        () => txs.watchCategoryTotals(
          type: TransactionType.transfer,
          fromUtc: clock.startOfMonth(dec),
          toUtc: clock.endOfMonth(dec),
        ),
        throwsArgumentError,
      );
    });

    test('feeds the chart: top slices and shares add to 100', () async {
      for (var i = 0; i < 3; i++) {
        await add(TransactionType.expense, 1000, food);
      }
      await add(TransactionType.expense, 1000, rent);
      final b = CategoryBreakdown.of(
        await totals(TransactionType.expense),
        currencyCode: 'BDT',
      );
      expect(b.slices.map((s) => s.categoryId), [food.id, rent.id]);
      expect(b.slices.map((s) => s.percent), [75, 25]);
      expect(b.totalMinor, 4000);
    });

    test('updates when something is added', () async {
      final seen = <int>[];
      final sub = txs
          .watchCategoryTotals(
            type: TransactionType.expense,
            fromUtc: clock.startOfMonth(dec),
            toUtc: clock.endOfMonth(dec),
          )
          .listen((l) => seen.add(l.length));
      addTearDown(sub.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await add(TransactionType.expense, 100, food);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen.first, 0);
      expect(seen.last, 1);
    });
  });
}
