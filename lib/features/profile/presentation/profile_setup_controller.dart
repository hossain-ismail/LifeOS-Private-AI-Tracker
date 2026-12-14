import 'package:characters/characters.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/translations/app_translations.dart';
import '../domain/app_language.dart';
import '../domain/app_module.dart';
import '../domain/currency.dart';
import '../domain/profile_rules.dart';
import '../domain/profile_use_cases.dart';
import '../domain/timezone_service.dart';
import '../domain/user_profile.dart';

/// State of the profile setup screen (S02). It holds what the user has typed
/// and chosen so far, and saves it through the use case. The rules live in the
/// domain, not here.
class ProfileSetupController extends GetxController {
  ProfileSetupController({
    required this._saveUserProfile,
    required this.timezones,
    AppLanguage? initialLanguage,
    Future<void> Function(AppLanguage language)? applyLanguage,
    void Function()? onSaved,
  }) : _applyLanguage = applyLanguage ?? AppTranslations.apply,
       _onSaved = onSaved ?? (() => Get.offAllNamed(AppRoutes.shell)),
       language = (initialLanguage ?? AppLanguage.english).obs;

  final SaveUserProfile _saveUserProfile;
  final Future<void> Function(AppLanguage language) _applyLanguage;
  final void Function() _onSaved;

  /// Used by the screen to show zones and their current offsets.
  final TimezoneService timezones;

  final RxString name = ''.obs;
  final Rx<Currency> currency = Currencies.defaultCurrency.obs;
  final Rx<AppLanguage> language;
  final RxString timezoneId = defaultTimezoneId.obs;
  final RxSet<AppModule> modules = <AppModule>{...AppModule.defaults}.obs;

  final RxBool isSaving = false.obs;
  final RxBool saveFailed = false.obs;

  /// True right after the user tried to switch off the last main module.
  final RxBool keepOneModuleHint = false.obs;

  void setName(String value) => name.value = value;

  void setCurrency(Currency value) => currency.value = value;

  void setTimezone(String id) => timezoneId.value = id;

  /// Changes the language of the whole app at once, as the user chooses.
  Future<void> setLanguage(AppLanguage value) async {
    if (language.value == value) return;
    language.value = value;
    await _applyLanguage(value);
  }

  /// Switches a module on or off. The last of Money, Time and Health cannot
  /// be switched off; then [keepOneModuleHint] turns on so the screen can say
  /// why.
  void toggleModule(AppModule module) {
    keepOneModuleHint.value = false;
    if (modules.contains(module)) {
      final remaining = modules.where((m) => m != module);
      final lastMain =
          AppModule.main.contains(module) &&
          !remaining.any(AppModule.main.contains);
      if (lastMain) {
        keepOneModuleHint.value = true;
        return;
      }
      modules.remove(module);
    } else {
      modules.add(module);
    }
  }

  bool get nameTooLong =>
      ProfileRules.nameLength(ProfileRules.normalizeName(name.value)) >
      UserProfile.maxNameLength;

  /// First letter of the name for the round avatar, or null without a name.
  String? get avatarInitial {
    final trimmed = ProfileRules.normalizeName(name.value);
    return trimmed?.characters.first.toUpperCase();
  }

  bool get canContinue => !isSaving.value && !nameTooLong;

  UserProfile _draft() => UserProfile(
    name: name.value,
    currency: currency.value,
    timezoneId: timezoneId.value,
    language: language.value,
    modules: {...modules},
  );

  Future<void> save() async {
    if (!canContinue) return; // already saving, or the name is too long
    isSaving.value = true;
    saveFailed.value = false;
    try {
      await _saveUserProfile(_draft());
    } catch (_) {
      // The reason is not shown or logged: it could contain personal data.
      saveFailed.value = true;
      isSaving.value = false;
      return;
    }
    // Stay in the "saving" state: the screen is about to be replaced, and a
    // second tap must not save again.
    _onSaved();
  }
}
