import 'model_advisor.dart';
import 'model_download.dart';
import 'model_item.dart';

/// Where the on-device AI model stands, in the words a person needs.
enum AiSetupKind {
  /// Not looked at yet; nothing is shown.
  checking,

  /// A model is on the phone and can be used.
  ready,
  downloading,
  verifying,

  /// A download was stopped and can be carried on.
  paused,

  /// The phone is on mobile data; we wait for Wi-Fi or the user's go-ahead.
  waitingForWifi,

  /// The connection broke or there is none; the download carries on later.
  waitingForConnection,

  /// The download ended in an error that waiting will not fix.
  failed,

  /// This phone cannot take the model.
  unavailable,

  /// Not downloaded, and nothing is in the way.
  notDownloaded,
}

/// Why the model is not there.
enum AiProblem { notEnoughStorage, notEnoughRam, damagedFile, serverError }

class AiSetupStatus {
  const AiSetupStatus(
    this.kind, {
    this.progress = 0,
    this.problem,
    this.storageNeededBytes = 0,
  });

  final AiSetupKind kind;

  /// 0.0 to 1.0, for downloading and paused.
  final double progress;
  final AiProblem? problem;

  /// Free space the download needs, for the storage message.
  final int storageNeededBytes;

  /// True when something is wrong that the user should know about (the
  /// banner turns red).
  bool get isProblem =>
      kind == AiSetupKind.unavailable || kind == AiSetupKind.failed;

  /// True when the model is on its way.
  bool get isBusy =>
      kind == AiSetupKind.downloading ||
      kind == AiSetupKind.verifying ||
      kind == AiSetupKind.waitingForWifi ||
      kind == AiSetupKind.waitingForConnection ||
      kind == AiSetupKind.paused;

  /// True when the AI features that need a model will not work right now.
  bool get missing => kind != AiSetupKind.ready && kind != AiSetupKind.checking;

  /// Works out the status from what the model screen already knows.
  ///
  /// [item] is the model we offer; [anyReady] is true when any model is
  /// installed (the user may have chosen another one in Settings).
  static AiSetupStatus of({
    required bool evaluated,
    required ModelItem? item,
    required bool anyReady,
    required bool waitingForWifi,
  }) {
    if (anyReady) return const AiSetupStatus(AiSetupKind.ready, progress: 1);
    if (!evaluated || item == null) {
      return const AiSetupStatus(AiSetupKind.checking);
    }
    switch (item.status) {
      case ModelItemStatus.downloading:
        return AiSetupStatus(AiSetupKind.downloading, progress: item.progress);
      case ModelItemStatus.verifying:
        return AiSetupStatus(AiSetupKind.verifying, progress: 1);
      case ModelItemStatus.ready:
        return const AiSetupStatus(AiSetupKind.ready, progress: 1);
      case ModelItemStatus.failed:
        return switch (item.failure) {
          DownloadFailure.network || null => AiSetupStatus(
            AiSetupKind.waitingForConnection,
            progress: item.progress,
          ),
          DownloadFailure.badStatus => AiSetupStatus(
            AiSetupKind.failed,
            progress: item.progress,
            problem: AiProblem.serverError,
          ),
          DownloadFailure.hashMismatch || DownloadFailure.wrongSize =>
            AiSetupStatus(
              AiSetupKind.failed,
              progress: item.progress,
              problem: AiProblem.damagedFile,
            ),
        };
      case ModelItemStatus.paused:
      case ModelItemStatus.notDownloaded:
        break;
    }
    final fit = item.fit;
    if (fit != null && !fit.fits) {
      return AiSetupStatus(
        AiSetupKind.unavailable,
        problem: fit.problem == ModelFitProblem.notEnoughRam
            ? AiProblem.notEnoughRam
            : AiProblem.notEnoughStorage,
        storageNeededBytes: fit.storageNeeded,
      );
    }
    if (waitingForWifi) {
      return AiSetupStatus(AiSetupKind.waitingForWifi, progress: item.progress);
    }
    if (item.status == ModelItemStatus.paused) {
      return AiSetupStatus(AiSetupKind.paused, progress: item.progress);
    }
    return const AiSetupStatus(AiSetupKind.notDownloaded);
  }
}
