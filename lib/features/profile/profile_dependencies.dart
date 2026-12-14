import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import 'data/timezone_service_impl.dart';
import 'data/user_profile_repository_impl.dart';
import 'domain/profile_use_cases.dart';
import 'domain/timezone_service.dart';
import 'domain/user_profile_repository.dart';

/// Creates the profile feature's objects once the database is open, and makes
/// them available to the screens. Safe to call again: it does nothing if the
/// objects already exist.
void registerProfileDependencies(AppDatabase database) {
  if (Get.isRegistered<UserProfileRepository>()) return;

  final timezones = TimezoneServiceImpl();
  final repository = UserProfileRepositoryImpl(
    database.userProfileDao,
    timezones,
  );

  Get.put<TimezoneService>(timezones, permanent: true);
  Get.put<UserProfileRepository>(repository, permanent: true);
  Get.put<GetUserProfile>(GetUserProfile(repository), permanent: true);
  Get.put<WatchUserProfile>(WatchUserProfile(repository), permanent: true);
  Get.put<SaveUserProfile>(
    SaveUserProfile(repository, timezones),
    permanent: true,
  );
}
