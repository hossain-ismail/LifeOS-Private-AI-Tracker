import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/currency.dart';
import '../domain/account.dart';
import '../domain/account_type.dart';
import '../domain/finance_rules.dart';
import '../domain/finance_use_cases.dart';

/// State of the add / edit account screen. It holds what the user typed and
/// hands it to the use cases; the rules live in the domain.
class AccountFormController extends GetxController {
  AccountFormController({
    required this.addAccount,
    required this.updateAccount,
    required this.setArchived,
    required Currency defaultCurrency,
    this.editing,
    void Function()? onDone,
  }) : _onDone = onDone ?? Get.back,
       currency = (editing?.currency ?? defaultCurrency).obs,
       type = (editing?.type ?? AccountType.mobile).obs {
    if (editing != null) {
      name.value = editing!.name;
      openingText.value = _openingToText(editing!);
    }
    nameField = TextEditingController(text: name.value);
    openingField = TextEditingController(text: openingText.value);
  }

  final AddAccount addAccount;
  final UpdateAccount updateAccount;
  final SetAccountArchived setArchived;
  final Account? editing;
  final void Function() _onDone;

  bool get isEditing => editing != null;

  final RxString name = ''.obs;
  final RxString openingText = ''.obs;

  /// The text boxes' own controllers. They live here, not in the page, so the
  /// text survives a rotation and a suggestion can fill the name.
  late final TextEditingController nameField;
  late final TextEditingController openingField;
  final Rx<AccountType> type;
  final Rx<Currency> currency;

  final Rxn<FinanceError> nameError = Rxn<FinanceError>();
  final Rxn<Object> amountError = Rxn<Object>(); // AmountError or FinanceError
  final RxBool saveFailed = false.obs;
  final RxBool isSaving = false.obs;

  /// The archived state of the account being edited, as it is now.
  late final RxBool archived = (editing?.archived ?? false).obs;

  String _openingToText(Account account) => account.openingBalanceMinor == 0
      ? ''
      : NumberText.plainAmount(
          account.openingBalanceMinor,
          account.currency.minorUnitDigits,
          language: currentLanguage(),
        );

  /// Names to offer as chips (only when adding).
  List<String> get suggestions {
    // Read the currency first, in every case, so a screen showing this always
    // listens for changes (GetX requires an Obx to read something observable).
    final code = currency.value.code;
    return isEditing ? const [] : AccountSuggestions.forCurrency(code);
  }

  void setName(String value) {
    name.value = value;
    nameError.value = null;
    saveFailed.value = false;
  }

  void setOpening(String value) {
    openingText.value = value;
    amountError.value = null;
    saveFailed.value = false;
  }

  void setType(AccountType value) => type.value = value;

  void setCurrency(Currency value) {
    if (!isEditing) currency.value = value;
  }

  void useSuggestion(String suggestion) {
    nameField.text = suggestion;
    setName(suggestion);
  }

  /// Reads the opening balance. An empty box means 0. A leading minus (or the
  /// "−" sign) means money owed, like a credit card.
  ParsedAmount _parseOpening() {
    var text = openingText.value.trim();
    if (text.isEmpty) return const ParsedAmount.ok(0);
    var negative = false;
    if (text.startsWith('-') || text.startsWith('−')) {
      negative = true;
      text = text.substring(1);
    }
    final parsed = AmountParser.parse(
      text,
      fractionDigits: currency.value.minorUnitDigits,
    );
    if (!parsed.isValid || !negative) return parsed;
    return ParsedAmount.ok(-parsed.minor!);
  }

  /// Saves and closes the screen. Shows the problem under the field instead
  /// if something is not acceptable.
  Future<void> save() async {
    if (isSaving.value) return;
    nameError.value = null;
    amountError.value = null;
    saveFailed.value = false;

    final opening = _parseOpening();
    if (!opening.isValid) {
      amountError.value = opening.error;
      return;
    }

    isSaving.value = true;
    try {
      if (isEditing) {
        await updateAccount(
          editing!.copyWith(
            name: name.value,
            type: type.value,
            openingBalanceMinor: opening.minor!,
            archived: archived.value,
          ),
        );
      } else {
        await addAccount(
          AccountDraft(
            name: name.value,
            type: type.value,
            currency: currency.value,
            openingBalanceMinor: opening.minor!,
          ),
        );
      }
      _onDone();
    } on FinanceException catch (e) {
      if (e.error == FinanceError.amountTooLarge) {
        amountError.value = e.error;
      } else if (e.error == FinanceError.notFound) {
        saveFailed.value = true;
      } else {
        nameError.value = e.error;
      }
    } catch (_) {
      saveFailed.value = true;
    } finally {
      isSaving.value = false;
    }
  }

  /// Hides the account (or brings it back) and closes the screen.
  Future<void> toggleArchived() async {
    if (!isEditing || isSaving.value) return;
    isSaving.value = true;
    try {
      await setArchived(editing!.id, archived: !archived.value);
      _onDone();
    } on FinanceException catch (e) {
      if (e.error == FinanceError.nameTaken) {
        nameError.value = e.error;
      } else {
        saveFailed.value = true;
      }
    } catch (_) {
      saveFailed.value = true;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    nameField.dispose();
    openingField.dispose();
    super.onClose();
  }
}
