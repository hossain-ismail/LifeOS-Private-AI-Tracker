import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/food_dictionary.dart';
import '../domain/meal.dart';
import '../domain/meal_rules.dart';
import '../domain/meal_use_cases.dart';
import 'meal_labels.dart';

/// State of the add / change meal screen.
class MealFormController extends GetxController {
  MealFormController({
    required this.addMeal,
    required this.updateMeal,
    required this.deleteMeal,
    required WatchOwnFoods watchOwnFoods,
    required UserContext context,
    this.editing,
    void Function()? onDone,
  }) : _watchOwnFoods = watchOwnFoods,
       _context = context,
       _onDone = onDone ?? Get.back;

  final AddMeal addMeal;
  final UpdateMeal updateMeal;
  final DeleteMeal deleteMeal;
  final WatchOwnFoods _watchOwnFoods;
  final UserContext _context;
  final void Function() _onDone;

  final Meal? editing;
  bool get isEditing => editing != null;

  UserClock get clock => _context.clock.value;

  late final TextEditingController searchField;
  late final TextEditingController noteField;
  final RxString query = ''.obs;

  late final Rx<CalendarDay> day = clock.today().obs;
  late final RxInt timeMinutes = clock.minutesOfDay(clock.now()).obs;
  late final Rx<MealType> type = MealRules.typeForHour(timeMinutes.value ~/ 60)
      .obs;
  final Rx<MealAmount> amount = MealAmount.normal.obs;
  final RxList<MealItem> items = <MealItem>[].obs;
  final RxList<String> ownFoods = <String>[].obs;

  final RxMap<String, String> errors = <String, String>{}.obs;
  final RxBool isSaving = false.obs;
  StreamSubscription<List<String>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    searchField = TextEditingController();
    final m = editing;
    noteField = TextEditingController(text: m?.note ?? '');
    if (m != null) {
      day.value = clock.dayOf(m.eatenAt);
      timeMinutes.value = clock.minutesOfDay(m.eatenAt);
      type.value = m.type;
      amount.value = m.amount;
      items.assignAll(m.items);
    }
    _subscription = _watchOwnFoods().listen(ownFoods.assignAll);
  }

  // ---- foods ---------------------------------------------------------------

  /// Built-in foods matching what is typed, not already in the meal.
  List<BuiltInFood> get matches => [
    for (final f in FoodDictionary.search(query.value))
      if (!items.any((i) => i.foodKey == f.key)) f,
  ].take(8).toList();

  /// The typed text as a food of the user's own, or null when it is empty or
  /// already there.
  String? get typedName {
    final name = MealRules.normalize(query.value);
    if (name.isEmpty) return null;
    final key = MealRules.key(name);
    final language = currentLanguage();
    if (items.any((i) => MealRules.key(itemName(i, language)) == key))
      return null;
    return name;
  }

  /// Your own foods from before that match the typed text (all when empty).
  List<String> get ownMatches {
    final key = MealRules.key(query.value);
    final language = currentLanguage();
    return [
      for (final n in ownFoods)
        if (!items.any(
              (i) => MealRules.key(itemName(i, language)) == MealRules.key(n),
            ) &&
            MealRules.key(n).contains(key))
          n,
    ].take(8).toList();
  }

  void _clearSearch() {
    searchField.clear();
    query.value = '';
    errors.remove('items');
  }

  void setQuery(String value) => query.value = value;

  void addBuiltIn(BuiltInFood food) {
    final language = currentLanguage();
    items.add(
      MealItem(
        name: language.code == 'bn' ? food.bn : food.en,
        foodKey: food.key,
        tags: food.tags,
      ),
    );
    _clearSearch();
  }

  void addTyped(String name) {
    items.add(MealItem(name: MealRules.normalize(name)));
    _clearSearch();
  }

  void removeItem(MealItem item) {
    items.remove(item);
  }

  void clearError(String key) => errors.remove(key);

  // ---- saving --------------------------------------------------------------

  String _fieldFor(MealError e) => switch (e) {
    MealError.noItems ||
    MealError.tooManyItems ||
    MealError.itemNameTooLong ||
    MealError.itemNameEmpty => 'items',
    MealError.noteTooLong => 'note',
    MealError.futureTime => 'time',
    _ => 'general',
  };

  Future<void> save() async {
    if (isSaving.value) return;
    errors.clear();
    // Something typed but not yet added counts as a food, so a tap on Save
    // does not lose it.
    final pending = typedName;
    if (pending != null) addTyped(pending);
    final note = noteField.text.trim();
    final meal = Meal(
      id: editing?.id ?? '',
      eatenAt: clock.momentAt(day.value, timeMinutes.value),
      type: type.value,
      amount: amount.value,
      items: items.toList(),
      note: note.isEmpty ? null : note,
    );
    isSaving.value = true;
    try {
      if (isEditing) {
        await updateMeal(meal);
      } else {
        await addMeal(meal);
      }
      _onDone();
    } on MealException catch (e) {
      errors[_fieldFor(e.error)] = mealErrorMessage(e.error);
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> delete() async {
    final m = editing;
    if (m == null || isSaving.value) return;
    isSaving.value = true;
    try {
      await deleteMeal(m.id);
      _onDone();
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    searchField.dispose();
    noteField.dispose();
    super.onClose();
  }
}
