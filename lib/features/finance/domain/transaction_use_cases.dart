import 'package:characters/characters.dart';

import 'account.dart';
import 'account_type.dart';
import 'category.dart';
import 'finance_repositories.dart';
import 'finance_rules.dart';
import 'transaction.dart';
import 'transaction_repository.dart';
import 'transaction_rules.dart';
import 'transaction_type.dart';

class WatchTransactions {
  const WatchTransactions(this._repository);
  final TransactionRepository _repository;

  Stream<List<Transaction>> call({DateTime? fromUtc, DateTime? toUtc}) =>
      _repository.watch(fromUtc: fromUtc, toUtc: toUtc);
}

/// What expenses (or incomes) added up to per category in a period.
class WatchCategoryTotals {
  const WatchCategoryTotals(this._repository);
  final TransactionRepository _repository;

  Stream<List<CategorySpend>> call({
    required TransactionType type,
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => _repository.watchCategoryTotals(
    type: type,
    fromUtc: fromUtc,
    toUtc: toUtc,
  );
}

class WatchBalanceChanges {
  const WatchBalanceChanges(this._repository);
  final TransactionRepository _repository;

  Stream<Map<String, int>> call() => _repository.watchBalanceChanges();
}

class WatchPeriodTotals {
  const WatchPeriodTotals(this._repository);
  final TransactionRepository _repository;

  Stream<Map<String, PeriodTotals>> call({
    required DateTime fromUtc,
    required DateTime toUtc,
  }) => _repository.watchTotals(fromUtc: fromUtc, toUtc: toUtc);
}

/// What the add and change use cases share.
class _Checks {
  _Checks(this.accounts, this.categories, this.now);

  final AccountRepository accounts;
  final CategoryRepository categories;
  final DateTime Function() now;

  Never fail(FinanceError error) => throw FinanceException(error);

  /// The account must exist. A new transaction cannot use an archived one;
  /// a transaction being changed may keep the one it already has.
  Future<Account> account(String id, {String? alreadyUsing}) async {
    final found = await accounts.byId(id);
    if (found == null) fail(FinanceError.accountUnavailable);
    if (found.archived && id != alreadyUsing) {
      fail(FinanceError.accountUnavailable);
    }
    return found;
  }

  Future<Category> category(
    String id,
    TransactionType type, {
    String? alreadyUsing,
  }) async {
    final found = await categories.byId(id);
    if (found == null) fail(FinanceError.categoryUnavailable);
    if (found.archived && id != alreadyUsing) {
      fail(FinanceError.categoryUnavailable);
    }
    final wanted = type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    if (found.type != wanted) fail(FinanceError.categoryTypeMismatch);
    return found;
  }

  void common({
    required int amountMinor,
    required DateTime occurredAt,
    required String? note,
  }) {
    final problem =
        TransactionRules.amountProblem(amountMinor) ??
        TransactionRules.dateProblem(occurredAt, now()) ??
        TransactionRules.noteProblem(TransactionRules.normalizeNote(note));
    if (problem != null) fail(problem);
  }

  TransactionDraft cleaned(TransactionDraft d) => TransactionDraft(
    type: d.type,
    accountId: d.accountId,
    categoryId: d.categoryId,
    amountMinor: d.amountMinor,
    occurredAt: TransactionRules.toMillis(d.occurredAt),
    note: TransactionRules.normalizeNote(d.note),
    items: d.items.map(TransactionRules.cleanItem).toList(),
    source: d.source,
  );

  TransferDraft cleanedTransfer(TransferDraft d) => TransferDraft(
    fromAccountId: d.fromAccountId,
    toAccountId: d.toAccountId,
    amountMinor: d.amountMinor,
    occurredAt: TransactionRules.toMillis(d.occurredAt),
    note: TransactionRules.normalizeNote(d.note),
    source: d.source,
  );

  Future<void> checkSimple(TransactionDraft d, {Transaction? existing}) async {
    if (d.type == TransactionType.transfer) fail(FinanceError.itemInvalid);
    common(amountMinor: d.amountMinor, occurredAt: d.occurredAt, note: d.note);
    if (d.type == TransactionType.income && d.items.isNotEmpty) {
      fail(FinanceError.itemInvalid);
    }
    final problem = TransactionRules.itemsProblem(d.items);
    if (problem != null) fail(problem);
    await account(d.accountId, alreadyUsing: existing?.accountId);
    await category(d.categoryId, d.type, alreadyUsing: existing?.categoryId);
  }

  Future<void> checkTransfer(
    TransferDraft d, {
    Transaction? existingFrom,
    Transaction? existingTo,
  }) async {
    common(amountMinor: d.amountMinor, occurredAt: d.occurredAt, note: d.note);
    if (d.fromAccountId == d.toAccountId) fail(FinanceError.sameAccount);
    final from = await account(
      d.fromAccountId,
      alreadyUsing: existingFrom?.accountId,
    );
    final to = await account(
      d.toAccountId,
      alreadyUsing: existingTo?.accountId,
    );
    if (from.currency != to.currency) fail(FinanceError.differentCurrency);
  }
}

class AddTransaction {
  AddTransaction(
    this._transactions,
    AccountRepository accounts,
    CategoryRepository categories,
    DateTime Function() now,
  ) : _checks = _Checks(accounts, categories, now);

  final TransactionRepository _transactions;
  final _Checks _checks;

  /// Saves an expense or an income. Throws [FinanceException] when something
  /// is not acceptable, and saves nothing.
  Future<Transaction> call(TransactionDraft draft) async {
    await _checks.checkSimple(draft);
    return _transactions.addSimple(_checks.cleaned(draft));
  }
}

class UpdateTransaction {
  UpdateTransaction(
    this._transactions,
    AccountRepository accounts,
    CategoryRepository categories,
    DateTime Function() now,
  ) : _checks = _Checks(accounts, categories, now);

  final TransactionRepository _transactions;
  final _Checks _checks;

  Future<void> call(String id, TransactionDraft draft) async {
    final existing = await _transactions.byId(id);
    if (existing == null || existing.isTransfer) {
      throw const FinanceException(FinanceError.notFound);
    }
    await _checks.checkSimple(draft, existing: existing);
    await _transactions.updateSimple(id, _checks.cleaned(draft));
  }
}

class AddTransfer {
  AddTransfer(
    this._transactions,
    AccountRepository accounts,
    CategoryRepository categories,
    DateTime Function() now,
  ) : _checks = _Checks(accounts, categories, now);

  final TransactionRepository _transactions;
  final _Checks _checks;

  Future<List<Transaction>> call(TransferDraft draft) async {
    await _checks.checkTransfer(draft);
    return _transactions.addTransfer(_checks.cleanedTransfer(draft));
  }
}

class UpdateTransfer {
  UpdateTransfer(
    this._transactions,
    AccountRepository accounts,
    CategoryRepository categories,
    DateTime Function() now,
  ) : _checks = _Checks(accounts, categories, now);

  final TransactionRepository _transactions;
  final _Checks _checks;

  Future<void> call(String groupId, TransferDraft draft) async {
    final rows = await _transactions.group(groupId);
    Transaction? out;
    Transaction? into;
    for (final r in rows) {
      if (r.direction == TransferDirection.outgoing) out = r;
      if (r.direction == TransferDirection.incoming) into = r;
    }
    if (out == null || into == null) {
      throw const FinanceException(FinanceError.notFound);
    }
    await _checks.checkTransfer(draft, existingFrom: out, existingTo: into);
    await _transactions.updateTransfer(groupId, _checks.cleanedTransfer(draft));
  }
}

class DeleteTransaction {
  const DeleteTransaction(this._transactions);
  final TransactionRepository _transactions;

  /// Deletes [id], or both halves of a transfer.
  Future<void> call(String id) async {
    if (await _transactions.byId(id) == null) {
      throw const FinanceException(FinanceError.notFound);
    }
    await _transactions.delete(id);
  }
}

/// How many characters a note may have, for a counter on the screen.
int noteLength(String? note) => note?.characters.length ?? 0;
