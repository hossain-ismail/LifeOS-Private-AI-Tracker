import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/health/domain/food_dictionary.dart';
import 'package:lifeos/features/health/domain/meal.dart';
import 'package:lifeos/features/health/domain/meal_rules.dart';

final now = DateTime.utc(2026, 12, 13, 10);

Meal meal({List<MealItem>? items, DateTime? at, String? note}) => Meal(
  id: '',
  eatenAt: at ?? now,
  type: MealType.lunch,
  amount: MealAmount.normal,
  items: items ?? const [MealItem(name: 'Rice')],
  note: note,
);

MealError? problem(Meal m) => MealRules.problem(m, now);

void main() {
  group('what a meal must have', () {
    test('a good one is fine', () => expect(problem(meal()), isNull));

    test('at least one item, at most twenty', () {
      expect(problem(meal(items: const [])), MealError.noItems);
      expect(
        problem(
          meal(items: [for (var i = 0; i < 20; i++) MealItem(name: 'f$i')]),
        ),
        isNull,
      );
      expect(
        problem(
          meal(items: [for (var i = 0; i < 21; i++) MealItem(name: 'f$i')]),
        ),
        MealError.tooManyItems,
      );
    });

    test('each item has a name of up to 40 characters', () {
      expect(
        problem(meal(items: const [MealItem(name: '   ')])),
        MealError.itemNameEmpty,
      );
      expect(problem(meal(items: [MealItem(name: 'a' * 40)])), isNull);
      expect(
        problem(meal(items: [MealItem(name: 'a' * 41)])),
        MealError.itemNameTooLong,
      );
      expect(problem(meal(items: [MealItem(name: 'ক্ষ' * 40)])), isNull);
    });

    test('a note up to 200 characters', () {
      expect(problem(meal(note: 'a' * 200)), isNull);
      expect(problem(meal(note: 'a' * 201)), MealError.noteTooLong);
    });

    test('not in the future (five minutes of clock slack)', () {
      expect(problem(meal(at: now.add(const Duration(minutes: 5)))), isNull);
      expect(
        problem(meal(at: now.add(const Duration(minutes: 6)))),
        MealError.futureTime,
      );
    });
  });

  group('names', () {
    test('tidy and compare ignoring capitals and spaces', () {
      expect(MealRules.normalize('  Rice   and  dal '), 'Rice and dal');
      expect(MealRules.key(' RICE  Dal '), 'rice dal');
    });
  });

  group('a usual meal for the hour', () {
    test('breakfast, lunch, a snack, dinner, a late snack', () {
      expect(MealRules.typeForHour(5), MealType.breakfast);
      expect(MealRules.typeForHour(10), MealType.breakfast);
      expect(MealRules.typeForHour(11), MealType.lunch);
      expect(MealRules.typeForHour(15), MealType.lunch);
      expect(MealRules.typeForHour(16), MealType.snack);
      expect(MealRules.typeForHour(17), MealType.snack);
      expect(MealRules.typeForHour(18), MealType.dinner);
      expect(MealRules.typeForHour(22), MealType.dinner);
      expect(MealRules.typeForHour(23), MealType.snack);
      expect(MealRules.typeForHour(0), MealType.snack);
      expect(MealRules.typeForHour(4), MealType.snack);
    });
  });

  group('the food list', () {
    test('keys are unique and every food has both names', () {
      final keys = FoodDictionary.all.map((f) => f.key).toList();
      expect(keys.toSet().length, keys.length);
      for (final f in FoodDictionary.all) {
        expect(f.en.trim(), isNotEmpty, reason: f.key);
        expect(f.bn.trim(), isNotEmpty, reason: f.key);
        expect(f.bn, isNot(f.en), reason: f.key);
      }
    });

    test('finding a food by key', () {
      expect(
        FoodDictionary.byKey('biryani')!.tags,
        containsAll([FoodTag.highSalt, FoodTag.highCarb, FoodTag.spicy]),
      );
      expect(FoodDictionary.byKey('nope'), isNull);
      expect(FoodDictionary.byKey(null), isNull);
    });

    test('search in English or Bengali, capitals ignored', () {
      expect(FoodDictionary.search('BIRY').map((f) => f.key), ['biryani']);
      expect(FoodDictionary.search('বিরিয়').map((f) => f.key), ['biryani']);
      expect(FoodDictionary.search('tea').map((f) => f.key), [
        'sugar_tea',
        'tea',
      ]);
      expect(FoodDictionary.search('zzz'), isEmpty);
    });

    test('an empty search shows nothing, not everything', () {
      expect(FoodDictionary.search(''), isEmpty);
      expect(FoodDictionary.search('   '), isEmpty);
    });

    test('some foods carry tags and some do not', () {
      expect(FoodDictionary.byKey('soft_drink')!.tags, {
        FoodTag.highSugar,
        FoodTag.caffeine,
      });
      expect(FoodDictionary.byKey('dal')!.tags, isEmpty);
    });
  });
}
