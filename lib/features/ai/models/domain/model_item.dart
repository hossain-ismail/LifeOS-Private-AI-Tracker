import 'model_advisor.dart';
import 'model_download.dart';
import 'model_entry.dart';

enum ModelItemStatus {
  notDownloaded,
  downloading,
  verifying,
  paused,
  ready,
  failed,
}

/// What the model screen shows for one model.
class ModelItem {
  const ModelItem({
    required this.entry,
    required this.status,
    this.progress = 0,
    this.failure,
    this.fit,
    this.isRecommended = false,
    this.isSelected = false,
  });

  final ModelEntry entry;
  final ModelItemStatus status;

  /// 0.0 to 1.0, for downloading and paused.
  final double progress;
  final DownloadFailure? failure;

  /// Whether this phone can take the model; null when the phone could not
  /// be checked.
  final ModelFit? fit;
  final bool isRecommended;

  /// The model the user chose to use.
  final bool isSelected;

  bool get isReady => status == ModelItemStatus.ready;
  bool get isBusy =>
      status == ModelItemStatus.downloading ||
      status == ModelItemStatus.verifying;

  ModelItem copyWith({
    ModelItemStatus? status,
    double? progress,
    DownloadFailure? failure,
    bool clearFailure = false,
    ModelFit? fit,
    bool clearFit = false,
    bool? isRecommended,
    bool? isSelected,
  }) => ModelItem(
    entry: entry,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    failure: clearFailure ? null : (failure ?? this.failure),
    fit: clearFit ? null : (fit ?? this.fit),
    isRecommended: isRecommended ?? this.isRecommended,
    isSelected: isSelected ?? this.isSelected,
  );

  /// The state of a model when the screen opens.
  static ModelItemStatus startStatus({
    required bool installed,
    required int partialBytes,
  }) {
    if (installed) return ModelItemStatus.ready;
    if (partialBytes > 0) return ModelItemStatus.paused;
    return ModelItemStatus.notDownloaded;
  }
}
