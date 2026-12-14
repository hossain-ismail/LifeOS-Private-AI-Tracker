import 'dart:async';

import 'package:get/get.dart';

import '../../profile/domain/currency.dart';
import '../domain/account.dart';
import '../domain/finance_use_cases.dart';
import '../domain/transaction_use_cases.dart';

/// State of the accounts list (S09): the live list and the totals.
class AccountsController extends GetxController {
  AccountsController({
    required WatchAccounts watchAccounts,
    required WatchBalanceChanges watchBalanceChanges,
  }) : _watchAccounts = watchAccounts,
       _watchBalanceChanges = watchBalanceChanges;

  final WatchAccounts _watchAccounts;
  final WatchBalanceChanges _watchBalanceChanges;
  StreamSubscription<List<Account>>? _subscription;
  StreamSubscription<Map<String, int>>? _changesSubscription;

  /// What the transactions add to or take from each account.
  final RxMap<String, int> changes = <String, int>{}.obs;

  final RxList<Account> accounts = <Account>[].obs;

  /// False until the first list arrives, so "no accounts yet" is not flashed.
  final RxBool loaded = false.obs;

  @override
  void onInit() {
    super.onInit();
    _subscription = _watchAccounts().listen((list) {
      accounts.assignAll(list);
      loaded.value = true;
    });
    _changesSubscription = _watchBalanceChanges().listen(changes.assignAll);
  }

  List<Account> get active => accounts.where((a) => !a.archived).toList();
  List<Account> get archived => accounts.where((a) => a.archived).toList();

  /// What is in [account] now: the opening balance plus what the
  /// transactions did. Worked out every time, never saved, so it always
  /// agrees with the transactions.
  int balanceOf(Account account) =>
      account.openingBalanceMinor + (changes[account.id] ?? 0);

  /// The total of the active accounts for each currency, the first account's
  /// currency first. Different currencies are never added together.
  List<MapEntry<Currency, int>> get totals {
    final sums = <Currency, int>{};
    for (final account in active) {
      sums[account.currency] =
          (sums[account.currency] ?? 0) + balanceOf(account);
    }
    return sums.entries.toList();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    _changesSubscription?.cancel();
    super.onClose();
  }
}
