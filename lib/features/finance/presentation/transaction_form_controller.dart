import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../profile/domain/currency.dart';
import '../domain/account.dart';
import '../domain/account_type.dart';
import '../domain/budget_use_cases.dart';
import '../domain/category.dart';
import '../domain/finance_rules.dart';
import '../domain/transaction.dart';
import '../domain/transaction_rules.dart';
import '../domain/transaction_type.dart';
import '../domain/transaction_use_cases.dart';
import 'budget_alert_text.dart';
import 'user_context.dart';

/// The amounts offered as quick buttons, in whole units of the currency.
const List<int> quickAmounts = [50, 100, 250, 500, 1000];

/// State of the add / change transaction screen (S08). It holds what the user
/// has typed and chosen and hands it to the use cases. Rules live in the
/// domain.
class TransactionFormController extends GetxController {
  TransactionFormController({
    required this.addTransaction,
    required this.updateTransaction,
    required this.addTransfer,
    required this.updateTransfer,
    required this.deleteTransaction,
    required this.loadAccounts,
    required this.loadCategories,
    required UserContext context,
    this.editing,
    TransactionType? initialType,
    void Function()? onDone,
    this.checkBudgetAlerts,
    void Function(List<String> messages)? onBudgetMessages,
  }) : _context = context,
       _onBudgetMessages = onBudgetMessages ?? _showBudgetSnackbars,
       _onDone = onDone ?? Get.back,
       type =
           (editing?.transaction.type ?? initialType ?? TransactionType.expense)
               .obs;

  final AddTransaction addTransaction;
  final UpdateTransaction updateTransaction;
  final AddTransfer addTransfer;
  final UpdateTransfer updateTransfer;
  final DeleteTransaction deleteTransaction;
  final Future<List<Account>> Function() loadAccounts;
  final Future<List<Category>> Function() loadCategories;
  final UserContext _context;
  final void Function() _onDone;

  /// Tells the user when a new expense pushed a budget past 80% or 100%.
  /// Optional: without it nothing is checked.
  final CheckBudgetAlerts? checkBudgetAlerts;
  final void Function(List<String> messages) _onBudgetMessages;

  /// The line being changed, or null when adding.
  final LedgerEntry? editing;

  bool get isEditing => editing != null;
  bool get isTransfer => type.value == TransactionType.transfer;

  UserClock get clock => _context.clock.value;

  // ---- what the user is entering ------------------------------------------

  final Rx<TransactionType> type;
  final RxString amountText = ''.obs;
  final Rxn<String> accountId = Rxn<String>();
  final Rxn<String> toAccountId = Rxn<String>();
  final Rxn<String> categoryId = Rxn<String>();
  late final Rx<CalendarDay> day = clock.today().obs;
  final RxString note = ''.obs;
  final RxList<TransactionItem> items = <TransactionItem>[].obs;

  late final TextEditingController amountField;
  late final TextEditingController noteField;

  // ---- what is available ---------------------------------------------------

  final RxList<Account> allAccounts = <Account>[].obs;
  final RxList<Category> allCategories = <Category>[].obs;
  final RxBool ready = false.obs;

  // ---- feedback -------------------------------------------------------------

  /// An [AmountError] or a [FinanceError], shown under the amount.
  final Rxn<Object> amountError = Rxn<Object>();
  final Rxn<FinanceError> accountError = Rxn<FinanceError>();
  final Rxn<FinanceError> categoryError = Rxn<FinanceError>();
  final Rxn<FinanceError> dateError = Rxn<FinanceError>();
  final Rxn<FinanceError> noteError = Rxn<FinanceError>();
  final Rxn<FinanceError> itemsError = Rxn<FinanceError>();
  final RxBool saveFailed = false.obs;
  final RxBool isSaving = false.obs;

  /// When editing: the moment saved before, so changing only the note does not
  /// move the time of day.
  DateTime? _originalMoment;
  String? _editingId;
  String? _groupId;

  @override
  void onInit() {
    super.onInit();
    amountField = TextEditingController();
    noteField = TextEditingController();
    _prefill();
    _load();
  }

  void _prefill() {
    final entry = editing;
    if (entry == null) return;
    final t = entry.transaction;
    _editingId = t.id;
    _groupId = t.transferGroupId;
    _originalMoment = t.occurredAt;
    accountId.value = t.accountId;
    toAccountId.value = entry.toAccountId;
    categoryId.value = t.categoryId;
    day.value = clock.dayOf(t.occurredAt);
    note.value = t.note ?? '';
    noteField.text = note.value;
    items.assignAll(t.items);
    // The amount's decimals depend on the account's currency, which is only
    // known once the accounts are loaded; see _load.
  }

