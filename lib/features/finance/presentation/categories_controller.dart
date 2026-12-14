import 'dart:async';

import 'package:get/get.dart';

import '../domain/account_type.dart';
import '../domain/category.dart';
import '../domain/finance_use_cases.dart';

/// State of the categories list: expense or income, shown or hidden.
class CategoriesController extends GetxController {
  CategoriesController({
    required WatchCategories watchCategories,
    required UpdateCategory updateCategory,
  }) : _watch = watchCategories,
       _update = updateCategory;

  final WatchCategories _watch;
  final UpdateCategory _update;
  StreamSubscription<List<Category>>? _subscription;

  final RxList<Category> categories = <Category>[].obs;
  final RxBool loaded = false.obs;
  final Rx<CategoryType> tab = CategoryType.expense.obs;
  final RxBool actionFailed = false.obs;

  @override
  void onInit() {
    super.onInit();
    _subscription = _watch().listen((list) {
      categories.assignAll(list);
      loaded.value = true;
    });
  }

  void selectTab(CategoryType type) => tab.value = type;

  List<Category> get shown =>
      categories.where((c) => c.type == tab.value && !c.archived).toList();

  List<Category> get hidden =>
      categories.where((c) => c.type == tab.value && c.archived).toList();

  /// Hides a category, or shows it again.
  Future<void> setHidden(Category category, {required bool hidden}) async {
    actionFailed.value = false;
    try {
      await _update(category.copyWith(archived: hidden));
    } catch (_) {
      actionFailed.value = true;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
