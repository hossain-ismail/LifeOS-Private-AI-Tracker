import 'model_entry.dart';

/// The model files kept on the phone.
abstract class ModelStore {
  /// True when the finished file is there with exactly the expected size.
  Future<bool> isInstalled(ModelEntry model);

  /// Where the finished file is, or null when it is not installed.
  Future<String?> pathOf(ModelEntry model);

  /// Bytes of a stopped download that can be resumed (0 when none).
  Future<int> partialBytes(ModelEntry model);

  /// Removes the finished file and any partial download.
  Future<void> delete(ModelEntry model);
}
