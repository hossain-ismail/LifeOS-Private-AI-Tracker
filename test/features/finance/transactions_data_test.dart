import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/finance/data/finance_repositories_impl.dart';
import 'package:lifeos/features/finance/data/transaction_repository_impl.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/finance_rules.dart';
import 'package:lifeos/features/finance/domain/finance_use_cases.dart';
import 'package:lifeos/features/finance/domain/item_unit.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_rules.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/finance/domain/transaction_use_cases.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/format/number_text.dart';
import 'package:lifeos/shared/time/user_clock.dart';

void main() {
  final now = DateTime.utc(2026, 12, 13, 10);
  late AppDatabase db;
  late AccountRepositoryImpl accounts;
  late CategoryRepositoryImpl categories;
  late TransactionRepositoryImpl txs;
  late AddTransaction addTx;
  late UpdateTransaction updateTx;
  late AddTransfer addTransfer;
  late UpdateTransfer updateTransfer;
  late DeleteTransaction deleteTx;
  late Account bkash;
  late Account cash;
  late Account paypal;
  late Category food;
  late Category salary;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    accounts = AccountRepositoryImpl(db.accountDao);
    categories = CategoryRepositoryImpl(db.categoryDao);
    txs = TransactionRepositoryImpl(db);
    DateTime clockNow() => now;
    addTx = AddTransaction(txs, accounts, categories, clockNow);
    updateTx = UpdateTransaction(txs, accounts, categories, clockNow);
    addTransfer = AddTransfer(txs, accounts, categories, clockNow);
    updateTransfer = UpdateTransfer(txs, accounts, categories, clockNow);
    deleteTx = DeleteTransaction(txs);

    final addAccount = AddAccount(accounts);
    bkash = await addAccount(
      const AccountDraft(
        name: 'bKash',
        type: AccountType.mobile,
        currency: Currencies.bdt,
        openingBalanceMinor: 1000000,
      ),
    );
    cash = await addAccount(
      const AccountDraft(
        name: 'Cash',
        type: AccountType.cash,
        currency: Currencies.bdt,
      ),
    );
    paypal = await addAccount(
      AccountDraft(
        name: 'PayPal',
        type: AccountType.other,
        currency: Currencies.byCode('USD')!,
      ),
    );
    final addCategory = AddCategory(categories);
    food = await addCategory(
      const CategoryDraft(
        name: 'Food',
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorValue: 0xFFB7791F,
      ),
    );
    salary = await addCategory(
      const CategoryDraft(
        name: 'Salary',
        type: CategoryType.income,
        iconKey: 'payments',
        colorValue: 0xFF1E7F48,
      ),
    );
  });
  tearDown(() => db.close());

  TransactionDraft expense(
    int amount, {
    Account? account,
    Category? category,
    DateTime? at,
    String? note,
    List<TransactionItem> items = const [],
  }) => TransactionDraft(
    type: TransactionType.expense,
    accountId: (account ?? cash).id,
    categoryId: (category ?? food).id,
    amountMinor: amount,
    occurredAt: at ?? now,
    note: note,
    items: items,
  );

  TransactionDraft income(int amount, {Account? account, DateTime? at}) =>
      TransactionDraft(
        type: TransactionType.income,
        accountId: (account ?? bkash).id,
        categoryId: salary.id,
        amountMinor: amount,
        occurredAt: at ?? now,
      );

  TransferDraft transfer(
    int amount, {
    Account? from,
    Account? to,
    DateTime? at,
  }) => TransferDraft(
    fromAccountId: (from ?? bkash).id,
    toAccountId: (to ?? cash).id,
    amountMinor: amount,
    occurredAt: at ?? now,
  );

  Future<void> expectError(Future<Object?> action, FinanceError error) async {
    try {
      await action;
      fail('expected $error');
    } on FinanceException catch (e) {
      expect(e.error, error);
    }
  }

  Future<int> balanceOf(Account account) async {
    final changes = await txs.watchBalanceChanges().first;
    return account.openingBalanceMinor + (changes[account.id] ?? 0);
  }

  group('item units', () {
    test('2 hali is 8 pieces, a dozen is 12, a tray of eggs is 30', () {
      expect(ItemUnit.hali.toBaseMilli(2000), 8000);
      expect(ItemUnit.dozen.toBaseMilli(1000), 12000);
      expect(ItemUnit.tray.toBaseMilli(1000), 30000);
      expect(ItemUnit.pcs.toBaseMilli(3000), 3000);
    });

    test('weights go to kilograms, volumes to litres', () {
      expect(ItemUnit.gram.toBaseMilli(250000), 250, reason: '250 g = 0.25 kg');
      expect(ItemUnit.pao.toBaseMilli(1000), 250, reason: 'one pao is 250 g');
      expect(ItemUnit.kg.toBaseMilli(2500), 2500);
      expect(ItemUnit.ml.toBaseMilli(500000), 500, reason: '500 ml = 0.5 L');
      expect(ItemUnit.litre.toBaseMilli(1500), 1500);
    });

    test('base units are what they should be', () {
      expect(ItemUnit.hali.baseUnit, 'pcs');
      expect(ItemUnit.gram.baseUnit, 'kg');
      expect(ItemUnit.ml.baseUnit, 'l');
      expect(ItemUnit.packet.baseUnit, 'packet');
    });

    test('the price of one piece from 2 hali for 100 taka', () {
      const eggs = TransactionItem(
        name: 'Eggs',
        quantityMilli: 2000,
        unit: ItemUnit.hali,
        amountMinor: 10000,
      );
      expect(eggs.quantityBaseMilli, 8000);
      expect(eggs.unitPriceMinor, 1250, reason: 'BDT 12.50 each');
    });

    test('no price without both quantity and amount', () {
      expect(
        const TransactionItem(name: 'x', amountMinor: 100).unitPriceMinor,
        isNull,
      );
      expect(
        const TransactionItem(
          name: 'x',
          quantityMilli: 1000,
          unit: ItemUnit.kg,
        ).unitPriceMinor,
        isNull,
      );
    });

    test('lookup by saved name', () {
      expect(ItemUnit.fromName('hali'), ItemUnit.hali);
      expect(ItemUnit.fromName('nope'), isNull);
      expect(ItemUnit.fromName(null), isNull);
    });
  });

  group('rules', () {
    test('amounts must be above zero and within the limit', () {
      expect(TransactionRules.amountProblem(0), FinanceError.amountNotPositive);
      expect(
        TransactionRules.amountProblem(-5),
        FinanceError.amountNotPositive,
      );
      expect(TransactionRules.amountProblem(1), isNull);
      expect(TransactionRules.amountProblem(AmountParser.maxMinor), isNull);
      expect(
        TransactionRules.amountProblem(AmountParser.maxMinor + 1),
        FinanceError.amountTooLarge,
      );
    });

    test(
      'a note is trimmed, empty becomes nothing, 200 characters at most',
      () {
        expect(TransactionRules.normalizeNote('  hi  '), 'hi');
        expect(TransactionRules.normalizeNote('   '), isNull);
        expect(TransactionRules.normalizeNote(null), isNull);
        expect(TransactionRules.noteProblem('a' * 200), isNull);
        expect(
          TransactionRules.noteProblem('a' * 201),
          FinanceError.noteTooLong,
        );
        expect(TransactionRules.noteProblem('ক্ষ' * 200), isNull);
      },
    );

    test('a date up to a day ahead is fine, more is not', () {
      expect(
        TransactionRules.dateProblem(now.add(const Duration(hours: 23)), now),
        isNull,
      );
      expect(
        TransactionRules.dateProblem(
          now.add(const Duration(days: 1, minutes: 1)),
          now,
        ),
        FinanceError.futureDate,
      );
      expect(TransactionRules.dateProblem(DateTime.utc(2000), now), isNull);
    });

    test('moments are cut to the millisecond', () {
      final fine = DateTime.utc(2026, 12, 13, 10, 0, 0, 123, 456);
      expect(TransactionRules.toMillis(fine).microsecond, 0);
      expect(TransactionRules.toMillis(fine).millisecond, 123);
    });

    test('a product needs a name; a quantity needs a unit and the reverse', () {
      const ok = TransactionItem(
        name: 'Eggs',
        quantityMilli: 1000,
        unit: ItemUnit.pcs,
        amountMinor: 100,
      );
      expect(TransactionRules.itemProblem(ok), isNull);
      expect(
        TransactionRules.itemProblem(const TransactionItem(name: 'Eggs')),
        isNull,
      );
      expect(
        TransactionRules.itemProblem(const TransactionItem(name: ' ')),
        isNotNull,
      );
      expect(
        TransactionRules.itemProblem(TransactionItem(name: 'x' * 41)),
        isNotNull,
      );
      expect(
        TransactionRules.itemProblem(
          const TransactionItem(name: 'a', quantityMilli: 1000),
        ),
        isNotNull,
        reason: 'quantity without a unit',
      );
      expect(
        TransactionRules.itemProblem(
          const TransactionItem(name: 'a', unit: ItemUnit.kg),
        ),
        isNotNull,
        reason: 'unit without a quantity',
      );
      expect(
        TransactionRules.itemProblem(
          const TransactionItem(name: 'a', quantityMilli: 0, unit: ItemUnit.kg),
        ),
        isNotNull,
      );
      expect(
        TransactionRules.itemProblem(
          const TransactionItem(name: 'a', amountMinor: 0),
        ),
        isNotNull,
      );
    });

    test('too many products are refused', () {
      final many = List.generate(51, (i) => TransactionItem(name: 'p$i'));
      expect(TransactionRules.itemsProblem(many), isNotNull);
      expect(TransactionRules.itemsProblem(many.take(50).toList()), isNull);
    });

    test('products that do not add up to the total are noticed', () {
      const eggs = TransactionItem(name: 'Eggs', amountMinor: 10000);
      const onion = TransactionItem(name: 'Onion', amountMinor: 8000);
      expect(TransactionRules.itemsDisagree(18000, [eggs, onion]), isFalse);
      expect(TransactionRules.itemsDisagree(20000, [eggs, onion]), isTrue);
      expect(
        TransactionRules.itemsDisagree(20000, [
          const TransactionItem(name: 'Eggs'),
        ]),
        isFalse,
        reason: 'no prices given: nothing to compare',
      );
    });
  });

  group('adding an expense or income', () {
    test('saves every field and the balance changes by the amount', () async {
      final t = await addTx(expense(25000, note: '  lunch  '));
      expect(t.type, TransactionType.expense);
      expect(t.accountId, cash.id);
      expect(t.categoryId, food.id);
      expect(t.amountMinor, 25000);
      expect(t.note, 'lunch');
      expect(t.occurredAt, now);
      expect(t.direction, isNull);
      expect(t.transferGroupId, isNull);
      expect(await balanceOf(cash), -25000);
    });

    test('income adds to the balance', () async {
      await addTx(income(5000000));
      expect(await balanceOf(bkash), 6000000);
    });

    test('opening balance, income and expenses together', () async {
      await addTx(income(500000)); // bKash 10,000 + 5,000
      await addTx(expense(120050, account: bkash));
      await addTx(expense(30000, account: bkash));
      expect(await balanceOf(bkash), 1000000 + 500000 - 120050 - 30000);
      expect(await balanceOf(cash), 0);
    });

    test('an empty note is saved as nothing', () async {
      expect((await addTx(expense(100, note: '   '))).note, isNull);
    });

    test('the moment is cut to the millisecond before saving', () async {
      final fine = DateTime.utc(2026, 12, 13, 9, 0, 0, 5, 678);
      final t = await addTx(expense(100, at: fine));
      expect(t.occurredAt, DateTime.utc(2026, 12, 13, 9, 0, 0, 5));
    });

    test(
      'zero and negative amounts are refused and nothing is saved',
      () async {
        await expectError(addTx(expense(0)), FinanceError.amountNotPositive);
        await expectError(addTx(expense(-5)), FinanceError.amountNotPositive);
        expect(await txs.watch().first, isEmpty);
      },
    );

    test('a huge amount is refused', () async {
      await expectError(
        addTx(expense(AmountParser.maxMinor + 1)),
        FinanceError.amountTooLarge,
      );
    });

    test('an archived account cannot be used for a new transaction', () async {
      await accounts.update(cash.copyWith(archived: true));
      await expectError(addTx(expense(100)), FinanceError.accountUnavailable);
    });

    test('an account that does not exist is refused', () async {
      await expectError(
        addTx(
          TransactionDraft(
            type: TransactionType.expense,
            accountId: 'nope',
            categoryId: food.id,
            amountMinor: 100,
            occurredAt: now,
          ),
        ),
        FinanceError.accountUnavailable,
      );
    });

    test('a hidden category cannot be used for a new transaction', () async {
      await categories.update(food.copyWith(archived: true));
      await expectError(addTx(expense(100)), FinanceError.categoryUnavailable);
    });

    test(
      'an expense needs an expense category, an income an income one',
      () async {
        await expectError(
          addTx(expense(100, category: salary)),
          FinanceError.categoryTypeMismatch,
        );
        await expectError(
          addTx(
            TransactionDraft(
              type: TransactionType.income,
              accountId: bkash.id,
              categoryId: food.id,
              amountMinor: 100,
              occurredAt: now,
            ),
          ),
          FinanceError.categoryTypeMismatch,
        );
      },
    );

    test('a transfer cannot be added as a simple transaction', () async {
      await expectError(
        addTx(
          TransactionDraft(
            type: TransactionType.transfer,
            accountId: cash.id,
            categoryId: food.id,
            amountMinor: 100,
            occurredAt: now,
          ),
        ),
        FinanceError.itemInvalid,
      );
    });

    test('a date too far ahead and a too-long note are refused', () async {
      await expectError(
        addTx(expense(100, at: now.add(const Duration(days: 3)))),
        FinanceError.futureDate,
      );
      await expectError(
        addTx(expense(100, note: 'n' * 201)),
        FinanceError.noteTooLong,
      );
    });

    test('an income cannot have products', () async {
      await expectError(
        addTx(
          TransactionDraft(
            type: TransactionType.income,
            accountId: bkash.id,
            categoryId: salary.id,
            amountMinor: 100,
            occurredAt: now,
            items: const [TransactionItem(name: 'x')],
          ),
        ),
        FinanceError.itemInvalid,
      );
    });
  });

  group('products inside an expense', () {
    const eggs = TransactionItem(
      name: 'Eggs',
      quantityMilli: 2000,
      unit: ItemUnit.hali,
      amountMinor: 10000,
    );
    const onion = TransactionItem(
      name: 'Onion',
      quantityMilli: 1000,
      unit: ItemUnit.kg,
      amountMinor: 8000,
    );

    test('are saved with the transaction and come back in order', () async {
      final t = await addTx(expense(18000, items: [eggs, onion]));
      final loaded = (await txs.byId(t.id))!;
      expect(loaded.items.map((i) => i.name), ['Eggs', 'Onion']);
      expect(loaded.items.first.quantityMilli, 2000);
      expect(loaded.items.first.unit, ItemUnit.hali);
      expect(loaded.items.first.amountMinor, 10000);
      expect(loaded.items.first.quantityBaseMilli, 8000);
    });

    test('the quantity in base units is saved in the table too', () async {
      final t = await addTx(expense(18000, items: [eggs]));
      final rows = await db.select(db.transactionItems).get();
      expect(rows.single.transactionId, t.id);
      expect(rows.single.quantityBaseMilli, 8000);
    });

    test('names are cleaned', () async {
      final t = await addTx(
        expense(100, items: const [TransactionItem(name: '  Red   onion ')]),
      );
      expect(t.items.single.name, 'Red onion');
    });

    test('a product with only a name is fine', () async {
      final t = await addTx(
        expense(120, items: const [TransactionItem(name: 'Eggs')]),
      );
      expect(t.items.single.quantityMilli, isNull);
      expect(t.items.single.amountMinor, isNull);
    });

    test('a bad product refuses the whole transaction', () async {
      await expectError(
        addTx(expense(100, items: const [TransactionItem(name: ' ')])),
        FinanceError.itemInvalid,
      );
      expect(await txs.watch().first, isEmpty);
    });

    test('products that disagree with the total still save', () async {
      final t = await addTx(expense(99999, items: [eggs, onion]));
      expect(t.amountMinor, 99999);
      expect(TransactionRules.itemsDisagree(t.amountMinor, t.items), isTrue);
    });

    test('changing a transaction replaces its products; old ones are kept as '
        'deleted rows', () async {
      final t = await addTx(expense(18000, items: [eggs, onion]));
      await updateTx(t.id, expense(10000, items: [eggs]));
      final loaded = (await txs.byId(t.id))!;
      expect(loaded.items.map((i) => i.name), ['Eggs']);
      final all = await db.select(db.transactionItems).get();
      expect(all, hasLength(3));
      expect(all.where((r) => r.deletedAt != null), hasLength(2));
    });
  });

  group('transfers', () {
    test('make two linked rows: one going out, one coming in', () async {
      final rows = await addTransfer(transfer(200000));
      expect(rows, hasLength(2));
      final out = rows.firstWhere(
        (r) => r.direction == TransferDirection.outgoing,
      );
      final into = rows.firstWhere(
        (r) => r.direction == TransferDirection.incoming,
      );
      expect(out.accountId, bkash.id);
      expect(into.accountId, cash.id);
      expect(out.amountMinor, 200000);
      expect(into.amountMinor, 200000);
      expect(out.transferGroupId, isNotNull);
      expect(out.transferGroupId, into.transferGroupId);
      expect(out.type, TransactionType.transfer);
      expect(out.categoryId, isNull);
    });

    test('the sending account goes down, the receiving one up, the sum is '
        'unchanged', () async {
      final before = await balanceOf(bkash) + await balanceOf(cash);
      await addTransfer(transfer(200000));
      expect(await balanceOf(bkash), 800000);
      expect(await balanceOf(cash), 200000);
      expect(await balanceOf(bkash) + await balanceOf(cash), before);
    });

    test('are not counted as spending or income', () async {
      final clock = UserClock(
        TimezoneServiceImpl(),
        'Asia/Dhaka',
        now: () => now,
      );
      const month = CalendarMonth(2026, 12);
      await addTransfer(transfer(200000));
      final totals = await txs
          .watchTotals(
            fromUtc: clock.startOfMonth(month),
            toUtc: clock.endOfMonth(month),
          )
          .first;
      expect(totals, isEmpty);
    });

    test('the same account on both sides is refused', () async {
      await expectError(
        addTransfer(transfer(100, from: bkash, to: bkash)),
        FinanceError.sameAccount,
      );
    });

    test('accounts in different currencies are refused', () async {
      await expectError(
        addTransfer(transfer(100, from: bkash, to: paypal)),
        FinanceError.differentCurrency,
      );
      expect(await txs.watch().first, isEmpty);
    });

    test('an archived account is refused, a missing one too', () async {
      await accounts.update(cash.copyWith(archived: true));
      await expectError(
        addTransfer(transfer(100)),
        FinanceError.accountUnavailable,
      );
      await expectError(
        addTransfer(
          TransferDraft(
            fromAccountId: bkash.id,
            toAccountId: 'nope',
            amountMinor: 100,
            occurredAt: now,
          ),
        ),
        FinanceError.accountUnavailable,
      );
    });

    test('a zero amount is refused', () async {
      await expectError(
        addTransfer(transfer(0)),
        FinanceError.amountNotPositive,
      );
    });

    test('never half a transfer: if the second row cannot be written, the '
        'first is rolled back', () async {
      // The use case would catch an unknown account first, so go straight to
      // the repository, whose second row breaks the database's own rule.
      await expectLater(
        txs.addTransfer(
          TransferDraft(
            fromAccountId: bkash.id,
            toAccountId: 'no-such-account',
            amountMinor: 500,
            occurredAt: now,
          ),
        ),
        throwsA(anything),
      );
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('changing a transfer changes both rows together', () async {
      final rows = await addTransfer(transfer(200000));
      final group = rows.first.transferGroupId!;
      final later = now.subtract(const Duration(days: 2));
      await updateTransfer(
        group,
        TransferDraft(
          fromAccountId: cash.id,
          toAccountId: bkash.id,
          amountMinor: 50000,
          occurredAt: later,
          note: 'back',
        ),
      );
      final now2 = await txs.group(group);
      final out = now2.firstWhere(
        (r) => r.direction == TransferDirection.outgoing,
      );
      final into = now2.firstWhere(
        (r) => r.direction == TransferDirection.incoming,
      );
      expect(out.accountId, cash.id);
      expect(into.accountId, bkash.id);
      expect([out.amountMinor, into.amountMinor], [50000, 50000]);
      expect([out.occurredAt, into.occurredAt], [later, later]);
      expect([out.note, into.note], ['back', 'back']);
      expect(await balanceOf(cash), -50000);
      expect(await balanceOf(bkash), 1050000);
    });

    test('changing a transfer to the same account is refused', () async {
      final rows = await addTransfer(transfer(200000));
      await expectError(
        updateTransfer(
          rows.first.transferGroupId!,
          transfer(100, from: cash, to: cash),
        ),
        FinanceError.sameAccount,
      );
    });

    test('changing a transfer that is not there is reported', () async {
      await expectError(
        updateTransfer('missing-group', transfer(100)),
        FinanceError.notFound,
      );
    });
  });

  group('changing and deleting', () {
    test('changing an expense changes the balance accordingly', () async {
      final t = await addTx(expense(25000));
      await updateTx(t.id, expense(40000, note: 'more'));
      expect(await balanceOf(cash), -40000);
      expect((await txs.byId(t.id))!.note, 'more');
    });

    test('an expense can become an income with a matching category', () async {
      final t = await addTx(expense(25000, account: bkash));
      await updateTx(t.id, income(25000, account: bkash));
      expect((await txs.byId(t.id))!.type, TransactionType.income);
      expect(await balanceOf(bkash), 1025000);
    });

    test('a transaction keeps its archived account when only the note '
        'changes', () async {
      final t = await addTx(expense(100));
      await accounts.update(cash.copyWith(archived: true));
      await categories.update(food.copyWith(archived: true));
      await updateTx(t.id, expense(100, note: 'edited'));
      expect((await txs.byId(t.id))!.note, 'edited');
    });

    test('but cannot be moved to a different archived account', () async {
      final t = await addTx(expense(100));
      await accounts.update(bkash.copyWith(archived: true));
      await expectError(
        updateTx(t.id, expense(100, account: bkash)),
        FinanceError.accountUnavailable,
      );
    });

    test('changing something that is not there is reported', () async {
      await expectError(updateTx('nope', expense(100)), FinanceError.notFound);
    });

    test('a transfer cannot be changed as a simple transaction', () async {
      final rows = await addTransfer(transfer(100));
      await expectError(
        updateTx(rows.first.id, expense(100)),
        FinanceError.notFound,
      );
    });

    test('deleting removes it from the list and the balance, but keeps the '
        'row', () async {
      final t = await addTx(expense(25000));
      await deleteTx(t.id);
      expect(await txs.watch().first, isEmpty);
      expect(await txs.byId(t.id), isNull);
      expect(await balanceOf(cash), 0);
      final all = await db.select(db.transactions).get();
      expect(all, hasLength(1));
      expect(all.single.deletedAt, isNotNull);
    });

    test('deleting a transfer removes both rows', () async {
      final rows = await addTransfer(transfer(200000));
      await deleteTx(rows.first.id);
      expect(await txs.watch().first, isEmpty);
      expect(await balanceOf(bkash), 1000000);
      expect(await balanceOf(cash), 0);
      final all = await db.select(db.transactions).get();
      expect(all.where((r) => r.deletedAt != null), hasLength(2));
    });

    test(
      'deleting a product-carrying expense deletes its products too',
      () async {
        final t = await addTx(
          expense(100, items: const [TransactionItem(name: 'Eggs')]),
        );
        await deleteTx(t.id);
        final items = await db.select(db.transactionItems).get();
        expect(items.single.deletedAt, isNotNull);
      },
    );

    test('deleting what is not there is reported', () async {
      await expectError(deleteTx('nope'), FinanceError.notFound);
    });

    test(
      'a deleted transaction can be deleted again only as not found',
      () async {
        final t = await addTx(expense(100));
        await deleteTx(t.id);
        await expectError(deleteTx(t.id), FinanceError.notFound);
      },
    );
  });

  group('the list', () {
    test(
      'is newest first, with the latest saved first among equal times',
      () async {
        final a = await addTx(expense(100, at: DateTime.utc(2026, 12, 10, 8)));
        final b = await addTx(expense(200, at: DateTime.utc(2026, 12, 12, 8)));
        final c = await addTx(expense(300, at: DateTime.utc(2026, 12, 11, 8)));
        expect((await txs.watch().first).map((t) => t.id), [b.id, c.id, a.id]);
      },
    );

    test('a period includes its start and excludes its end', () async {
      final start = DateTime.utc(2026, 11, 30, 18);
      final end = DateTime.utc(2026, 12, 31, 18);
      final atStart = await txs.addSimple(expense(1, at: start));
      await txs.addSimple(
        expense(2, at: start.subtract(const Duration(milliseconds: 1))),
      );
      await txs.addSimple(expense(3, at: end));
      final inside = await txs.addSimple(
        expense(4, at: end.subtract(const Duration(milliseconds: 1))),
      );
      final list = await txs.watch(fromUtc: start, toUtc: end).first;
      expect(list.map((t) => t.id).toSet(), {atStart.id, inside.id});
    });

    test('a purchase at 00:10 on 1 December in Dhaka is in December, one at '
        '23:50 on 30 November is not', () async {
      final clock = UserClock(
        TimezoneServiceImpl(),
        'Asia/Dhaka',
        now: () => now,
      );
      const dec = CalendarMonth(2026, 12);
      final early = await addTx(
        expense(
          1,
          at: DateTime.utc(2026, 11, 30, 18, 10),
        ), // 00:10 Dec 1 in Dhaka
      );
      await addTx(
        expense(2, at: DateTime.utc(2026, 11, 30, 17, 50)),
      ); // 23:50 Nov 30
      final list = await txs
          .watch(fromUtc: clock.startOfMonth(dec), toUtc: clock.endOfMonth(dec))
          .first;
      expect(list.map((t) => t.id), [early.id]);
    });

    test('products arrive with their transaction', () async {
      await addTx(expense(100, items: const [TransactionItem(name: 'Eggs')]));
      final list = await txs.watch().first;
      expect(list.single.items.single.name, 'Eggs');
    });

    test('updates when something is added', () async {
      final seen = <int>[];
      final sub = txs.watch().listen((l) => seen.add(l.length));
      addTearDown(sub.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await addTx(expense(100));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen.first, 0);
      expect(seen.last, 1);
    });

    test('joins the two rows of a transfer into one line', () async {
      await addTx(expense(100, at: DateTime.utc(2026, 12, 12)));
      await addTransfer(transfer(500, at: DateTime.utc(2026, 12, 13)));
      final entries = LedgerEntry.fromRows(await txs.watch().first);
      expect(entries, hasLength(2));
      expect(entries.first.isTransfer, isTrue);
      expect(entries.first.transaction.accountId, bkash.id);
      expect(entries.first.toAccountId, cash.id);
      expect(entries.last.isTransfer, isFalse);
    });

    test('a transfer with only one row left is still shown', () async {
      final rows = await addTransfer(transfer(500));
      final onlyIncoming = rows
          .where((r) => r.direction == TransferDirection.incoming)
          .toList();
      final entries = LedgerEntry.fromRows(onlyIncoming);
      expect(entries, hasLength(1));
      expect(entries.single.toAccountId, isNull);
    });
  });

  group('the two descriptions of a balance agree', () {
    test('the rule on a transaction and the sum SQLite makes give the same '
        'numbers for a mixed history', () async {
      await addTx(income(500000));
      await addTx(expense(120050, account: bkash));
      await addTx(expense(30000));
      await addTransfer(transfer(200000));
      await addTransfer(transfer(75000, from: cash, to: bkash));
      final gone = await addTx(expense(999, account: bkash));
      await deleteTx(gone.id);

      final all = await txs.watch().first;
      final byAccount = <String, int>{};
      for (final t in all) {
        byAccount[t.accountId] =
            (byAccount[t.accountId] ?? 0) + t.balanceEffect;
      }
      expect(await txs.watchBalanceChanges().first, byAccount);
    });

    test('each kind of row moves the balance the right way', () async {
      final e = await addTx(expense(100));
      final i = await addTx(income(100));
      final rows = await addTransfer(transfer(100));
      expect(e.balanceEffect, -100);
      expect(i.balanceEffect, 100);
      expect(
        rows
            .firstWhere((r) => r.direction == TransferDirection.outgoing)
            .balanceEffect,
        -100,
      );
      expect(
        rows
            .firstWhere((r) => r.direction == TransferDirection.incoming)
            .balanceEffect,
        100,
      );
    });
  });

  group('totals for a period', () {
    final clock = UserClock(
      TimezoneServiceImpl(),
      'Asia/Dhaka',
      now: () => now,
    );
    const dec = CalendarMonth(2026, 12);

    Future<Map<String, PeriodTotals>> totals() => txs
        .watchTotals(
          fromUtc: clock.startOfMonth(dec),
          toUtc: clock.endOfMonth(dec),
        )
        .first;

    test('income and expense, transfers left out', () async {
      await addTx(income(5000000));
      await addTx(expense(25000));
      await addTx(expense(15000, account: bkash));
      await addTransfer(transfer(200000));
      final t = (await totals())['BDT']!;
      expect(t.incomeMinor, 5000000);
      expect(t.expenseMinor, 40000);
    });

    test('currencies are kept apart', () async {
      await addTx(expense(25000));
      await addTx(expense(1200, account: paypal));
      final t = await totals();
      expect(t['BDT']!.expenseMinor, 25000);
      expect(t['USD']!.expenseMinor, 1200);
    });

    test('deleted ones and other months do not count', () async {
      final gone = await addTx(expense(25000));
      await deleteTx(gone.id);
      await addTx(expense(999, at: DateTime.utc(2026, 10, 5)));
      expect(await totals(), isEmpty);
    });
  });
}
