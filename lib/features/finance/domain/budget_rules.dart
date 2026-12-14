import '../../../shared/format/number_text.dart';
import 'budget.dart';
import 'finance_rules.dart';

abstract class BudgetRules {
  /// The error for a limit, or null when it is fine.
  static FinanceError? amountProblem(int minor) {
    if (minor <= 0) return FinanceError.amountNotPositive;
    if (minor > AmountParser.maxMinor) return FinanceError.amountTooLarge;
    return null;
  }

  /// Two budgets clash when they limit the same thing for the same period in
  /// the same currency.
  static bool sameTarget(
    Budget a, {
    required String? categoryId,
    required BudgetPeriod period,
    required String currencyCode,
  }) =>
      a.categoryId == categoryId &&
      a.period == period &&
      a.currencyCode == currencyCode;
}
