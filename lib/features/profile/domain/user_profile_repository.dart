import 'user_profile.dart';

abstract class UserProfileRepository {
  /// The saved profile, or null if the user has not finished onboarding.
  Future<UserProfile?> get();

  /// Emits the current profile and every change after it.
  Stream<UserProfile?> watch();

  /// Creates the profile or replaces the existing one. There is only one.
  Future<void> save(UserProfile profile);
}
