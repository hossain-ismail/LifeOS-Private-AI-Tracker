import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../profile/domain/app_language.dart';
import '../domain/food_dictionary.dart';
import '../domain/meal.dart';
import '../domain/meal_rules.dart';

AppString mealTypeLabel(MealType t) => switch (t) {
  MealType.breakfast => Strings.foodBreakfast,
  MealType.lunch => Strings.foodLunch,
  MealType.dinner => Strings.foodDinner,
  MealType.snack => Strings.foodSnack,
};

AppString mealAmountLabel(MealAmount a) => switch (a) {
  MealAmount.little => Strings.foodLittle,
  MealAmount.normal => Strings.foodNormal,
  MealAmount.much => Strings.foodMuch,
};

AppString foodTagLabel(FoodTag t) => switch (t) {
  FoodTag.highSalt => Strings.foodTagHighSalt,
  FoodTag.highSugar => Strings.foodTagHighSugar,
  FoodTag.highCarb => Strings.foodTagHighCarb,
  FoodTag.fried => Strings.foodTagFried,
  FoodTag.redMeat => Strings.foodTagRedMeat,
  FoodTag.caffeine => Strings.foodTagCaffeine,
  FoodTag.spicy => Strings.foodTagSpicy,
  FoodTag.dairy => Strings.foodTagDairy,
};

/// The words for an item: a built-in food in the app's language, anything the
/// user typed as typed.
String itemName(MealItem item, AppLanguage language) {
  final food = FoodDictionary.byKey(item.foodKey);
  if (food == null) return item.name;
  return language == AppLanguage.bengali ? food.bn : food.en;
}

/// "Rice, Dal, Fish" for a meal.
String mealSummary(Meal m, AppLanguage language) =>
    m.items.map((i) => itemName(i, language)).join(', ');

String mealErrorMessage(MealError e) => switch (e) {
  MealError.noItems => Strings.foodNoItems.text,
  MealError.tooManyItems => Strings.foodTooMany.text,
  MealError.itemNameTooLong => Strings.foodNameLong.withParams({
    'max': '${MealRules.maxItemLength}',
  }),
  MealError.noteTooLong => Strings.errNoteTooLong.withParams({
    'max': '${MealRules.maxNoteLength}',
  }),
  MealError.futureTime => Strings.healthErrFuture.text,
  MealError.itemNameEmpty => Strings.foodNoItems.text,
  MealError.notFound => Strings.errSaveFailed.text,
};
