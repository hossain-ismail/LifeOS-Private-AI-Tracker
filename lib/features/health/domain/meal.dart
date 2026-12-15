enum MealType { breakfast, lunch, dinner, snack }

/// How much was eaten. Not grams: easy to say, good enough to compare days.
enum MealAmount { little, normal, much }

/// What kind of food it is. Used later to look for patterns between food and
/// how the user feels; kept with each item when it is logged.
enum FoodTag {
  highSalt,
  highSugar,
  highCarb,
  fried,
  redMeat,
  caffeine,
  spicy,
  dairy,
}

/// One thing eaten.
class MealItem {
  const MealItem({required this.name, this.foodKey, this.tags = const {}});

  /// The words the user chose or typed.
  final String name;

  /// The built-in food it is, if any (`biryani`). The words shown then follow
  /// the app language.
  final String? foodKey;
  final Set<FoodTag> tags;

  @override
  bool operator ==(Object other) =>
      other is MealItem && other.name == name && other.foodKey == foodKey;

  @override
  int get hashCode => Object.hash(name, foodKey);
}

/// A meal or snack. An unsaved one has an empty [id].
class Meal {
  const Meal({
    required this.id,
    required this.eatenAt,
    required this.type,
    required this.amount,
    required this.items,
    required this.note,
  });

  final String id;

  /// When it was eaten (UTC).
  final DateTime eatenAt;
  final MealType type;
  final MealAmount amount;
  final List<MealItem> items;
  final String? note;
}
