import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/finance/data/budget_repository_impl.dart';
import 'package:lifeos/features/finance/data/finance_repositories_impl.dart';
import 'package:lifeos/features/finance/data/transaction_repository_impl.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/budget.dart';
import 'package:lifeos/features/finance/domain/budget_status.dart';
import 'package:lifeos/features/finance/domain/budget_use_cases.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/finance_rules.dart';
import 'package:lifeos/features/finance/domain/finance_use_cases.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/domain/transaction_use_cases.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

void main() {
  final now = DateTime.utc(2026, 12, 13, 10);
  final clock = UserClock(TimezoneServiceImpl(), 'Asia/Dhaka', now: () => now);
  const today = CalendarDay(2026, 12, 13);

  late AppDatabase db;
  late BudgetRepositoryImpl budgets;
  late TransactionRepositoryImpl txs;
  late CategoryRepositoryImpl categories;
  late AddBudget addBudget;
  late AddTransaction addTx;
  late Account bkash;
  late Account usd;
  late Category food;
  late Category rent;
  late Category salary;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    budgets = BudgetRepositoryImpl(db.budgetDao);
    txs = TransactionRepositoryImpl(db);
    categories = CategoryRepositoryImpl(db.categoryDao);
    final accounts = AccountRepositoryImpl(db.accountDao);
    addBudget = AddBudget(budgets, categories);
    addTx = AddTransaction(txs, accounts, categories, () => now);

    bkash = await AddAccount(accounts)(
      const AccountDraft(
        name: 'bKash',
        type: AccountType.mobile,
        currency: Currencies.bdt,
      ),
    );
    usd = await AddAccount(accounts)(
      AccountDraft(
        name: 'PayPal',
        type: AccountType.other,
        currency: Currencies.byCode('USD')!,
      ),
    );
    final addCategory = AddCategory(categories);
    Future<Category> cat(String name, CategoryType type) => addCategory(
      CategoryDraft(
        name: name,
        type: type,
        iconKey: 'coffee',
        colorValue: 0xFF000000,
      ),
    );
    food = await cat('Food', CategoryType.expense);
    rent = await cat('Rent', CategoryType.expense);
    salary = await cat('Salary', CategoryType.income);
  });
  tearDown(() => db.close());

  BudgetDraft draft({
    String? category,
    int amount = 1000000,
    BudgetPeriod period = BudgetPeriod.monthly,
    String currency = 'BDT',
  }) => BudgetDraft(
    categoryId: category,
    amountMinor: amount,
    period: period,
    currencyCode: currency,
    startDay: today,
  );

  Future<void> expense(
    int amount, {
    Account? account,
    Category? category,
    DateTime? at,
  }) => addTx(
    TransactionDraft(
      type: TransactionType.expense,
      accountId: (account ?? bkash).id,
      categoryId: (category ?? food).id,
      amountMinor: amount,
      occurredAt: at ?? now,
    ),
  );

  Future<void> expectError(Future<Object?> action, FinanceError error) async {
    try {
      await action;
      fail('expected $error');
    } on FinanceException catch (e) {
      expect(e.error, error);
    }
  }

  PeriodRange monthOf(CalendarDay day) => BudgetPeriods.containing(
    BudgetPeriod.monthly,
    day,
    clock,
    weekStart: DateTime.saturday,
  );

  group('saving budgets', () {
    test('a budget is saved with all its details', () async {
      final b = await addBudget(draft(category: food.id, amount: 500000));
      expect(b.categoryId, food.id);
      expect(b.amountMinor, 500000);
      expect(b.period, BudgetPeriod.monthly);
      expect(b.currencyCode, 'BDT');
      expect(b.startDay, today);
      expect(b.isTotal, isFalse);
    });

    test('a budget on all spending has no category', () async {
      final b = await addBudget(draft());
      expect(b.isTotal, isTrue);
      expect(b.categoryId, isNull);
    });

    test('the same thing can have a monthly and a weekly budget', () async {
      await addBudget(draft(category: food.id));
      await addBudget(draft(category: food.id, period: BudgetPeriod.weekly));
      expect(await budgets.getAll(), hasLength(2));
    });

    test('the same category and period twice is refused', () async {
      await addBudget(draft(category: food.id));
      await expectError(
        addBudget(draft(category: food.id, amount: 1)),
        FinanceError.budgetExists,
      );
      await addBudget(draft());
      await expectError(addBudget(draft()), FinanceError.budgetExists);
      expect(await budgets.getAll(), hasLength(2));
    });

    test(
      'the same category in another currency is a different budget',
      () async {
        await addBudget(draft(category: food.id));
        await addBudget(draft(category: food.id, currency: 'USD'));
        expect(await budgets.getAll(), hasLength(2));
      },
    );

    test('zero, negative and huge limits are refused', () async {
      await expectError(
        addBudget(draft(amount: 0)),
        FinanceError.amountNotPositive,
      );
      await expectError(
        addBudget(draft(amount: -5)),
        FinanceError.amountNotPositive,
      );
      await expectError(
        addBudget(draft(amount: 1000000000000)),
        FinanceError.amountTooLarge,
      );
      expect(await budgets.getAll(), isEmpty);
    });

    test(
      'an income category, a hidden category or a missing one is refused',
      () async {
        await expectError(
          addBudget(draft(category: salary.id)),
          FinanceError.categoryTypeMismatch,
        );
        await categories.update(rent.copyWith(archived: true));
        await expectError(
          addBudget(draft(category: rent.id)),
          FinanceError.categoryUnavailable,
        );
        await expectError(
          addBudget(draft(category: 'nope')),
          FinanceError.categoryUnavailable,
        );
      },
    );

    test('changing the limit changes only the limit', () async {
      final b = await addBudget(draft(category: food.id));
      await UpdateBudgetAmount(budgets)(b.id, 777700);
      final saved = (await budgets.byId(b.id))!;
      expect(saved.amountMinor, 777700);
      expect(saved.categoryId, food.id);
      expect(saved.period, BudgetPeriod.monthly);
    });

    test('a bad new limit is refused', () async {
      final b = await addBudget(draft());
      await expectError(
        UpdateBudgetAmount(budgets)(b.id, 0),
        FinanceError.amountNotPositive,
      );
      await expectError(
        UpdateBudgetAmount(budgets)('nope', 100),
        FinanceError.notFound,
      );
      expect((await budgets.byId(b.id))!.amountMinor, 1000000);
    });

    test('deleting hides it but keeps the row, and frees the place', () async {
      final b = await addBudget(draft(category: food.id));
      await DeleteBudget(budgets)(b.id);
      expect(await budgets.getAll(), isEmpty);
      expect(await budgets.byId(b.id), isNull);
      expect(await db.select(db.budgets).get(), hasLength(1));
      await addBudget(draft(category: food.id));
      expect(await budgets.getAll(), hasLength(1));
      await expectError(DeleteBudget(budgets)(b.id), FinanceError.notFound);
    });

    test('they come back oldest first and update live', () async {
      final seen = <int>[];
      final sub = budgets.watchAll().listen((l) => seen.add(l.length));
      addTearDown(sub.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await addBudget(draft());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen.first, 0);
      expect(seen.last, 1);
    });
  });

  group('what was spent', () {
    Future<List<CategorySpend>> spend(PeriodRange r) =>
        txs.spendByCategory(fromUtc: r.startUtc, toUtc: r.endUtc);

    test('adds up expenses per category and currency', () async {
      await expense(25000);
      await expense(5000);
      await expense(1200000, category: rent);
      await expense(1500, account: usd);
      final list = await spend(monthOf(today));
      int of(String? cat, String code) => list
          .where((s) => s.categoryId == cat && s.currencyCode == code)
          .fold(0, (a, s) => a + s.spentMinor);
      expect(of(food.id, 'BDT'), 30000);
      expect(of(rent.id, 'BDT'), 1200000);
      expect(of(food.id, 'USD'), 1500);
    });

    test('leaves out income and transfers', () async {
      await expense(1000);
      await addTx(
        TransactionDraft(
          type: TransactionType.income,
          accountId: bkash.id,
          categoryId: salary.id,
          amountMinor: 999999,
          occurredAt: now,
        ),
      );
      final list = await spend(monthOf(today));
      expect(list.fold(0, (a, s) => a + s.spentMinor), 1000);
    });

    test('leaves out deleted expenses and other months', () async {
      final gone = await addTx(
        TransactionDraft(
          type: TransactionType.expense,
          accountId: bkash.id,
          categoryId: food.id,
          amountMinor: 7777,
          occurredAt: now,
        ),
      );
      await DeleteTransaction(txs)(gone.id);
      await expense(100, at: DateTime.utc(2026, 11, 20, 8));
      expect(await spend(monthOf(today)), isEmpty);
    });

    test('a purchase at 00:10 on 1 December in Dhaka is December\'s', () async {
      await expense(100, at: DateTime.utc(2026, 11, 30, 18, 10));
      await expense(900, at: DateTime.utc(2026, 11, 30, 17, 50));
      final dec = await spend(monthOf(today));
      expect(dec.fold(0, (a, s) => a + s.spentMinor), 100);
    });

    test(
      'BudgetSpend counts only the budget\'s category and currency',
      () async {
        await expense(25000);
        await expense(1200000, category: rent);
        await expense(1500, account: usd);
        final list = await spend(monthOf(today));
        final foodBudget = Budget(
          id: 'x',
          categoryId: food.id,
          amountMinor: 1,
          period: BudgetPeriod.monthly,
          currencyCode: 'BDT',
          startDay: today,
        );
        final totalBudget = Budget(
          id: 'y',
          categoryId: null,
          amountMinor: 1,
          period: BudgetPeriod.monthly,
          currencyCode: 'BDT',
          startDay: today,
        );
        final usdTotal = Budget(
          id: 'z',
          categoryId: null,
          amountMinor: 1,
          period: BudgetPeriod.monthly,
          currencyCode: 'USD',
          startDay: today,
        );
        expect(BudgetSpend.of(foodBudget, list), 25000);
        expect(
          BudgetSpend.of(totalBudget, list),
          1225000,
          reason: 'dollars not added to taka',
        );
        expect(BudgetSpend.of(usdTotal, list), 1500);
      },
    );

    test('the live total follows new expenses', () async {
      final r = monthOf(today);
      final seen = <int>[];
      final sub = txs
          .watchSpendByCategory(fromUtc: r.startUtc, toUtc: r.endUtc)
          .listen((l) => seen.add(l.fold(0, (a, s) => a + s.spentMinor)));
      addTearDown(sub.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await expense(4200);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen.first, 0);
      expect(seen.last, 4200);
    });
  });

  group('alerts after a new expense', () {
    late CheckBudgetAlerts check;
    setUp(() => check = CheckBudgetAlerts(budgets, txs));

    Future<List<BudgetAlert>> alertsFor(
      Transaction t, {
      String currency = 'BDT',
      int weekStart = DateTime.saturday,
    }) => check(
      expense: t,
      currencyCode: currency,
      clock: clock,
      weekStart: weekStart,
    );

    Future<Transaction> add(
      int amount, {
      Category? category,
      Account? account,
      DateTime? at,
    }) => addTx(
      TransactionDraft(
        type: TransactionType.expense,
        accountId: (account ?? bkash).id,
        categoryId: (category ?? food).id,
        amountMinor: amount,
        occurredAt: at ?? now,
      ),
    );

    test('reaching 80% of a category budget warns once', () async {
      await addBudget(draft(category: food.id, amount: 10000));
      final t1 = await add(7000);
      expect(await alertsFor(t1), isEmpty);
      final t2 = await add(1000); // 8000 = 80%
      final alerts = await alertsFor(t2);
      expect(alerts, hasLength(1));
      expect(alerts.single.level, BudgetLevel.warning);
      expect(alerts.single.status.percent, 80);
      final t3 = await add(500); // 8500, still a warning: no new alert
      expect(await alertsFor(t3), isEmpty);
    });

    test('reaching 100% says over the limit', () async {
      await addBudget(draft(category: food.id, amount: 10000));
      await add(9000);
      final t = await add(1000);
      final alerts = await alertsFor(t);
      expect(alerts.single.level, BudgetLevel.over);
    });

    test(
      'an expense in another category does not touch a category budget',
      () async {
        await addBudget(draft(category: food.id, amount: 10000));
        final t = await add(50000, category: rent);
        expect(await alertsFor(t), isEmpty);
      },
    );

    test('an expense elsewhere does not raise a false alarm on a budget that '
        'is already close', () async {
      await addBudget(draft(category: food.id, amount: 10000));
      await add(8500); // food is at 85%, already past the warning
      await addBudget(draft(category: rent.id, amount: 5000000));
      // 1,000 of rent: if it were wrongly counted against food, food would
      // look as if it had just gone from 75% to 85%.
      final t = await add(1000, category: rent);
      expect(await alertsFor(t), isEmpty);
    });

    test('a dollar expense does not raise an alarm on a taka budget that is '
        'already close', () async {
      await addBudget(draft(category: food.id, amount: 10000));
      await add(8500); // taka food: 85%
      final t = await add(1000, account: usd); // dollars, same category
      expect(await alertsFor(t, currency: 'USD'), isEmpty);
    });

    test('a budget on all spending counts every category', () async {
      await addBudget(draft(amount: 10000));
      await add(6000, category: rent);
      final t = await add(3000);
      final alerts = await alertsFor(t);
      expect(alerts.single.status.budget.isTotal, isTrue);
      expect(alerts.single.level, BudgetLevel.warning);
    });

    test('the total and the category budget can both speak at once', () async {
      await addBudget(draft(amount: 10000));
      await addBudget(draft(category: food.id, amount: 10000));
      await add(7000);
      final t = await add(1500);
      final alerts = await alertsFor(t);
      expect(alerts, hasLength(2));
      expect(alerts.map((a) => a.status.budget.isTotal).toSet(), {true, false});
      expect(alerts.every((a) => a.level == BudgetLevel.warning), isTrue);
    });

    test('only the budget that crossed a line speaks', () async {
      await addBudget(draft(amount: 100000)); // far away
      await addBudget(draft(category: food.id, amount: 10000));
      await add(7000);
      final t = await add(1500);
      final alerts = await alertsFor(t);
      expect(alerts, hasLength(1));
      expect(alerts.single.status.budget.isTotal, isFalse);
    });

    test('dollars do not count toward a taka budget', () async {
      await addBudget(draft(category: food.id, amount: 10000));
      final t = await add(99999, account: usd);
      expect(await alertsFor(t, currency: 'USD'), isEmpty);
      expect(
        await alertsFor(t, currency: 'BDT'),
        isEmpty,
        reason: 'the expense is in dollars',
      );
    });

    test('a weekly budget judges the week the expense falls in', () async {
      await addBudget(
        draft(category: food.id, amount: 10000, period: BudgetPeriod.weekly),
      );
      // Sunday 13 Dec is in the week of Saturday 12 Dec. Earlier in the
      // week (Sat 12 Dec, noon in Dhaka) there was already 7,000.
      await add(7000, at: DateTime.utc(2026, 12, 12, 6));
      final t = await add(1500);
      final alerts = await alertsFor(t);
      expect(alerts.single.level, BudgetLevel.warning);
      // With weeks starting on Sunday, Saturday the 12th is in the previous
      // week: that spending no longer counts, so nothing is crossed.
      expect(
        await alertsFor(t, weekStart: DateTime.sunday),
        isEmpty,
        reason: 'the 12th is last week when weeks start on Sunday',
      );
    });

    test('a budget set after the period ended does not apply to it', () async {
      final b = await addBudget(
        BudgetDraft(
          categoryId: food.id,
          amountMinor: 1000,
          period: BudgetPeriod.monthly,
          currencyCode: 'BDT',
          startDay: const CalendarDay(2027, 2, 1),
        ),
      );
      expect(b.startDay.year, 2027);
      final t = await add(5000);
      expect(await alertsFor(t), isEmpty);
    });

    test('no budgets, no alerts', () async {
      final t = await add(5000);
      expect(await alertsFor(t), isEmpty);
    });
  });
}
