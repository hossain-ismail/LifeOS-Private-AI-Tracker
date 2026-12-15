import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/health/data/meal_repository_impl.dart';
import 'package:lifeos/features/health/domain/meal.dart';
import 'package:lifeos/features/health/domain/meal_rules.dart';
import 'package:lifeos/features/health/domain/meal_use_cases.dart';

final now = DateTime.utc(2026, 12, 13, 10);
DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

void main() {
  late AppDatabase db;
  late MealRepositoryImpl repo;
  late AddMeal add;
  late UpdateMeal update;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = MealRepositoryImpl(db);
    add = AddMeal(repo, () => now);
    update = UpdateMeal(repo, () => now);
  });
  tearDown(() => db.close());

  Meal meal({
    List<MealItem>? items,
    int minutesAgo = 0,
    MealType type = MealType.lunch,
    MealAmount amount = MealAmount.normal,
    String? note,
    String id = '',
  }) => Meal(
    id: id,
    eatenAt: ago(minutesAgo),
    type: type,
    amount: amount,
    items: items ?? const [MealItem(name: 'Rice')],
    note: note,
  );

  Future<List<Meal>> all() =>
      repo.watchRange(ago(100000), now.add(const Duration(days: 1))).first;

  Matcher fails(MealError e) =>
      throwsA(isA<MealException>().having((x) => x.error, 'e', e));

  group('saving and reading', () {
    test(
      'a meal comes back with its items in order, tags and keys kept',
      () async {
        final saved = await add(
          meal(
            type: MealType.dinner,
            amount: MealAmount.much,
            note: '  with guests ',
            items: const [
              MealItem(
                name: 'Biryani',
                foodKey: 'biryani',
                tags: {FoodTag.highSalt, FoodTag.spicy},
              ),
              MealItem(
                name: 'Cola',
                foodKey: 'soft_drink',
                tags: {FoodTag.highSugar},
              ),
              MealItem(name: 'Grandma\'s curry'),
            ],
          ),
        );
        expect(saved.id, isNotEmpty);
        expect(saved.type, MealType.dinner);
        expect(saved.amount, MealAmount.much);
        expect(saved.note, 'with guests');
        expect(saved.items.map((i) => i.name), [
          'Biryani',
          'Cola',
          "Grandma's curry",
        ]);
        expect(saved.items[0].foodKey, 'biryani');
        expect(saved.items[0].tags, {FoodTag.highSalt, FoodTag.spicy});
        expect(saved.items[2].foodKey, isNull);
        expect(saved.items[2].tags, isEmpty);
      },
    );

    test('a food listed twice is kept once, names tidied', () async {
      final saved = await add(
        meal(
          items: const [
            MealItem(name: '  rice  '),
            MealItem(name: 'RICE'),
            MealItem(name: 'Dal', foodKey: 'dal'),
            MealItem(name: 'ডাল', foodKey: 'dal'),
          ],
        ),
      );
      expect(saved.items.map((i) => i.name), ['rice', 'Dal']);
    });

    test('text with quotes is stored as typed, never run', () async {
      const nasty = "x'); DROP TABLE meals; --";
      final saved = await add(
        meal(
          items: const [MealItem(name: nasty)],
          note: nasty,
        ),
      );
      expect(saved.items.single.name, nasty);
      expect(saved.note, nasty);
      expect(await db.select(db.meals).get(), hasLength(1));
    });
  });

  group('the list', () {
    test('newest first, items joined to their own meal', () async {
      await add(meal(minutesAgo: 120, items: const [MealItem(name: 'Toast')]));
      await add(
        meal(
          minutesAgo: 10,
          items: const [
            MealItem(name: 'Rice'),
            MealItem(name: 'Dal'),
          ],
        ),
      );
      await add(meal(minutesAgo: 60, items: const [MealItem(name: 'Fish')]));
      final list = await all();
      expect(list.map((m) => m.items.map((i) => i.name).toList()), [
        ['Rice', 'Dal'],
        ['Fish'],
        ['Toast'],
      ]);
    });

    test('a range includes its start and leaves out its end', () async {
      await add(meal(minutesAgo: 120));
      await add(meal(minutesAgo: 60));
      await add(meal(minutesAgo: 0));
      expect(await repo.watchRange(ago(120), now).first, hasLength(2));
    });

    test('empty is empty, and it updates when a meal is added', () async {
      expect(await all(), isEmpty);
      final counts = <int>[];
      final sub = repo
          .watchRange(ago(1000), now.add(const Duration(days: 1)))
          .listen((l) => counts.add(l.length));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await add(meal());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();
      expect(counts.first, 0);
      expect(counts.last, 1);
    });
  });

  group('changing and deleting', () {
    test('an update replaces the items and keeps the id', () async {
      final saved = await add(
        meal(
          items: const [
            MealItem(name: 'Rice'),
            MealItem(name: 'Dal'),
          ],
        ),
      );
      await update(
        meal(
          id: saved.id,
          type: MealType.snack,
          amount: MealAmount.little,
          minutesAgo: 30,
          note: 'quick',
          items: const [
            MealItem(name: 'Tea', foodKey: 'tea', tags: {FoodTag.caffeine}),
          ],
        ),
      );
      final got = (await repo.byId(saved.id))!;
      expect(got.type, MealType.snack);
      expect(got.amount, MealAmount.little);
      expect(got.eatenAt, ago(30));
      expect(got.note, 'quick');
      expect(got.items.map((i) => i.name), ['Tea']);
      expect(got.items.single.tags, {FoodTag.caffeine});
      expect(await all(), hasLength(1));
      // The old items are kept as deleted rows, not shown.
      expect(await db.select(db.mealItems).get(), hasLength(3));
    });

    test('an update can clear the note', () async {
      final saved = await add(meal(note: 'x'));
      await update(meal(id: saved.id));
      expect((await repo.byId(saved.id))!.note, isNull);
    });

    test('updating a meal that is gone fails clearly', () async {
      final saved = await add(meal());
      await DeleteMeal(repo)(saved.id);
      await expectLater(update(meal(id: saved.id)), fails(MealError.notFound));
    });

    test('delete hides the meal and its items, keeps the rows', () async {
      final saved = await add(
        meal(
          items: const [
            MealItem(name: 'Rice'),
            MealItem(name: 'Dal'),
          ],
        ),
      );
      await DeleteMeal(repo)(saved.id);
      expect(await repo.byId(saved.id), isNull);
      expect(await all(), isEmpty);
      expect(await db.select(db.meals).get(), hasLength(1));
      expect(
        (await db.select(db.mealItems).get()).every((i) => i.deletedAt != null),
        isTrue,
      );
    });
  });

  group('the rules are enforced when saving', () {
    test('nothing is stored when refused', () async {
      await expectLater(add(meal(items: const [])), fails(MealError.noItems));
      await expectLater(
        add(meal(minutesAgo: -60)),
        fails(MealError.futureTime),
      );
      await expectLater(
        add(meal(items: [MealItem(name: 'a' * 41)])),
        fails(MealError.itemNameTooLong),
      );
      expect(await db.select(db.meals).get(), isEmpty);
      expect(await db.select(db.mealItems).get(), isEmpty);
    });

    test('an update is refused the same way and changes nothing', () async {
      final saved = await add(meal());
      await expectLater(
        update(meal(id: saved.id, items: const [])),
        fails(MealError.noItems),
      );
      expect((await repo.byId(saved.id))!.items.single.name, 'Rice');
    });
  });

  group('foods the user typed before', () {
    test('only their own foods, newest first, each once', () async {
      await add(
        meal(minutesAgo: 90, items: const [MealItem(name: 'Mum\'s curry')]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await add(
        meal(
          minutesAgo: 60,
          items: const [
            MealItem(name: 'Rice', foodKey: 'rice'),
            MealItem(name: 'Shutki'),
          ],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await add(
        meal(minutesAgo: 30, items: const [MealItem(name: 'mum\'s CURRY')]),
      );
      expect(await repo.watchOwnFoods().first, ["mum's CURRY", 'Shutki']);
    });

    test('a deleted meal no longer suggests its foods', () async {
      final saved = await add(meal(items: const [MealItem(name: 'Gone')]));
      await DeleteMeal(repo)(saved.id);
      expect(await repo.watchOwnFoods().first, isEmpty);
    });

    test('the list is limited', () async {
      for (var i = 0; i < 5; i++) {
        await add(meal(items: [MealItem(name: 'food $i')]));
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(await repo.watchOwnFoods(limit: 3).first, hasLength(3));
    });
  });
}
