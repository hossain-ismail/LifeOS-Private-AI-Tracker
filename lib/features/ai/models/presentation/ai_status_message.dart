import '../../../../app/translations/strings.dart';
import '../../../../shared/format/number_text.dart';
import '../../../../shared/format/current_language.dart';
import '../domain/ai_setup_status.dart';

/// The words and the one button for a model status, shared by the Home card,
/// the chat banner and the tests.
class AiStatusMessage {
  const AiStatusMessage({
    required this.title,
    required this.line,
    this.actionLabel,
    this.progress,
    required this.isProblem,
  });

  final String title;
  final String line;

  /// The text of the single button, or null when there is nothing to press.
  final String? actionLabel;

  /// 0.0 to 1.0 when a progress bar should show.
  final double? progress;

  /// Red when true, amber when the model is on its way.
  final bool isProblem;

  /// What to show for [status], or null when there is nothing to say
  /// (the model is ready, or we have not looked yet).
  static AiStatusMessage? of(AiSetupStatus status, {required int modelBytes}) {
    if (!status.missing) return null;
    final language = currentLanguage();
    String size(int bytes) =>
        '${NumberText.digits('${(bytes / 1000000).ceil()}', language)} MB';
    switch (status.kind) {
      case AiSetupKind.downloading:
        final percent = (status.progress * 100).floor();
        return AiStatusMessage(
          title: Strings.aiDownloadingTitle.text,
          line: Strings.aiDownloadingLine.withParams({
            'percent': NumberText.digits('$percent', language),
          }),
          progress: status.progress,
          isProblem: false,
        );
      case AiSetupKind.verifying:
        return AiStatusMessage(
          title: Strings.aiVerifyingTitle.text,
          line: Strings.aiDownloadingLine.withParams({
            'percent': NumberText.digits('100', language),
          }),
          progress: 1,
          isProblem: false,
        );
      case AiSetupKind.waitingForWifi:
        return AiStatusMessage(
          title: Strings.aiWaitingWifiTitle.text,
          line: Strings.aiWaitingWifiLine.withParams({
            'size': size(modelBytes),
          }),
          actionLabel: Strings.aiActionMobile.text,
          isProblem: false,
        );
      case AiSetupKind.waitingForConnection:
        return AiStatusMessage(
          title: Strings.aiWaitingConnTitle.text,
          line: Strings.aiWaitingConnLine.text,
          actionLabel: Strings.tryAgain.text,
          progress: status.progress,
          isProblem: false,
        );
      case AiSetupKind.paused:
        return AiStatusMessage(
          title: Strings.aiWaitingConnTitle.text,
          line: Strings.aiPausedLine.text,
          actionLabel: Strings.aiActionContinue.text,
          progress: status.progress,
          isProblem: false,
        );
      case AiSetupKind.unavailable:
      case AiSetupKind.failed:
      case AiSetupKind.notDownloaded:
        return AiStatusMessage(
          title: Strings.aiMissingTitle.text,
          line: status.kind == AiSetupKind.notDownloaded
              ? Strings.aiNotDownloadedLine.text
              : reason(status),
          actionLabel: switch (status.kind) {
            AiSetupKind.unavailable => null,
            AiSetupKind.failed => Strings.tryAgain.text,
            _ => Strings.aiActionDownload.text,
          },
          isProblem: true,
        );
      case AiSetupKind.ready:
      case AiSetupKind.checking:
        return null;
    }
  }

  /// Why the model is not there, in one sentence.
  static String reason(AiSetupStatus status) {
    final language = currentLanguage();
    return switch (status.problem) {
      AiProblem.notEnoughStorage => Strings.aiReasonStorage.withParams({
        'size':
            '${NumberText.digits('${(status.storageNeededBytes / 1000000).ceil()}', language)} MB',
      }),
      AiProblem.notEnoughRam => Strings.aiReasonRam.text,
      AiProblem.damagedFile => Strings.aiReasonDamaged.text,
      AiProblem.serverError => Strings.aiReasonServer.text,
      null => Strings.aiMissingTitle.text,
    };
  }
}
