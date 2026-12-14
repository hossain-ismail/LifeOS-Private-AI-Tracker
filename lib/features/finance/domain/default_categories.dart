import 'account_type.dart';

/// A category that ships with the app.
class DefaultCategory {
  const DefaultCategory(this.key, this.type, this.iconKey, this.colorValue);

  final String key;
  final CategoryType type;
  final String iconKey;
  final int colorValue;
}

/// The categories every new user starts with, in the order shown. The words
/// shown come from the translations by [DefaultCategory.key], so they follow
/// the app language.
abstract class DefaultCategories {
  static const List<DefaultCategory> all = [
    DefaultCategory('food', CategoryType.expense, 'restaurant', 0xFFB7791F),
    DefaultCategory(
      'groceries',
      CategoryType.expense,
      'shopping_cart',
      0xFF1E7F48,
    ),
    DefaultCategory(
      'transport',
      CategoryType.expense,
      'directions_bus',
      0xFF4F5BD5,
    ),
    DefaultCategory('bills', CategoryType.expense, 'receipt', 0xFF6D5DF6),
    DefaultCategory(
      'shopping',
      CategoryType.expense,
      'shopping_bag',
      0xFFC2185B,
    ),
    DefaultCategory('health', CategoryType.expense, 'favorite', 0xFFD6455B),
    DefaultCategory('education', CategoryType.expense, 'school', 0xFF0F766E),
    DefaultCategory('entertainment', CategoryType.expense, 'movie', 0xFF7C3AED),
    DefaultCategory('rent', CategoryType.expense, 'home', 0xFF8A5A2B),
    DefaultCategory(
      'other_expense',
      CategoryType.expense,
      'more_horiz',
      0xFF6B7A73,
    ),
    DefaultCategory('salary', CategoryType.income, 'payments', 0xFF1E7F48),
    DefaultCategory(
      'business',
      CategoryType.income,
      'business_center',
      0xFF4F5BD5,
    ),
    DefaultCategory('gift', CategoryType.income, 'card_giftcard', 0xFFC2185B),
    DefaultCategory(
      'other_income',
      CategoryType.income,
      'more_horiz',
      0xFF6B7A73,
    ),
  ];
}

/// The icons and colours a user can pick for their own categories.
abstract class CategoryStyle {
  static const List<String> iconKeys = [
    'restaurant',
    'shopping_cart',
    'directions_bus',
    'receipt',
    'shopping_bag',
    'favorite',
    'school',
    'movie',
    'home',
    'payments',
    'business_center',
    'card_giftcard',
    'savings',
    'flight',
    'pets',
    'fitness_center',
    'phone_android',
    'wifi',
    'coffee',
    'more_horiz',
  ];

  static const List<int> colors = [
    0xFFB7791F,
    0xFF1E7F48,
    0xFF4F5BD5,
    0xFF6D5DF6,
    0xFFC2185B,
    0xFFD6455B,
    0xFF0F766E,
    0xFF8A5A2B,
    0xFF6B7A73,
  ];
}
