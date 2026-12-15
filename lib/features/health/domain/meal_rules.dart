import 'package:characters/characters.dart';

import 'meal.dart';

enum MealError {
  noItems,
  tooManyItems,
  itemNameEmpty,
  itemNameTooLong,
  noteTooLong,
  futureTime,
  notFound,
}

class MealException implements Exception {
  const MealException(this.error);
  final MealError error;

  @override
  String toString() => 'MealException($error)';
}

abstract class MealRules {
  static const int maxItems = 20;
  static const int maxItemLength = 40;
  static const int maxNoteLength = 200;

  static String normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Two names are the same when only capitals or spacing differ.
  static String key(String name) => normalize(name).toLowerCase();

  static MealError? problem(Meal m, DateTime now) {
    if (m.items.isEmpty) return MealError.noItems;
    if (m.items.length > maxItems) return MealError.tooManyItems;
    for (final i in m.items) {
      final name = normalize(i.name);
      if (name.isEmpty) return MealError.itemNameEmpty;
      if (name.characters.length > maxItemLength)
        return MealError.itemNameTooLong;
    }
    final note = m.note;
    if (note != null && note.trim().characters.length > maxNoteLength) {
      return MealError.noteTooLong;
    }
    if (m.eatenAt.isAfter(now.add(const Duration(minutes: 5)))) {
      return MealError.futureTime;
    }
    return null;
  }

  /// The meal a time of day usually is, for a sensible first choice.
  static MealType typeForHour(int hour) {
    if (hour >= 5 && hour < 11) return MealType.breakfast;
    if (hour >= 11 && hour < 16) return MealType.lunch;
    if (hour >= 16 && hour < 18) return MealType.snack;
    if (hour >= 18 && hour < 23) return MealType.dinner;
    return MealType.snack;
  }
}
