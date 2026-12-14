import '../../profile/domain/currency.dart';
import 'account_type.dart';

/// A place the user's money is kept.
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.openingBalanceMinor,
    required this.archived,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final AccountType type;
  final Currency currency;

  /// Money in the account at the start, in the currency's smallest unit.
  final int openingBalanceMinor;

  /// Hidden from new entries but kept for old transactions.
  final bool archived;
  final int sortOrder;

  Account copyWith({
    String? name,
    AccountType? type,
    int? openingBalanceMinor,
    bool? archived,
  }) => Account(
    id: id,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency,
    openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
    archived: archived ?? this.archived,
    sortOrder: sortOrder,
  );
}

/// What the user types to create an account.
class AccountDraft {
  const AccountDraft({
    required this.name,
    required this.type,
    required this.currency,
    this.openingBalanceMinor = 0,
  });

  final String name;
  final AccountType type;
  final Currency currency;
  final int openingBalanceMinor;
}
