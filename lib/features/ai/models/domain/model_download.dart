import 'model_entry.dart';

/// How far a download has got.
class DownloadProgress {
  const DownloadProgress(this.receivedBytes, this.totalBytes);

  final int receivedBytes;
  final int totalBytes;

  /// 0.0 to 1.0
  double get fraction =>
      totalBytes <= 0 ? 0 : (receivedBytes / totalBytes).clamp(0.0, 1.0);
}

enum DownloadFailure {
  /// The server answered with an error status (for example 404).
  badStatus,

  /// The connection broke or timed out. The partial file is kept so the
  /// download can be resumed.
  network,

  /// The whole file arrived but its SHA-256 is not the one in the catalog.
  /// The file is deleted.
  hashMismatch,

  /// The server ended the file early or sent more than expected.
  wrongSize,
}

class DownloadException implements Exception {
  const DownloadException(this.failure, [this.detail = '']);

  final DownloadFailure failure;
  final String detail;

  @override
  String toString() => 'DownloadException(${failure.name}) $detail';
}

/// Lets the user pause a download. The partial file stays on the phone.
class CancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}

/// Downloads one model file, resuming where it stopped.
abstract class ModelDownloader {
  /// Downloads [model] and returns the finished file's path.
  ///
  /// Returns `null` when [cancel] was used (the partial file is kept).
  /// Throws [DownloadException] on failure.
  Future<String?> download(
    ModelEntry model, {
    void Function(DownloadProgress progress)? onProgress,
    void Function()? onVerifying,
    CancelToken? cancel,
  });
}
