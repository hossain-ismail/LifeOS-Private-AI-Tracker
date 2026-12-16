import 'model_catalog.dart';
import 'model_entry.dart';

/// What the phone has: total memory and free storage.
class DeviceProfile {
  const DeviceProfile({
    required this.totalRamBytes,
    required this.freeStorageBytes,
  });

  final int totalRamBytes;
  final int freeStorageBytes;
}

enum ModelFitProblem { notEnoughStorage, notEnoughRam }

/// Whether the phone can take a model, and why not if it cannot.
class ModelFit {
  const ModelFit({
    required this.problem,
    required this.bytesToDownload,
    required this.storageNeeded,
  });

  final ModelFitProblem? problem;

  /// How many bytes still have to be downloaded (less after a partial download).
  final int bytesToDownload;

  /// Free space needed to download now, including the safety margin.
  final int storageNeeded;

  bool get fits => problem == null;
}

/// The rules for offering models. Nothing here downloads anything.
class ModelAdvisor {
  const ModelAdvisor({this.storageMarginBytes = defaultStorageMargin});

  /// Space we always leave free so the phone is not filled to the brim.
  static const int defaultStorageMargin = 150 * 1024 * 1024;

  final int storageMarginBytes;

  /// [alreadyDownloadedBytes] counts a partial download we can resume.
  ModelFit assess(
    ModelEntry model,
    DeviceProfile device, {
    int alreadyDownloadedBytes = 0,
  }) {
    final have = alreadyDownloadedBytes.clamp(0, model.sizeBytes);
    final remaining = model.sizeBytes - have;
    final needed = remaining + storageMarginBytes;
    ModelFitProblem? problem;
    if (device.totalRamBytes < model.minRamBytes) {
      problem = ModelFitProblem.notEnoughRam;
    } else if (device.freeStorageBytes < needed) {
      problem = ModelFitProblem.notEnoughStorage;
    }
    return ModelFit(
      problem: problem,
      bytesToDownload: remaining,
      storageNeeded: needed,
    );
  }

  /// The model to suggest: the default if the phone can take it, otherwise
  /// the smallest one it can take, otherwise none. [installedIds] are
  /// models already on the phone; they never need storage again.
  ModelEntry? recommend(
    ModelCatalog catalog,
    DeviceProfile device, {
    Set<String> installedIds = const {},
  }) {
    bool ok(ModelEntry m) =>
        installedIds.contains(m.id) || assess(m, device).fits;
    final def = catalog.defaultModel;
    if (def != null && ok(def)) return def;
    final fitting = catalog.models.where(ok).toList()
      ..sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
    return fitting.isEmpty ? null : fitting.first;
  }
}
