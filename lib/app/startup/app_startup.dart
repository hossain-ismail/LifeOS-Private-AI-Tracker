import 'package:get/get.dart';

import '../../core/database/app_database.dart';
import '../../core/database/encrypted_database.dart';
import '../../core/database/key/database_key_provider.dart';
import '../../core/database/key/temporary_dev_key_provider.dart';
import '../../features/profile/profile_dependencies.dart';

/// Work the app must finish before its first real screen: open the encrypted
/// database and register it. The splash screen runs this.
class AppStartup {
  // TODO(F03): swap TemporaryDevKeyProvider for the Keystore-backed provider.
  AppStartup({this.keyProvider = const TemporaryDevKeyProvider()});

  final DatabaseKeyProvider keyProvider;

  /// Safe to call again after a failure (the splash "Try again" button), and
  /// does nothing if the database is already open.
  Future<void> run() async {
    if (Get.isRegistered<AppDatabase>()) return;

    final executor = await openEncryptedAppDatabase(keyProvider);
    final database = AppDatabase(executor);
    try {
      await database.ensureOpen();
    } catch (_) {
      // Do not leave a half-open database behind; the user may retry.
      try {
        await database.close();
      } catch (_) {}
      rethrow;
    }
    Get.put<AppDatabase>(database, permanent: true);
    registerProfileDependencies(database);
  }
}
