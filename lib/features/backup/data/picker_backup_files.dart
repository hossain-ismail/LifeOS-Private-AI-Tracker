import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../domain/backup_codec.dart';
import '../domain/backup_files.dart';

/// Uses the system file picker, which needs no storage permission.
class PickerBackupFiles implements BackupFiles {
  /// Far above any real backup; a wrongly chosen film must not be read.
  static const int maxBytes = 200 * 1024 * 1024;

  @override
  Future<bool> save(
    String name,
    Uint8List bytes, {
    String mimeType = 'application/octet-stream',
  }) async =>
      await FilePicker.saveFile(
        fileName: name,
        bytes: bytes,
        mimeType: mimeType,
      ) !=
      null;

  @override
  Future<Uint8List?> pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    if ((await file.length() ?? 0) > maxBytes) {
      throw const BackupException(BackupProblem.notABackup);
    }
    return file.readAsBytes();
  }
}
