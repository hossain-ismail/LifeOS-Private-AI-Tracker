import 'package:characters/characters.dart';

import 'app_module.dart';
import 'timezone_service.dart';
import 'user_profile.dart';

/// What can be wrong with a profile.
enum ProfileProblem {
  nameTooLong,

  /// Money, Time and Health are all off. There would be nothing to show.
  noMainModule,
  unknownTimezone,
}

class InvalidProfileException implements Exception {
  const InvalidProfileException(this.problems);

  final Set<ProfileProblem> problems;

  @override
  String toString() => 'InvalidProfileException($problems)';
}

/// The rules for a profile, in one place. The screens check them to guide the
/// user and the save use case checks them again, so a mistake in a screen
/// can never put bad data in the database.
abstract class ProfileRules {
  /// Trims spaces. An empty result becomes null ("no name").
  static String? normalizeName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Counts what the user sees as characters (so a Bengali conjunct made of
  /// several code points counts as one), not UTF-16 units.
  static int nameLength(String? name) => name?.characters.length ?? 0;

  static Set<ProfileProblem> check(
    UserProfile profile,
    TimezoneService timezones,
  ) {
    return {
      if (nameLength(profile.name) > UserProfile.maxNameLength)
        ProfileProblem.nameTooLong,
      if (!profile.modules.any(AppModule.main.contains))
        ProfileProblem.noMainModule,
      if (!timezones.isValid(profile.timezoneId))
        ProfileProblem.unknownTimezone,
    };
  }
}
