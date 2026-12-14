import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/format/number_text.dart';
import '../domain/account_type.dart';
import '../domain/category.dart';
import '../domain/finance_rules.dart';
import '../domain/transaction_rules.dart';

/// Words, icons and colours for the finance screens.
AppString accountTypeLabel(AccountType type) => switch (type) {
  AccountType.cash => Strings.accountTypeCash,
  AccountType.mobile => Strings.accountTypeMobile,
  AccountType.bank => Strings.accountTypeBank,
  AccountType.other => Strings.accountTypeOther,
};

IconData accountTypeIcon(AccountType type) => switch (type) {
  AccountType.cash => Icons.payments_outlined,
  AccountType.mobile => Icons.smartphone,
  AccountType.bank => Icons.account_balance_outlined,
  AccountType.other => Icons.public,
};

Color accountTypeColor(AccountType type) => switch (type) {
  AccountType.cash => AppColors.amber,
  AccountType.mobile => const Color(0xFFC2185B),
  AccountType.bank => AppColors.primary,
  AccountType.other => AppColors.indigo,
};

/// The name to show for a category: the user's own name, or the translated
/// name of a built-in one.
String categoryLabel(Category category) {
  final own = category.name;
  if (own != null) return own;
  return switch (category.systemKey) {
    'food' => Strings.catFood.text,
    'groceries' => Strings.catGroceries.text,
    'transport' => Strings.catTransport.text,
    'bills' => Strings.catBills.text,
    'shopping' => Strings.catShopping.text,
    'health' => Strings.catHealth.text,
    'education' => Strings.catEducation.text,
    'entertainment' => Strings.catEntertainment.text,
    'rent' => Strings.catRent.text,
    'other_expense' => Strings.catOtherExpense.text,
    'salary' => Strings.catSalary.text,
    'business' => Strings.catBusiness.text,
    'gift' => Strings.catGift.text,
    'other_income' => Strings.catOtherIncome.text,
    _ => Strings.catOtherExpense.text,
  };
}

/// Every built-in key has a translation. (Used by a test.)
List<String> get builtInCategoryKeys => const [
  'food',
  'groceries',
  'transport',
  'bills',
  'shopping',
  'health',
  'education',
  'entertainment',
  'rent',
  'other_expense',
  'salary',
  'business',
  'gift',
  'other_income',
];

const Map<String, IconData> _icons = {
  'restaurant': Icons.restaurant,
  'shopping_cart': Icons.shopping_cart_outlined,
  'directions_bus': Icons.directions_bus_outlined,
  'receipt': Icons.receipt_long_outlined,
  'shopping_bag': Icons.shopping_bag_outlined,
  'favorite': Icons.favorite_border,
  'school': Icons.school_outlined,
  'movie': Icons.movie_outlined,
  'home': Icons.home_outlined,
  'payments': Icons.payments_outlined,
  'business_center': Icons.business_center_outlined,
  'card_giftcard': Icons.card_giftcard,
  'savings': Icons.savings_outlined,
  'flight': Icons.flight_outlined,
  'pets': Icons.pets,
  'fitness_center': Icons.fitness_center,
  'phone_android': Icons.phone_android,
  'wifi': Icons.wifi,
  'coffee': Icons.coffee_outlined,
  'more_horiz': Icons.more_horiz,
};

IconData categoryIcon(String key) => _icons[key] ?? Icons.category_outlined;

/// Text for a refused save, shown under the field it belongs to.
AppString financeErrorText(FinanceError error) => switch (error) {
  FinanceError.nameEmpty => Strings.errNameEmpty,
  FinanceError.nameTooLong => Strings.errNameTooLong,
  FinanceError.nameTaken => Strings.errNameTaken,
  FinanceError.amountTooLarge => Strings.errAmountTooLarge,
  FinanceError.notFound => Strings.errSaveFailed,
  FinanceError.amountNotPositive => Strings.errAmountNotPositive,
  FinanceError.accountUnavailable => Strings.errAccountUnavailable,
  FinanceError.categoryUnavailable => Strings.errCategoryUnavailable,
  FinanceError.categoryTypeMismatch => Strings.errCategoryMismatch,
  FinanceError.sameAccount => Strings.errSameAccount,
  FinanceError.differentCurrency => Strings.errDifferentCurrency,
  FinanceError.futureDate => Strings.errFutureDate,
  FinanceError.noteTooLong => Strings.errNoteTooLong,
  FinanceError.itemInvalid => Strings.errItemInvalid,
  FinanceError.budgetExists => Strings.errBudgetExists,
};

String financeErrorMessage(FinanceError error) => switch (error) {
  FinanceError.nameTooLong => Strings.errNameTooLong.withParams({
    'max': '${FinanceRules.maxNameLength}',
  }),
  FinanceError.noteTooLong => Strings.errNoteTooLong.withParams({
    'max': '${TransactionRules.maxNoteLength}',
  }),
  _ => financeErrorText(error).text,
};

AppString amountErrorText(AmountError error) => switch (error) {
  AmountError.empty || AmountError.notANumber => Strings.errAmountInvalid,
  AmountError.tooManyDecimals => Strings.errAmountDecimals,
  AmountError.tooLarge => Strings.errAmountTooLarge,
};
