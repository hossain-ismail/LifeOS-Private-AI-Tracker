import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'app/edition.dart';
import 'app/routes/app_routes.dart';
import 'app/startup/app_startup.dart';
import 'core/security/secure_key_store.dart';
import 'features/app_lock/data/local_device_auth.dart';
import 'features/app_lock/domain/app_lock_service.dart';
import 'features/app_lock/presentation/app_lock_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The Google Play edition has no medical features. Build the full app with
  // --dart-define=LIFEOS_MEDICAL=true.
  Edition.medical = const bool.fromEnvironment(
    'LIFEOS_MEDICAL',
    defaultValue: false,
  );
  // The splash screen runs this (opens the database) and shows progress.
  Get.put<AppStartup>(AppStartup());

  // The lock needs only the Keystore, so it can stand in front of everything,
  // before the database is opened.
  final lock = AppLockController(
    service: AppLockService(store: const AndroidKeystoreKeyStore()),
    deviceAuth: LocalDeviceAuth(),
  );
  Get.put<AppLockController>(lock, permanent: true);
  var locked = false;
  try {
    await lock.load();
    locked = lock.enabled.value;
  } catch (_) {
    // If the Keystore cannot be read, do not shut the user out of the app.
  }
  runApp(LifeOSApp(initialRoute: locked ? AppRoutes.lock : AppRoutes.splash));
}
