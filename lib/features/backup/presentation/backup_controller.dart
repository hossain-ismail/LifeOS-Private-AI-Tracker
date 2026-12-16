import 'dart:typed_data';

import 'package:get/get.dart';

import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/format/current_language.dart';
import '../../app_lock/presentation/app_lock_controller.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/backup_codec.dart';
import '../domain/backup_files.dart';
import '../domain/backup_service.dart';
import '../domain/csv.dart';
import 'spreadsheets.dart';

/// State of the Backup screen.
class BackupController extends GetxController {
  BackupController({
    required BackupService service,
    required BackupFiles files,
    required SettingsRepository settings,
    required Future<void> Function() beforeRestore,
    required Future<void> Function() afterRestore,
    Spreadsheets spreadsheets = const Spreadsheets(),
    DateTime Function()? now,
  }) : _service = service,
       _files = files,
       _settings = settings,
       _beforeRestore = beforeRestore,
       _afterRestore = afterRestore,
       _spreadsheets = spreadsheets,
       _now = now ?? DateTime.now;

  /// When a backup was last saved. About this phone, so never restored.
  static const String lastKey = 'backup.lastAt';

  final BackupService _service;
  final BackupFiles _files;
  final SettingsRepository _settings;
  final Future<void> Function() _beforeRestore;
  final Future<void> Function() _afterRestore;
  final Spreadsheets _spreadsheets;
  final DateTime Function() _now;

  final RxBool busy = false.obs;

  /// How the last thing went; null before anything was done.
  final Rxn<AppString> message = Rxn<AppString>();
  final Rxn<DateTime> lastSaved = Rxn<DateTime>();

  @override
  void onInit() {
    super.onInit();
    _settings.get(lastKey).then((value) {
      lastSaved.value = DateTime.tryParse(value ?? '');
    });
  }

  Future<void> save(String password) async {
    if (busy.value) return;
    busy.value = true;
    message.value = null;
    try {
      final bytes = await _service.create(password);
      final saved = await _away(() => _files.save(_service.fileName(), bytes));
      if (saved) {
        final at = _now();
        await _settings.set(lastKey, at.toIso8601String());
        lastSaved.value = at;
        message.value = Strings.backupSaved;
      }
    } catch (_) {
      message.value = Strings.backupFailed;
    } finally {
      busy.value = false;
    }
  }

  /// Saves one part of the records as a spreadsheet, readable by anyone.
  Future<void> export(SheetKind kind) async {
    if (busy.value) return;
    busy.value = true;
    message.value = null;
    try {
      final rows = await _spreadsheets.rows(kind, currentLanguage());
      if (rows.length == 1) {
        message.value = Strings.exportNothing;
        return;
      }
      final day = _now().toIso8601String().substring(0, 10);
      final saved = await _away(
        () => _files.save(
          'lifeos-${kind.name}-$day.csv',
          Csv.encode(rows),
          mimeType: 'text/csv',
        ),
      );
      if (saved) message.value = Strings.exportSaved;
    } catch (_) {
      message.value = Strings.exportFailed;
    } finally {
      busy.value = false;
    }
  }

  /// The file the user chooses to restore, or null.
  Future<Uint8List?> choose() async {
    message.value = null;
    try {
      return await _away(_files.pick);
    } on BackupException catch (e) {
      message.value = _words(e.problem);
    } catch (_) {
      message.value = Strings.restoreFailed;
    }
    return null;
  }

  /// False only when the password did not open [file], so it can be asked
  /// again.
  Future<bool> restore(Uint8List file, String password) async {
    if (busy.value) return true;
    busy.value = true;
    message.value = null;
    try {
      await _beforeRestore();
      var restored = false;
      try {
        await _service.restore(file, password);
        restored = true;
        message.value = Strings.restoreDone;
      } finally {
        // Whatever was paused comes back, restored or not.
        await _afterRestore();
      }
      return restored;
    } on BackupException catch (e) {
      message.value = _words(e.problem);
      return e.problem != BackupProblem.wrongPassword;
    } catch (_) {
      message.value = Strings.restoreFailed;
      return true;
    } finally {
      busy.value = false;
    }
  }

  AppString _words(BackupProblem problem) => switch (problem) {
    BackupProblem.notABackup => Strings.restoreNotBackup,
    BackupProblem.wrongPassword => Strings.restoreWrongPassword,
    BackupProblem.newer => Strings.restoreNewer,
  };

  /// The file window puts the app in the background; that is not the user
  /// walking away from the phone.
  Future<T> _away<T>(Future<T> Function() action) =>
      Get.isRegistered<AppLockController>()
      ? Get.find<AppLockController>().whileChoosingFile(action)
      : action();
}
