import '../../../shared/time/user_clock.dart';
import 'account_type.dart';
import 'budget.dart';
import 'budget_repository.dart';
import 'budget_rules.dart';
import 'budget_status.dart';
import 'finance_repositories.dart';
import 'finance_rules.dart';
import 'transaction.dart';
import 'transaction_repository.dart';

/// Adds up what was spent for one budget from the per-category totals: only
/// its currency counts, and only its category unless it covers everything.
abstract class BudgetSpend {
  static int of(Budget budget, List<CategorySpend> spends) {
    var sum = 0;
    for (final s in spends) {
      if (s.currencyCode != budget.currencyCode) continue;
      if (!budget.isTotal && s.categoryId != budget.categoryId) continue;
      sum += s.spentMinor;
    }
    return sum;
  }
}

class WatchBudgets {
  const WatchBudgets(this._repository);
  final BudgetRepository _repository;

  Stream<List<Budget>> call() => _repository.watchAll();
}

class WatchCategorySpend {
  const WatchCategorySpend(this._transactions);
  final TransactionRepository _transactions;

  Stream<List<CategorySpend>> call(PeriodRange range) => _transactions
      .watchSpendByCategory(fromUtc: range.startUtc, toUtc: range.endUtc);
}

class AddBudget {
  const AddBudget(this._budgets, this._categories);
  final BudgetRepository _budgets;
  final CategoryRepository _categories;

  /// Throws [FinanceException] when the limit or category is not acceptable,
  /// or the same thing already has a budget for that period.
  Future<Budget> call(BudgetDraft draft) async {
    final problem = BudgetRules.amountProblem(draft.amountMinor);
    if (problem != null) throw FinanceException(problem);

    final categoryId = draft.categoryId;
    if (categoryId != null) {
      final category = await _categories.byId(categoryId);
      if (category == null || category.archived) {
        throw const FinanceException(FinanceError.categoryUnavailable);
      }
      if (category.type != CategoryType.expense) {
        throw const FinanceException(FinanceError.categoryTypeMismatch);
      }
    }

    final existing = await _budgets.getAll();
    final clash = existing.any(
      (b) => BudgetRules.sameTarget(
        b,
        categoryId: categoryId,
        period: draft.period,
        currencyCode: draft.currencyCode,
      ),
    );
    if (clash) throw const FinanceException(FinanceError.budgetExists);
    return _budgets.add(draft);
  }
}

class UpdateBudgetAmount {
  const UpdateBudgetAmount(this._budgets);
  final BudgetRepository _budgets;

  Future<void> call(String id, int amountMinor) async {
    final problem = BudgetRules.amountProblem(amountMinor);
    if (problem != null) throw FinanceException(problem);
    if (await _budgets.byId(id) == null) {
      throw const FinanceException(FinanceError.notFound);
    }
    await _budgets.updateAmount(id, amountMinor);
  }
}

class DeleteBudget {
  const DeleteBudget(this._budgets);
  final BudgetRepository _budgets;

  Future<void> call(String id) async {
    if (await _budgets.byId(id) == null) {
      throw const FinanceException(FinanceError.notFound);
    }
    await _budgets.delete(id);
  }
}

/// A budget that a new expense has just pushed to a higher level.
class BudgetAlert {
  const BudgetAlert({required this.status, required this.level});

  final BudgetStatus status;
  final BudgetLevel level;
}

class CheckBudgetAlerts {
  const CheckBudgetAlerts(this._budgets, this._transactions);
  final BudgetRepository _budgets;
  final TransactionRepository _transactions;

  /// Which budgets did the just-saved [expense] (in [currencyCode]) push past
  /// 80% or 100%? Each budget is judged in the period the expense falls in.
  Future<List<BudgetAlert>> call({
    required Transaction expense,
    required String currencyCode,
    required UserClock clock,
    required int weekStart,
  }) async {
    final alerts = <BudgetAlert>[];
    final day = clock.dayOf(expense.occurredAt);
    for (final budget in await _budgets.getAll()) {
      if (budget.currencyCode != currencyCode) continue;
      if (!budget.isTotal && budget.categoryId != expense.categoryId) continue;

      final range = BudgetPeriods.containing(
        budget.period,
        day,
        clock,
        weekStart: weekStart,
      );
      // A budget set after that period ended does not apply to it.
      if (range.endExclusive.compareTo(budget.startDay) <= 0) continue;

      final spends = await _transactions.spendByCategory(
        fromUtc: range.startUtc,
        toUtc: range.endUtc,
      );
      final spent = BudgetSpend.of(budget, spends);
      final level = BudgetCalculator.crossed(
        spentNow: spent,
        addedMinor: expense.amountMinor,
        limit: budget.amountMinor,
      );
      if (level != null) {
        alerts.add(
          BudgetAlert(
            status: BudgetCalculator.status(budget, spent, range, day),
            level: level,
          ),
        );
      }
    }
    return alerts;
  }
}