  Future<void> _load() async {
    final accounts = await loadAccounts();
    final categories = await loadCategories();
    allAccounts.assignAll(accounts);
    allCategories.assignAll(categories);

    final entry = editing;
    if (entry != null) {
      final digits = _digitsFor(entry.transaction.accountId);
      amountText.value = NumberText.plainAmount(
        entry.transaction.amountMinor,
        digits,
        language: currentLanguage(),
      );
      amountField.text = amountText.value;
    } else {
      // A new transaction starts on the first account and, for an expense or
      // income, the first category of its kind: the quickest way to enter the
      // usual case, and every choice can be changed.
      accountId.value ??= accounts.where((a) => !a.archived).firstOrNull?.id;
      _chooseDefaultCategory();
    }
    ready.value = true;
  }

  int _digitsFor(String? accountId) {
    for (final a in allAccounts) {
      if (a.id == accountId) return a.currency.minorUnitDigits;
    }
    return Currencies.defaultCurrency.minorUnitDigits;
  }

  void _chooseDefaultCategory() {
    if (isTransfer) {
      categoryId.value = null;
      return;
    }
    final current = categoryId.value;
    if (current != null && categoriesForType.any((c) => c.id == current))
      return;
    categoryId.value = categoriesForType.firstOrNull?.id;
  }

  // ---- derived lists ---------------------------------------------------------

  /// Which kinds can be chosen. New: all three. Changing an expense or an
  /// income: those two. Changing a transfer: only transfer.
  List<TransactionType> get typeChoices {
    if (!isEditing) return TransactionType.values;
    if (editing!.isTransfer) return [TransactionType.transfer];
    return [TransactionType.expense, TransactionType.income];
  }

  /// Accounts that can be chosen: the active ones, and the one the line being
  /// changed already uses even if it was archived since.
  List<Account> get accountChoices {
    final keep = {
      if (editing != null) editing!.transaction.accountId,
      if (editing?.toAccountId != null) editing!.toAccountId!,
    };
    return allAccounts
        .where((a) => !a.archived || keep.contains(a.id))
        .toList();
  }

  List<Category> get categoriesForType {
    final wanted = type.value == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final keep = editing?.transaction.categoryId;
    return allCategories
        .where((c) => c.type == wanted && (!c.archived || c.id == keep))
        .toList();
  }

