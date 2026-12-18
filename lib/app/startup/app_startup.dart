import 'package:get/get.dart';

import '../bindings/ai_models_binding.dart';

import '../../core/database/app_database.dart';
import '../../core/database/encrypted_database.dart';
import '../../core/database/erase_database.dart' as erase;
import '../../core/database/key/database_key_provider.dart';
import '../../core/database/key/keystore_key_provider.dart';
import '../../core/security/secure_key_store.dart';
import '../../features/backup/backup_dependencies.dart';
import '../../features/finance/finance_dependencies.dart';
import '../../features/ai/models/ai_models_dependencies.dart';
import '../../features/ai/quickadd/quick_add_dependencies.dart';
import '../../features/ai/voice/voice_dependencies.dart';
import '../../features/steps/steps_dependencies.dart';
import '../../features/documents/documents_dependencies.dart';
import '../../features/goals/goals_dependencies.dart';
import '../../features/health/health_dependencies.dart';
import '../../features/time/time_dependencies.dart';
import '../../features/profile/profile_dependencies.dart';
import '../../features/settings/settings_dependencies.dart';

/// Work the app must finish before its first real screen: open the encrypted
/// database and register it. The splash screen runs this.
class AppStartup {
  /// By default the key lives in the Android Keystore. Tests give their own.
  AppStartup({DatabaseKeyProvider? keyProvider, Future<void> Function()? erase})
    : _erase = erase ?? _eraseDatabaseAndKey,
      keyProvider =
          keyProvider ??
          KeystoreKeyProvider(
            store: const AndroidKeystoreKeyStore(),
            databaseExists: () async => (await appDatabaseFile()).exists(),
          );

  final DatabaseKeyProvider keyProvider;
  final Future<void> Function() _erase;

  /// Deletes the database and its key, for a user who chose to start fresh
  /// after the key was lost.
  Future<void> eraseDatabase() => _erase();

  static Future<void> _eraseDatabaseAndKey() async => erase.eraseDatabase(
    await appDatabaseFile(),
    const AndroidKeystoreKeyStore(),
  );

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
    registerSettingsDependencies(database);
    registerBackupDependencies(database);
    registerFinanceDependencies(database);
    registerTimeDependencies(database);
    registerHealthDependencies(database);
    registerGoalsDependencies(database);
    // Documents are optional too: without them only that feature is missing.
    try {
      await registerDocumentsDependencies(database);
    } catch (_) {}
    // The AI model manager is optional: if it cannot start, the rest of the
    // app still opens.
    try {
      await registerAiModelDependencies();
      await registerQuickAddDependencies();
      registerAiSetup();
      registerVoiceDependencies();
      registerStepsDependencies();
    } catch (_) {}
  }
}
