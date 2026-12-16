import 'dart:typed_data';

/// The phone's own window for saving and choosing files.
abstract class BackupFiles {
  /// False when the user closed the window without saving.
  Future<bool> save(
    String name,
    Uint8List bytes, {
    String mimeType = 'application/octet-stream',
  });

  /// Null when the user chose nothing.
  Future<Uint8List?> pick();
}
