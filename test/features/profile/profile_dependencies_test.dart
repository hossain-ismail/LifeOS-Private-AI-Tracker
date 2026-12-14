import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/timezone_service.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/profile/domain/user_profile_repository.dart';
import 'package:lifeos/features/profile/profile_dependencies.dart';

void main() {
  late AppDatabase database;

  setUp(() => database = AppDatabase(NativeDatabase.memory()));

  tearDown(() async {
    Get.reset();
    await database.close();
  });

  test('registers everything the profile screens need', () {
    registerProfileDependencies(database);

    expect(Get.isRegistered<TimezoneService>(), isTrue);
    expect(Get.isRegistered<UserProfileRepository>(), isTrue);
    expect(Get.isRegistered<GetUserProfile>(), isTrue);
    expect(Get.isRegistered<WatchUserProfile>(), isTrue);
    expect(Get.isRegistered<SaveUserProfile>(), isTrue);
  });

  test('calling it again keeps the same objects', () {
    registerProfileDependencies(database);
    final first = Get.find<UserProfileRepository>();

    registerProfileDependencies(database);

    expect(Get.find<UserProfileRepository>(), same(first));
  });

  test(
    'a profile saved through the use case is read back from the database',
    () async {
      registerProfileDependencies(database);

      expect(await Get.find<GetUserProfile>()(), isNull);

      await Get.find<SaveUserProfile>()(
        UserProfile.defaults().withName('  Rina '),
      );
      final loaded = await Get.find<GetUserProfile>()();

      expect(loaded!.name, 'Rina');
      final rows = await database
          .customSelect('SELECT id FROM user_profile')
          .get();
      expect(rows, hasLength(1));
    },
  );

  test('the registered use case rejects an invalid profile', () async {
    registerProfileDependencies(database);
    final bad = UserProfile.defaults().copyWith(timezoneId: 'Mars/Olympus');

    await expectLater(
      Get.find<SaveUserProfile>()(bad),
      throwsA(isA<Exception>()),
    );
    expect(await Get.find<GetUserProfile>()(), isNull);
  });
}
