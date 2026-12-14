import 'dart:async';

import 'package:get/get.dart';

import '../../core/database/key/keystore_key_provider.dart';
import '../../features/profile/domain/app_language.dart';
import '../../features/profile/domain/profile_use_cases.dart';
import '../../features/profile/domain/user_profile.dart';
import '../routes/app_routes.dart';
import '../startup/app_startup.dart';
import '../translations/app_translations.dart';

/// [keyLost]: the database key is gone, so retrying cannot help.
enum SplashStatus { loading, error, keyLost }

/// Runs startup while the splash is on screen, then decides where the user
/// goes: Welcome if there is no profile yet, otherwise the app, in the
/// language they chose. It holds no business logic: it waits, remembers the
/// status and moves on.
class SplashController extends GetxController {
  SplashController({
    required this.startup,
    this.minimumDuration = const Duration(milliseconds: 3000),
    Future<UserProfile?> Function()? readProfile,
    Future<void> Function(AppLanguage language)? applyLanguage,
    void Function(String route)? navigateTo,
  }) : _readProfile = readProfile ?? (() => Get.find<GetUserProfile>()()),
       _applyLanguage = applyLanguage ?? AppTranslations.apply,
       _navigateTo = navigateTo ?? ((route) => Get.offAllNamed(route));

  final AppStartup startup;

  /// The splash stays at least this long (3 s; with the app launch it feels
  /// like 3 to 4 s).
  final Duration minimumDuration;

  // The profile objects exist only after startup has opened the database, so
  // they are looked up at that moment, not when the controller is built.
  final Future<UserProfile?> Function() _readProfile;
  final Future<void> Function(AppLanguage language) _applyLanguage;
  final void Function(String route) _navigateTo;

  final Rx<SplashStatus> status = SplashStatus.loading.obs;

  @override
  void onReady() {
    super.onReady();
    start();
  }

  Future<UserProfile?> _prepare() async {
    await startup.run();
    return _readProfile();
  }

  Future<void> start() async {
    status.value = SplashStatus.loading;
    final UserProfile? profile;
    try {
      // eagerError: show the error as soon as something fails, instead of
      // waiting out the minimum time first.
      final results = await Future.wait<Object?>([
        _prepare(),
        Future<void>.delayed(minimumDuration),
      ], eagerError: true);
      profile = results.first as UserProfile?;
    } on DatabaseKeyLostException {
      status.value = SplashStatus.keyLost;
      return;
    } catch (_) {
      // Details are not shown or logged: they could contain paths or keys.
      status.value = SplashStatus.error;
      return;
    }

    if (profile == null) {
      // A new user: welcome them and set up the profile.
      _navigateTo(AppRoutes.welcome);
      return;
    }
    // A returning user: show the app in the language they chose. The switch
    // takes effect at once; the screen after it is built in that language.
    unawaited(_applyLanguage(profile.language));
    _navigateTo(AppRoutes.shell);
  }

  Future<void> retry() => start();

  /// The user confirmed: erase the unreadable data and begin again, as a new
  /// user. If erasing fails, show the ordinary error with "Try again".
  Future<void> startFresh() async {
    try {
      await startup.eraseDatabase();
    } catch (_) {
      status.value = SplashStatus.error;
      return;
    }
    await start();
  }
}
