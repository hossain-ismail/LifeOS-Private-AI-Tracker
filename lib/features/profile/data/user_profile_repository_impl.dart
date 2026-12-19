import '../../../app/edition.dart';
import '../domain/app_language.dart';
import '../domain/app_module.dart';
import '../domain/currency.dart';
import '../domain/profile_rules.dart';
import '../domain/timezone_service.dart';
import '../domain/user_profile.dart';
import '../domain/user_profile_repository.dart';
import '../../../core/database/app_database.dart';
import 'user_profile_dao.dart';

class UserProfileRepositoryImpl implements UserProfileRepository {
  UserProfileRepositoryImpl(this._dao, this._timezones);

  final UserProfileDao _dao;
  final TimezoneService _timezones;

  @override
  Future<UserProfile?> get() async => _toEntity(await _dao.findActive());

  @override
  Stream<UserProfile?> watch() => _dao.watchActive().map(_toEntity);

  @override
  Future<void> save(UserProfile profile) => _dao.upsert(
    name: profile.name,
    currencyCode: profile.currency.code,
    timezoneId: profile.timezoneId,
    languageCode: profile.language.code,
    enabledModules: profile.modules,
  );

  /// Turns a row into a profile. If a saved value is no longer valid (an id
  /// the newer time-zone data dropped, a currency we removed, a damaged
  /// row), that one field falls back to its default so the app still opens
  /// and the rest of the profile is kept. Nothing is written back here; the
  /// next save stores the repaired value.
  UserProfile? _toEntity(UserProfileRow? row) {
    if (row == null) return null;

    // The Google Play edition has no medicines module, so it can never be on.
    var modules = {
      for (final m in row.enabledModules)
        if (Edition.medical || m != AppModule.medicines) m,
    };
    if (!modules.any(AppModule.main.contains)) {
      modules = {
        ...AppModule.defaults,
        if (modules.contains(AppModule.medicines)) AppModule.medicines,
      };
    }

    return UserProfile(
      name: ProfileRules.normalizeName(row.name),
      currency:
          Currencies.byCode(row.currencyCode) ?? Currencies.defaultCurrency,
      timezoneId: _timezones.isValid(row.timezoneId)
          ? row.timezoneId
          : defaultTimezoneId,
      language: AppLanguage.fromCode(row.languageCode) ?? AppLanguage.english,
      modules: modules,
    );
  }
}
