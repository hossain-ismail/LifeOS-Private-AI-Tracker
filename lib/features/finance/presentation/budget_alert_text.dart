import '../../../app/translations/strings.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/app_language.dart';
import '../../profile/domain/currency.dart';
import '../domain/budget_status.dart';
import '../domain/budget_use_cases.dart';
import '../domain/category.dart';
import 'finance_labels.dart';

/// The sentence for a budget that has just reached 80% or 100%.
String budgetAlertMessage(
  BudgetAlert alert,
  List<Category> categories,
  AppLanguage language,
) {
  final budget = alert.status.budget;
  var name = Strings.budgetTotalTitle.text;
  for (final c in categories) {
    if (c.id == budget.categoryId) name = categoryLabel(c);
  }
  final currency =
      Currencies.byCode(budget.currencyCode) ?? Currencies.defaultCurrency;
  String money(int minor) =>
      NumberText.money(minor, currency, language: language);

  return alert.level == BudgetLevel.over
      ? Strings.budgetAlertOver.withParams({
          'name': name,
          'spent': money(alert.status.spentMinor),
          'limit': money(alert.status.limitMinor),
        })
      : Strings.budgetAlertWarning.withParams({
          'name': name,
          'percent': NumberText.digits('${alert.status.percent}', language),
        });
}
