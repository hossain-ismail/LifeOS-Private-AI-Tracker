import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/currency.dart';
import '../domain/account_type.dart';
import '../domain/budget.dart';
import '../domain/budget_use_cases.dart';
import '../domain/category.dart';
import '../domain/finance_rules.dart';
import 'budgets_controller.dart';
import 'user_context.dart';

/// State of the add / change budget screen.
class BudgetFormController extends GetxController {
  BudgetFormController({
    required this.addBudget,
    required this.updateAmount,
    required this.deleteBudget,
    required this.budgets,
    required UserContext context,
    this.editing,
    BudgetPeriod initialPeriod = BudgetPeriod.monthly,
    void Function()? onDone,
  }) : _context = context,
       _onDone = onDone ?? Get.back,
       period = (editing?.period ?? initialPeriod).obs,
       categoryId = Rxn<String>(editing?.categoryId);

  final AddBudget addBudget;
  final UpdateBudgetAmount updateAmount;
  final DeleteBudget deleteBudget;

  /// Gives the categories and the budgets that already exist.
  final BudgetsController budgets;
  final UserContext _context;
  final void Function() _onDone;

  /// The budget being changed, or null when adding.
  final Budget? editing;
  bool get isEditing => editing != null;

  final Rx<BudgetPeriod> period;

  /// What it limits; null means all spending.
  final Rxn<String> categoryId;
  final RxString amountText = ''.obs;
  late final TextEditingController amountField;

  final Rxn<Object> amountError = Rxn<Object>(); // AmountError or FinanceError
  final Rxn<FinanceError> targetError = Rxn<FinanceError>();
  final RxBool saveFailed = false.obs;
  final RxBool isSaving = false.obs;

  /// True when the budget is in a currency other than the user's own.
  bool get isForeign => currency.code != _context.currency.value.code;

  Currency get currency =>
      editing == null ? _context.currency.value : _editingCurrency;

  Currency get _editingCurrency =>
      Currencies.byCode(editing!.currencyCode) ?? Currencies.defaultCurrency;

  @override
  void onInit() {
    super.onInit();
    amountField = TextEditingController();
    final b = editing;
    if (b != null) {
      amountText.value = NumberText.plainAmount(
        b.amountMinor,
        _editingCurrency.minorUnitDigits,
        language: currentLanguage(),
      );
      amountField.text = amountText.value;
    }
  }

  /// What the budget can be for: all spending, and every expense category that
  /// is not hidden and has no budget yet for this period. When changing a
  /// budget, only what it already is.
  List<Category?> get targetChoices {
    if (isEditing) return [budgets.categoryById(editing!.categoryId)];
    final taken = {
      for (final b in budgets.budgets)
        if (b.period == period.value) b.categoryId,
    };
    return [
      if (!taken.contains(null)) null,
      for (final c in budgets.categories)
        if (c.type == CategoryType.expense &&
            !c.archived &&
            !taken.contains(c.id))
          c,
    ];
  }

  void setPeriod(BudgetPeriod value) {
    if (isEditing) return;
    period.value = value;
    // The chosen category may already have a budget in the other period.
    final choices = targetChoices.map((c) => c?.id).toSet();
    if (!choices.contains(categoryId.value)) {
      categoryId.value = choices.isEmpty ? null : choices.first;
    }
    targetError.value = null;
  }

  void setTarget(String? id) {
    categoryId.value = id;
    targetError.value = null;
  }

  void setAmount(String value) {
    amountText.value = value;
    amountError.value = null;
    saveFailed.value = false;
  }

  Future<void> save() async {
    if (isSaving.value) return;
    amountError.value = null;
    targetError.value = null;
    saveFailed.value = false;

    final parsed = AmountParser.parse(
      amountText.value,
      fractionDigits: currency.minorUnitDigits,
    );
    if (!parsed.isValid) {
      amountError.value = parsed.error;
      return;
    }

    isSaving.value = true;
    try {
      if (isEditing) {
        await updateAmount(editing!.id, parsed.minor!);
      } else {
        await addBudget(
          BudgetDraft(
            categoryId: categoryId.value,
            amountMinor: parsed.minor!,
            period: period.value,
            currencyCode: currency.code,
            startDay: _context.clock.value.today(),
          ),
        );
      }
      _onDone();
    } on FinanceException catch (e) {
      switch (e.error) {
        case FinanceError.amountNotPositive:
        case FinanceError.amountTooLarge:
          amountError.value = e.error;
        case FinanceError.budgetExists:
        case FinanceError.categoryUnavailable:
        case FinanceError.categoryTypeMismatch:
          targetError.value = e.error;
        default:
          saveFailed.value = true;
      }
    } catch (_) {
      saveFailed.value = true;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> delete() async {
    if (!isEditing || isSaving.value) return;
    isSaving.value = true;
    try {
      await deleteBudget(editing!.id);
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
    super.onClose();
  }
}
