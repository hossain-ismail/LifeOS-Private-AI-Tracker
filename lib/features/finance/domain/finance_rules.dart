import 'package:characters/characters.dart';

import '../../../shared/format/number_text.dart';
import 'account_type.dart';

/// Why a save was refused.
enum FinanceError {
  nameEmpty,
  nameTooLong,
  nameTaken,
  amountTooLarge,
  notFound,
  amountNotPositive,
  accountUnavailable,
  categoryUnavailable,
  categoryTypeMismatch,
  sameAccount,
  differentCurrency,
  futureDate,
  noteTooLong,
  itemInvalid,
  budgetExists,
}

class FinanceException implements Exception {
  const FinanceException(this.error);

  final FinanceError error;

  @override
  String toString() => 'FinanceException($error)';
}

/// The rules for what a name or an amount may be. Pure functions, no screen,
/// no database.
abstract class FinanceRules {
  /// Longest name, counted in what the user sees as characters (so a Bengali
  /// conjunct counts as one, not as several code points).
  static const int maxNameLength = 40;

  /// Trims the ends and turns any run of spaces into one space.
  static String normalizeName(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// The error for [raw] as a name, or null when it is fine.
  static FinanceError? nameProblem(String raw) {
    final name = normalizeName(raw);
    if (name.isEmpty) return FinanceError.nameEmpty;
    if (name.characters.length > maxNameLength) return FinanceError.nameTooLong;
    return null;
  }

  /// Two names are the same when only capital letters or spacing differ.
  static String nameKey(String name) => normalizeName(name).toLowerCase();

  /// The error for an opening balance, or null when it is fine. It may be
  /// negative, but not beyond the biggest amount the app handles.
  static FinanceError? openingBalanceProblem(int minor) =>
      minor.abs() > AmountParser.maxMinor ? FinanceError.amountTooLarge : null;
}

/// Account types in the order shown when adding an account.
const List<AccountType> accountTypeOrder = [
  AccountType.cash,
  AccountType.mobile,
  AccountType.bank,
  AccountType.other,
];

/// Suggested account names for a currency, shown as chips. No location is
/// used: only the currency the user chose.
abstract class AccountSuggestions {
  static List<String> forCurrency(String currencyCode) =>
      switch (currencyCode) {
        'BDT' => const ['bKash', 'Nagad', 'Rocket', 'Upay'],
        'INR' => const ['Paytm', 'PhonePe', 'Google Pay'],
        'PKR' => const ['JazzCash', 'Easypaisa'],
        _ => const [],
      };
}
