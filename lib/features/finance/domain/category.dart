import 'account_type.dart';

/// What a transaction was for.
class Category {
  const Category({
    required this.id,
    required this.systemKey,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
    required this.archived,
    required this.sortOrder,
  });

  final String id;

  /// Fixed name of a built-in category ("food"); null for the user's own.
  final String? systemKey;

  /// Name of a category the user made; null for built-in ones.
  final String? name;
  final CategoryType type;
  final String iconKey;

  /// ARGB colour as a whole number.
  final int colorValue;
  final bool archived;
  final int sortOrder;

  bool get isBuiltIn => systemKey != null;

  Category copyWith({
    String? name,
    String? iconKey,
    int? colorValue,
    bool? archived,
  }) => Category(
    id: id,
    systemKey: systemKey,
    name: name ?? this.name,
    type: type,
    iconKey: iconKey ?? this.iconKey,
    colorValue: colorValue ?? this.colorValue,
    archived: archived ?? this.archived,
    sortOrder: sortOrder,
  );
}

/// What the user types to create a category.
class CategoryDraft {
  const CategoryDraft({
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
  });

  final String name;
  final CategoryType type;
  final String iconKey;
  final int colorValue;
}
