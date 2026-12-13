import 'app_language.dart';
import 'app_module.dart';
import 'currency.dart';
import 'timezone_service.dart';

/// Who is using the app and how they want it to behave. One per phone.
class UserProfile {
  const UserProfile({
    this.name,
    required this.currency,
    required this.timezoneId,
    required this.language,
    required this.modules,
  });

  /// What a brand-new user starts with. [language] comes from the phone.
  factory UserProfile.defaults({AppLanguage language = AppLanguage.english}) =>
      UserProfile(
        currency: Currencies.defaultCurrency,
        timezoneId: defaultTimezoneId,
        language: language,
        modules: AppModule.defaults,
      );

  /// Optional. Null when the user left it empty.
  final String? name;
  final Currency currency;

  /// IANA id such as "Asia/Dhaka". Never a fixed offset like "+6".
  final String timezoneId;
  final AppLanguage language;
  final Set<AppModule> modules;

  static const int maxNameLength = 50;

  UserProfile copyWith({
    Currency? currency,
    String? timezoneId,
    AppLanguage? language,
    Set<AppModule>? modules,
  }) => UserProfile(
    name: name,
    currency: currency ?? this.currency,
    timezoneId: timezoneId ?? this.timezoneId,
    language: language ?? this.language,
    modules: modules ?? this.modules,
  );

  /// Separate from [copyWith] because `null` is a real value for the name.
  UserProfile withName(String? newName) => UserProfile(
    name: newName,
    currency: currency,
    timezoneId: timezoneId,
    language: language,
    modules: modules,
  );

  bool isEnabled(AppModule module) => modules.contains(module);

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.name == name &&
      other.currency == currency &&
      other.timezoneId == timezoneId &&
      other.language == language &&
      other.modules.length == modules.length &&
      other.modules.containsAll(modules);

  @override
  int get hashCode => Object.hash(
    name,
    currency,
    timezoneId,
    language,
    Object.hashAllUnordered(modules),
  );
}
