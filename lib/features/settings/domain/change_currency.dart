import '../../profile/domain/currency.dart';

/// Changes the user's currency. Nothing is converted: what was recorded in the
/// old currency keeps its numbers and is read in the new one. Accounts in any
/// other currency are left alone.
abstract class ChangeCurrency {
  Future<void> call(Currency to);
}
