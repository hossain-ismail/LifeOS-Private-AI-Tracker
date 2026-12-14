import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../domain/account_type.dart';
import '../domain/category.dart';
import '../domain/default_categories.dart';
import '../domain/finance_rules.dart';
import '../domain/finance_use_cases.dart';

/// State of the add / edit category screen.
class CategoryFormController extends GetxController {
  CategoryFormController({
    required this.addCategory,
    required this.updateCategory,
    required CategoryType initialType,
    this.editing,
    void Function()? onDone,
  }) : _onDone = onDone ?? Get.back,
       type = editing?.type ?? initialType,
       iconKey = (editing?.iconKey ?? CategoryStyle.iconKeys.first).obs,
       colorValue = (editing?.colorValue ?? CategoryStyle.colors.first).obs {
    if (editing?.name != null) name.value = editing!.name!;
    nameField = TextEditingController(text: name.value);
  }

  final AddCategory addCategory;
  final UpdateCategory updateCategory;
  final Category? editing;
  final void Function() _onDone;

  /// Expense or income. Fixed once the category exists.
  final CategoryType type;

  bool get isEditing => editing != null;

  /// A built-in category's name cannot be edited (it follows the language).
  bool get nameEditable => editing == null || !editing!.isBuiltIn;

  final RxString name = ''.obs;
  late final TextEditingController nameField;
  final RxString iconKey;
  final RxInt colorValue;
  final Rxn<FinanceError> nameError = Rxn<FinanceError>();
  final RxBool saveFailed = false.obs;
  final RxBool isSaving = false.obs;

  void setName(String value) {
    name.value = value;
    nameError.value = null;
    saveFailed.value = false;
  }

  void setIcon(String key) => iconKey.value = key;
  void setColor(int value) => colorValue.value = value;

  Future<void> save() async {
    if (isSaving.value) return;
    nameError.value = null;
    saveFailed.value = false;
    isSaving.value = true;
    try {
      if (isEditing) {
        await updateCategory(
          editing!.copyWith(
            name: nameEditable ? name.value : editing!.name,
            iconKey: iconKey.value,
            colorValue: colorValue.value,
          ),
        );
      } else {
        await addCategory(
          CategoryDraft(
            name: name.value,
            type: type,
            iconKey: iconKey.value,
            colorValue: colorValue.value,
          ),
        );
      }
      _onDone();
    } on FinanceException catch (e) {
      if (e.error == FinanceError.notFound) {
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

  @override
  void onClose() {
    nameField.dispose();
    super.onClose();
  }
}
