import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../startup/app_startup.dart';

enum SplashStatus { loading, error }

/// Runs startup while the splash is on screen. It holds no business logic:
/// it only waits, remembers the status and moves on.
class SplashController extends GetxController {
  SplashController({
    required this.startup,
    this.minimumDuration = const Duration(milliseconds: 3000),
    void Function()? navigateToNext,
  }) : _navigateToNext =
           navigateToNext ?? (() => Get.offAllNamed(AppRoutes.shell));

  final AppStartup startup;

  /// The splash stays at least this long (3 s; with the app launch it feels like 3 to 4 s).
  final Duration minimumDuration;

  final void Function() _navigateToNext;

  final Rx<SplashStatus> status = SplashStatus.loading.obs;

  @override
  void onReady() {
    super.onReady();
    start();
  }

  Future<void> start() async {
    status.value = SplashStatus.loading;
    try {
      // eagerError: show the error as soon as startup fails, instead of
      // waiting out the minimum time first.
      await Future.wait([
        startup.run(),
        Future<void>.delayed(minimumDuration),
      ], eagerError: true);
    } catch (_) {
      // Details are not shown or logged: they could contain paths or keys.
      status.value = SplashStatus.error;
      return;
    }
    _navigateToNext();
  }

  Future<void> retry() => start();
}