  Account? accountById(String? id) {
    for (final a in allAccounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// True when [c] is not the user's own currency. The currency is named in a
  /// form only then; for the user's own currency nothing needs saying.
  bool isForeign(Currency c) => c.code != _context.currency.value.code;

  /// The currency the amount is in: the (sending) account's.
  Currency get currency =>
      accountById(accountId.value)?.currency ?? _context.currency.value;

  // ---- what the user can do ----------------------------------------------------

  void setType(TransactionType value) {
    if (type.value == value) return;
    type.value = value;
    categoryError.value = null;
    if (value != TransactionType.expense) items.clear();
    if (value == TransactionType.transfer) {
      toAccountId.value ??= accountChoices
          .where((a) => a.id != accountId.value && a.currency == currency)
          .firstOrNull
          ?.id;
    }
    _chooseDefaultCategory();
  }

  void setAmount(String value) {
    amountText.value = value;
    amountError.value = null;
    saveFailed.value = false;
  }

  void useQuickAmount(int wholeUnits) {
    var scale = 1;
    for (var i = 0; i < currency.minorUnitDigits; i++) {
      scale *= 10;
    }
    final text = NumberText.plainAmount(
      wholeUnits * scale,
      currency.minorUnitDigits,
      language: currentLanguage(),
    );
    amountField.text = text;
    setAmount(text);
  }

  void setAccount(String id) {
    accountId.value = id;
    accountError.value = null;
    if (toAccountId.value == id) toAccountId.value = null;
  }

  void setToAccount(String id) {
    toAccountId.value = id;
    accountError.value = null;
  }

  void setCategory(String id) {
    categoryId.value = id;
    categoryError.value = null;
  }

  void setDay(CalendarDay value) {
    day.value = value;
    dateError.value = null;
  }

  void setNote(String value) {
    note.value = value;
    noteError.value = null;
  }

  void addItem(TransactionItem item) {
    items.add(item);
    itemsError.value = null;
  }

  void replaceItem(int index, TransactionItem item) {
    items[index] = item;
    itemsError.value = null;
  }

  void removeItem(int index) => items.removeAt(index);

  /// A gentle warning, or null: the products that have a price do not add up
  /// to the amount.
  ({int items, int total})? get itemsMismatch {
    final parsed = _parseAmount();
    if (!parsed.isValid) return null;
    if (!TransactionRules.itemsDisagree(parsed.minor!, items)) return null;
    return (
      items: TransactionRules.itemsPricedTotal(items),
      total: parsed.minor!,
    );
  }

  ParsedAmount _parseAmount() => AmountParser.parse(
    amountText.value,
    fractionDigits: currency.minorUnitDigits,
  );

  // ---- saving ----------------------------------------------------------------------

  void _clearErrors() {
    amountError.value = null;
    accountError.value = null;
    categoryError.value = null;
    dateError.value = null;
    noteError.value = null;
    itemsError.value = null;
    saveFailed.value = false;
  }

  /// The moment to record: the original one when the day did not change,
  /// otherwise the clock's moment for the chosen day.
  DateTime _moment() {
    final original = _originalMoment;
    if (original != null && clock.dayOf(original) == day.value) return original;
    return clock.momentFor(day.value);
  }

  Future<void> save() async {
    if (isSaving.value) return;
    _clearErrors();

    final amount = _parseAmount();
    if (!amount.isValid) {
      amountError.value = amount.error;
      return;
    }
    if (accountId.value == null) {
      accountError.value = FinanceError.accountUnavailable;
      return;
    }

    isSaving.value = true;
    var budgetMessages = <String>[];
    try {
      if (isTransfer) {
        if (toAccountId.value == null) {
          accountError.value = FinanceError.accountUnavailable;
          return;
        }
        final draft = TransferDraft(
          fromAccountId: accountId.value!,
          toAccountId: toAccountId.value!,
          amountMinor: amount.minor!,
          occurredAt: _moment(),
          note: note.value,
        );
        if (isEditing) {
          await updateTransfer(_groupId!, draft);
        } else {
          await addTransfer(draft);
        }
      } else {
        if (categoryId.value == null) {
          categoryError.value = FinanceError.categoryUnavailable;
          return;
        }
        final draft = TransactionDraft(
          type: type.value,
          accountId: accountId.value!,
          categoryId: categoryId.value!,
          amountMinor: amount.minor!,
          occurredAt: _moment(),
          note: note.value,
          items: type.value == TransactionType.expense
              ? items.toList()
              : const [],
        );
        if (isEditing) {
          await updateTransaction(_editingId!, draft);
        } else {
          final saved = await addTransaction(draft);
          budgetMessages = await _budgetMessages(saved);
        }
      }
      _onDone();
      if (budgetMessages.isNotEmpty) _onBudgetMessages(budgetMessages);
    } on FinanceException catch (e) {
      _show(e.error);
    } catch (_) {
      saveFailed.value = true;
    } finally {
      isSaving.value = false;
    }
  }

  /// The sentences for budgets the just-saved expense pushed to 80% or 100%.
  /// Saving has already succeeded, so a problem here only means no message.
  Future<List<String>> _budgetMessages(Transaction saved) async {
    final check = checkBudgetAlerts;
    if (check == null || saved.type != TransactionType.expense) return const [];
    try {
      final alerts = await check(
        expense: saved,
        currencyCode: currency.code,
        clock: clock,
        weekStart: _context.weekStart.value,
      );
      final language = currentLanguage();
      return [
        for (final a in alerts)
          budgetAlertMessage(a, allCategories.toList(), language),
      ];
    } catch (_) {
      return const [];
    }
  }

  static void _showBudgetSnackbars(List<String> messages) {
    for (final message in messages) {
      Get.snackbar(
        Strings.moneyBudgetTitle.text,
        message,
        duration: const Duration(seconds: 5),
      );
    }
  }

  /// Puts a refusal under the field it belongs to.
  void _show(FinanceError error) {
    switch (error) {
      case FinanceError.amountNotPositive:
      case FinanceError.amountTooLarge:
        amountError.value = error;
      case FinanceError.accountUnavailable:
      case FinanceError.sameAccount:
      case FinanceError.differentCurrency:
        accountError.value = error;
      case FinanceError.categoryUnavailable:
      case FinanceError.categoryTypeMismatch:
        categoryError.value = error;
      case FinanceError.futureDate:
        dateError.value = error;
      case FinanceError.noteTooLong:
        noteError.value = error;
      case FinanceError.itemInvalid:
        itemsError.value = error;
      case FinanceError.nameEmpty:
      case FinanceError.nameTooLong:
      case FinanceError.nameTaken:
      case FinanceError.notFound:
      case FinanceError.budgetExists:
        saveFailed.value = true;
    }
  }

  /// Deletes what is being changed (both halves of a transfer) and closes.
  Future<void> delete() async {
    if (!isEditing || isSaving.value) return;
    isSaving.value = true;
    try {
      await deleteTransaction(_editingId!);
      _onDone();
    } catch (_) {
      saveFailed.value = true;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    amountField.dispose();
    noteField.dispose();
    super.onClose();
  }
}
