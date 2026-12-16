import '../../../../app/translations/app_string.dart';
import '../../../../app/translations/strings.dart';
import '../../../../shared/format/number_text.dart';
import '../../../profile/domain/app_language.dart';
import '../domain/model_download.dart';
import '../domain/model_entry.dart';
import '../domain/model_item.dart';
import '../domain/model_self_test.dart';

/// Texts for the model screen.
class ModelLabels {
  const ModelLabels._();

  /// 484220320 -> "484 MB"; 1.2 billion -> "1.2 GB". Decimal units, like the
  /// download site shows.
  static String size(int bytes, AppLanguage language) {
    if (bytes >= 1000000000) {
      final text = (bytes / 1000000000).toStringAsFixed(1);
      return '${NumberText.digits(text, language)} ${Strings.aiUnitGb.text}';
    }
    final mb = (bytes / 1000000).round();
    return '${NumberText.digits('$mb', language)} ${Strings.aiUnitMb.text}';
  }

  static String percent(double fraction, AppLanguage language) =>
      NumberText.digits('${(fraction * 100).floor()}', language);

  static AppString kind(ModelEntry m) =>
      m.quantization.toUpperCase().startsWith('Q4')
      ? Strings.aiModelKindCompact
      : Strings.aiModelKindQuality;

  static String status(ModelItem item, AppLanguage language) {
    switch (item.status) {
      case ModelItemStatus.ready:
        return Strings.aiModelStatusReady.text;
      case ModelItemStatus.notDownloaded:
        return Strings.aiModelStatusNone.text;
      case ModelItemStatus.paused:
        return Strings.aiModelStatusPaused.withParams({
          'percent': percent(item.progress, language),
        });
      case ModelItemStatus.downloading:
        return Strings.aiModelStatusDownloading.withParams({
          'percent': percent(item.progress, language),
        });
      case ModelItemStatus.verifying:
        return Strings.aiModelStatusVerifying.text;
      case ModelItemStatus.failed:
        return failure(item.failure);
    }
  }

  static String failure(DownloadFailure? f) {
    switch (f) {
      case DownloadFailure.badStatus:
        return Strings.aiModelFailServer.text;
      case DownloadFailure.hashMismatch:
        return Strings.aiModelFailHash.text;
      case DownloadFailure.wrongSize:
        return Strings.aiModelFailSize.text;
      case DownloadFailure.network:
      case null:
        return Strings.aiModelFailNetwork.text;
    }
  }

  static String test(ModelTestResult r, AppLanguage language) {
    switch (r.outcome) {
      case ModelTestOutcome.passed:
        final seconds = (r.elapsed.inMilliseconds / 1000).toStringAsFixed(1);
        return Strings.aiModelTestPassed.withParams({
          'seconds': NumberText.digits(seconds, language),
        });
      case ModelTestOutcome.wrongAnswer:
        return Strings.aiModelTestWrong.text;
      case ModelTestOutcome.failed:
        return Strings.aiModelTestFailed.text;
    }
  }
}
