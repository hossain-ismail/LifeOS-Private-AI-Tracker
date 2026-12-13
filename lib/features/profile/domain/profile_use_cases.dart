import 'profile_rules.dart';
import 'timezone_service.dart';
import 'user_profile.dart';
import 'user_profile_repository.dart';

/// Is there a profile yet? (Decides whether to show onboarding.)
class GetUserProfile {
  const GetUserProfile(this._repository);

  final UserProfileRepository _repository;

  Future<UserProfile?> call() => _repository.get();
}

/// Follows the profile, so the screens react when it changes.
class WatchUserProfile {
  const WatchUserProfile(this._repository);

  final UserProfileRepository _repository;

  Stream<UserProfile?> call() => _repository.watch();
}

/// Checks the rules and saves. Throws [InvalidProfileException] and saves
/// nothing when the profile breaks a rule.
class SaveUserProfile {
  const SaveUserProfile(this._repository, this._timezones);

  final UserProfileRepository _repository;
  final TimezoneService _timezones;

  Future<void> call(UserProfile draft) async {
    final cleaned = draft.withName(ProfileRules.normalizeName(draft.name));
    final problems = ProfileRules.check(cleaned, _timezones);
    if (problems.isNotEmpty) throw InvalidProfileException(problems);
    await _repository.save(cleaned);
  }
}
