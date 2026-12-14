import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/finance/data/finance_repositories_impl.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/default_categories.dart';
import 'package:lifeos/features/finance/domain/finance_rules.dart';
import 'package:lifeos/features/finance/domain/finance_use_cases.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/format/number_text.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accounts;
  late CategoryRepositoryImpl categories;
  late AddAccount addAccount;
  late UpdateAccount updateAccount;
  late SetAccountArchived setArchived;
  late AddCategory addCategory;
  late UpdateCategory updateCategory;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    accounts = AccountRepositoryImpl(db.accountDao);
    categories = CategoryRepositoryImpl(db.categoryDao);
    addAccount = AddAccount(accounts);
    updateAccount = UpdateAccount(accounts);
    setArchived = SetAccountArchived(accounts);
    addCategory = AddCategory(categories);
    updateCategory = UpdateCategory(categories);
  });
  tearDown(() => db.close());

  AccountDraft draft(String name, {int opening = 0, Currency? currency}) =>
      AccountDraft(
        name: name,
        type: AccountType.mobile,
        currency: currency ?? Currencies.bdt,
        openingBalanceMinor: opening,
      );

  Future<void> expectError(Future<Object?> action, FinanceError error) async {
    try {
      await action;
      fail('expected $error');
    } on FinanceException catch (e) {
      expect(e.error, error);
    }
  }

  group('FinanceRules', () {
    test('names are trimmed and inner spaces collapse', () {
      expect(FinanceRules.normalizeName('  bKash   wallet \n'), 'bKash wallet');
    });

    test('empty and spaces-only names are refused', () {
      expect(FinanceRules.nameProblem(''), FinanceError.nameEmpty);
      expect(FinanceRules.nameProblem('   \t'), FinanceError.nameEmpty);
    });

    test('40 characters are fine, 41 are too long', () {
      expect(FinanceRules.nameProblem('a' * 40), isNull);
      expect(FinanceRules.nameProblem('a' * 41), FinanceError.nameTooLong);
    });

    test('Bengali conjuncts count as one character each', () {
      // "ক্ষ" is three code points but one character to the reader.
      expect(FinanceRules.nameProblem('ক্ষ' * 40), isNull);
      expect(FinanceRules.nameProblem('ক্ষ' * 41), FinanceError.nameTooLong);
    });

    test('names equal when only case or spacing differ', () {
      expect(FinanceRules.nameKey(' BKash '), FinanceRules.nameKey('bkash'));
      expect(FinanceRules.nameKey('My  Bank'), FinanceRules.nameKey('my bank'));
    });

    test('suggestions come from the currency, not the location', () {
      expect(AccountSuggestions.forCurrency('BDT'), contains('Nagad'));
      expect(AccountSuggestions.forCurrency('JPY'), isEmpty);
    });
  });

  group('adding accounts', () {
    test('saves the account with the given details and a normal id', () async {
      final a = await addAccount(draft('bKash', opening: 842000));
      expect(a.name, 'bKash');
      expect(a.type, AccountType.mobile);
      expect(a.currency, Currencies.bdt);
      expect(a.openingBalanceMinor, 842000);
      expect(a.archived, isFalse);
      expect(a.id, hasLength(36), reason: 'a UUID');
    });

    test('the name is cleaned before saving', () async {
      final a = await addAccount(draft('  bKash   main '));
      expect(a.name, 'bKash main');
    });

    test('they appear in the order they were added', () async {
      await addAccount(draft('A'));
      await addAccount(draft('B'));
      await addAccount(draft('C'));
      final all = await accounts.getAll();
      expect(all.map((a) => a.name), ['A', 'B', 'C']);
      expect(all.map((a) => a.sortOrder), [0, 1, 2]);
    });

    test('a new category goes after the existing ones', () async {
      final a = await addCategory(
        const CategoryDraft(
          name: 'A',
          type: CategoryType.expense,
          iconKey: 'coffee',
          colorValue: 0xFF000000,
        ),
      );
      final b = await addCategory(
        const CategoryDraft(
          name: 'B',
          type: CategoryType.expense,
          iconKey: 'coffee',
          colorValue: 0xFF000000,
        ),
      );
      expect([a.sortOrder, b.sortOrder], [0, 1]);
    });

    test('empty and too long names are refused and nothing is saved', () async {
      await expectError(addAccount(draft('  ')), FinanceError.nameEmpty);
      await expectError(addAccount(draft('x' * 41)), FinanceError.nameTooLong);
      expect(await accounts.getAll(), isEmpty);
    });

    test('a name that is already used is refused, whatever its case', () async {
      await addAccount(draft('bKash'));
      await expectError(addAccount(draft('BKASH ')), FinanceError.nameTaken);
      expect(await accounts.getAll(), hasLength(1));
    });

    test('the name of an archived account can be used again', () async {
      final old = await addAccount(draft('bKash'));
      await setArchived(old.id, archived: true);
      await addAccount(draft('bKash'));
      expect(await accounts.getAll(), hasLength(2));
    });

    test('a negative opening balance is allowed (a credit card)', () async {
      final a = await addAccount(draft('Card', opening: -150000));
      expect(a.openingBalanceMinor, -150000);
    });

    test('an opening balance beyond the limit is refused', () async {
      await expectError(
        addAccount(draft('Big', opening: AmountParser.maxMinor + 1)),
        FinanceError.amountTooLarge,
      );
      await expectError(
        addAccount(draft('Big', opening: -AmountParser.maxMinor - 1)),
        FinanceError.amountTooLarge,
      );
      final ok = await addAccount(draft('Max', opening: AmountParser.maxMinor));
      expect(ok.openingBalanceMinor, AmountParser.maxMinor);
    });

    test('an account can be in another currency', () async {
      final usd = Currencies.byCode('USD')!;
      final a = await addAccount(draft('PayPal', currency: usd));
      expect(a.currency, usd);
    });
  });

  group('changing accounts', () {
    test(
      'name, type and opening balance change; currency never does',
      () async {
        final a = await addAccount(draft('bKash', opening: 100));
        final usd = Currencies.byCode('USD')!;
        await updateAccount(
          Account(
            id: a.id,
            name: 'bKash personal',
            type: AccountType.bank,
            currency: usd, // an attempt to change it
            openingBalanceMinor: 500,
            archived: false,
            sortOrder: 99, // an attempt to move it
          ),
        );
        final saved = (await accounts.byId(a.id))!;
        expect(saved.name, 'bKash personal');
        expect(saved.type, AccountType.bank);
        expect(saved.openingBalanceMinor, 500);
        expect(saved.currency, Currencies.bdt);
        expect(saved.sortOrder, a.sortOrder);
      },
    );

    test('keeping its own name (even in another case) is fine', () async {
      final a = await addAccount(draft('bKash'));
      await updateAccount(a.copyWith(name: 'BKASH'));
      expect((await accounts.byId(a.id))!.name, 'BKASH');
    });

    test('renaming to another live account is refused', () async {
      await addAccount(draft('Cash'));
      final b = await addAccount(draft('bKash'));
      await expectError(
        updateAccount(b.copyWith(name: 'cash')),
        FinanceError.nameTaken,
      );
      expect((await accounts.byId(b.id))!.name, 'bKash');
    });

    test('an account that does not exist is reported', () async {
      final ghost = Account(
        id: 'nope',
        name: 'x',
        type: AccountType.cash,
        currency: Currencies.bdt,
        openingBalanceMinor: 0,
        archived: false,
        sortOrder: 0,
      );
      await expectError(updateAccount(ghost), FinanceError.notFound);
      await expectError(
        setArchived('nope', archived: true),
        FinanceError.notFound,
      );
    });

    test('updating changes updated_at but not created_at', () async {
      final a = await addAccount(draft('bKash'));
      final before = await db.accountDao.byId(a.id);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await updateAccount(a.copyWith(name: 'bKash 2'));
      final after = await db.accountDao.byId(a.id);
      expect(after!.createdAt, before!.createdAt);
      expect(after.updatedAt.isAfter(before.updatedAt), isTrue);
    });
  });

  group('archiving and deleting', () {
    test(
      'an archived account leaves the active list but stays saved',
      () async {
        final a = await addAccount(draft('Old'));
        await addAccount(draft('Keep'));
        await setArchived(a.id, archived: true);

        final active = await accounts.getAll(includeArchived: false);
        expect(active.map((x) => x.name), ['Keep']);
        final all = await accounts.getAll();
        expect(all.map((x) => x.name), ['Old', 'Keep']);
        expect((await accounts.byId(a.id))!.archived, isTrue);
      },
    );

    test('bringing it back works unless the name is now taken', () async {
      final a = await addAccount(draft('bKash'));
      await setArchived(a.id, archived: true);
      await addAccount(draft('bKash'));
      await expectError(
        setArchived(a.id, archived: false),
        FinanceError.nameTaken,
      );
      expect((await accounts.byId(a.id))!.archived, isTrue);
    });

    test('a soft-deleted account is never returned', () async {
      final a = await addAccount(draft('Gone'));
      await db.accountDao.softDelete(a.id);
      expect(await accounts.getAll(), isEmpty);
      expect(await accounts.byId(a.id), isNull);
      // The row is still in the table (soft delete).
      expect(await db.select(db.accounts).get(), hasLength(1));
    });

    test('the live list updates when accounts change', () async {
      final seen = <List<String>>[];
      final sub = accounts.watchAll().listen(
        (list) => seen.add(list.map((a) => a.name).toList()),
      );
      addTearDown(sub.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await addAccount(draft('A'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await addAccount(draft('B'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen.first, isEmpty);
      expect(seen.last, ['A', 'B']);
    });
  });

  group('categories', () {
    CategoryDraft cat(
      String name, {
      CategoryType type = CategoryType.expense,
    }) => CategoryDraft(
      name: name,
      type: type,
      iconKey: 'coffee',
      colorValue: 0xFFB7791F,
    );

    test(
      'a category the user makes is saved with its icon and colour',
      () async {
        final c = await addCategory(cat(' Coffee '));
        expect(c.name, 'Coffee');
        expect(c.isBuiltIn, isFalse);
        expect(c.iconKey, 'coffee');
        expect(c.colorValue, 0xFFB7791F);
        expect(c.type, CategoryType.expense);
      },
    );

    test(
      'the same name twice in one type is refused, in two types is fine',
      () async {
        await addCategory(cat('Bonus', type: CategoryType.income));
        await expectError(
          addCategory(cat('bonus', type: CategoryType.income)),
          FinanceError.nameTaken,
        );
        await addCategory(cat('Bonus', type: CategoryType.expense));
        expect(await categories.getAll(), hasLength(2));
      },
    );

    test('empty and too long names are refused', () async {
      await expectError(addCategory(cat(' ')), FinanceError.nameEmpty);
      await expectError(addCategory(cat('y' * 41)), FinanceError.nameTooLong);
    });

    test('a category made by the user can be renamed and restyled', () async {
      final c = await addCategory(cat('Coffee'));
      await updateCategory(
        c.copyWith(name: 'Tea', iconKey: 'home', colorValue: 0xFF1E7F48),
      );
      final saved = (await categories.byId(c.id))!;
      expect(saved.name, 'Tea');
      expect(saved.iconKey, 'home');
      expect(saved.colorValue, 0xFF1E7F48);
    });

    test(
      'a built-in category keeps its fixed name but can be restyled',
      () async {
        await FinanceDefaultsRepositoryImpl(db)
            .seedOnce(cashName: 'Cash', currency: Currencies.bdt);
        final food = (await categories.getAll()).firstWhere(
          (c) => c.systemKey == 'food',
        );
        await updateCategory(
          food.copyWith(
            name: 'Hacked',
            iconKey: 'home',
            colorValue: 0xFF000000,
          ),
        );
        final saved = (await categories.byId(food.id))!;
        expect(saved.name, isNull, reason: 'its text comes from translations');
        expect(saved.systemKey, 'food');
        expect(saved.iconKey, 'home');
        expect(saved.colorValue, 0xFF000000);
      },
    );

    test('archiving hides a category without deleting it', () async {
      final c = await addCategory(cat('Coffee'));
      await updateCategory(c.copyWith(archived: true));
      expect(await categories.getAll(includeArchived: false), isEmpty);
      expect(await categories.getAll(), hasLength(1));
    });
  });

  group('the starting data', () {
    late FinanceDefaultsRepositoryImpl defaults;
    setUp(() => defaults = FinanceDefaultsRepositoryImpl(db));

    test('adds one Cash account and the built-in categories', () async {
      final added = await defaults.seedOnce(
        cashName: 'ক্যাশ',
        currency: Currencies.bdt,
      );
      expect(added, isTrue);
      final all = await accounts.getAll();
      expect(all, hasLength(1));
      expect(all.single.name, 'ক্যাশ');
      expect(all.single.type, AccountType.cash);
      expect(all.single.currency, Currencies.bdt);
      expect(
        await categories.getAll(),
        hasLength(DefaultCategories.all.length),
      );
    });

    test('every built-in key is unique and has an icon and colour', () {
      final keys = DefaultCategories.all.map((c) => c.key).toList();
      expect(keys.toSet(), hasLength(keys.length));
      for (final c in DefaultCategories.all) {
        expect(CategoryStyle.iconKeys, contains(c.iconKey), reason: c.key);
        expect(c.colorValue >> 24, 0xFF, reason: '${c.key} is opaque');
      }
    });

    test('has both expense and income categories', () async {
      await defaults.seedOnce(cashName: 'Cash', currency: Currencies.bdt);
      final all = await categories.getAll();
      expect(all.where((c) => c.type == CategoryType.expense), isNotEmpty);
      expect(all.where((c) => c.type == CategoryType.income), isNotEmpty);
    });

    test('a second call adds nothing', () async {
      await defaults.seedOnce(cashName: 'Cash', currency: Currencies.bdt);
      final again = await defaults.seedOnce(
        cashName: 'Cash',
        currency: Currencies.bdt,
      );
      expect(again, isFalse);
      expect(await accounts.getAll(), hasLength(1));
      expect(
        await categories.getAll(),
        hasLength(DefaultCategories.all.length),
      );
    });

    test('two calls at the same moment add the data only once', () async {
      final results = await Future.wait([
        defaults.seedOnce(cashName: 'Cash', currency: Currencies.bdt),
        defaults.seedOnce(cashName: 'Cash', currency: Currencies.bdt),
        defaults.seedOnce(cashName: 'Cash', currency: Currencies.bdt),
      ]);
      expect(results.where((r) => r), hasLength(1));
      expect(await accounts.getAll(), hasLength(1));
      expect(
        await categories.getAll(),
        hasLength(DefaultCategories.all.length),
      );
    });

    test('if the user removes everything, it does not come back', () async {
      await defaults.seedOnce(cashName: 'Cash', currency: Currencies.bdt);
      for (final a in await accounts.getAll()) {
        await db.accountDao.softDelete(a.id);
      }
      for (final c in await categories.getAll()) {
        await updateCategory(c.copyWith(archived: true));
      }
      final again = await defaults.seedOnce(
        cashName: 'Cash',
        currency: Currencies.bdt,
      );
      expect(again, isFalse);
      expect(await accounts.getAll(), isEmpty);
      expect(await categories.getAll(includeArchived: false), isEmpty);
    });

    test('the seeded currency is the one given', () async {
      await defaults.seedOnce(
        cashName: 'Cash',
        currency: Currencies.byCode('USD')!,
      );
      expect((await accounts.getAll()).single.currency.code, 'USD');
    });
  });
}
