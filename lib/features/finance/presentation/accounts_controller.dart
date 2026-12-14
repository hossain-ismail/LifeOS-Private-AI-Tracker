import 'dart:async';

import 'package:get/get.dart';

import '../../profile/domain/currency.dart';
import '../domain/account.dart';
import '../domain/finance_use_cases.dart';

/// State of the accounts list (S09): the live list and the totals.
class AccountsController extends GetxController {
  AccountsController({required WatchAccounts watchAccounts})
    : _watchAccounts = watchAccounts;

  final WatchAccounts _watchAccounts;
  StreamSubscription<List<Account>>? _subscription;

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
  }

  List<Account> get active => accounts.where((a) => !a.archived).toList();
  List<Account> get archived => accounts.where((a) => a.archived).toList();

  /// What is in [account] now. The transactions of F05 will be added here;
  /// until then it is the opening balance.
  int balanceOf(Account account) => account.openingBalanceMinor;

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
    super.onClose();
  }
}
