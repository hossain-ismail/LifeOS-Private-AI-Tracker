import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/features/ai/models/domain/model_advisor.dart';
import 'package:lifeos/features/ai/models/domain/model_download.dart';
import 'package:lifeos/features/ai/models/domain/model_entry.dart';
import 'package:lifeos/features/ai/models/domain/model_item.dart';
import 'package:lifeos/features/ai/models/domain/model_self_test.dart';
import 'package:lifeos/features/ai/models/presentation/model_labels.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';

ModelEntry _m(String quant) => ModelEntry(
  id: 'x',
  name: 'X',
  quantization: quant,
  sizeBytes: 1,
  sha256: 'a' * 64,
  url: 'https://e.com/x.gguf',
  license: 'l',
  minRamBytes: 1,
  isDefault: false,
);

ModelItem _item(
  ModelItemStatus s, {
  double progress = 0,
  DownloadFailure? failure,
}) => ModelItem(
  entry: _m('Q4_K_M'),
  status: s,
  progress: progress,
  failure: failure,
);

void main() {
  const en = AppLanguage.english;
  const bn = AppLanguage.bengali;

  setUp(() {
    Get.testMode = true;
    Get.clearTranslations();
    Get.addTranslations(AppTranslations().keys);
    Get.updateLocale(const Locale('en'));
  });

  group('size', () {
    test('megabytes are rounded to the nearest whole number', () {
      expect(ModelLabels.size(484220320, en), '484 MB');
      expect(ModelLabels.size(484600000, en), '485 MB');
      expect(ModelLabels.size(804753824, en), '805 MB');
    });
    test('just under a gigabyte stays in megabytes', () {
      expect(ModelLabels.size(999999999, en), '1000 MB');
    });
    test('a gigabyte and more shows one decimal', () {
      expect(ModelLabels.size(1000000000, en), '1.0 GB');
      expect(ModelLabels.size(1234567890, en), '1.2 GB');
    });
    test('Bengali uses Bengali digits and units', () {
      Get.updateLocale(const Locale('bn'));
      expect(ModelLabels.size(484220320, bn), '৪৮৪ এমবি');
      expect(ModelLabels.size(1234567890, bn), '১.২ জিবি');
    });
  });

  group('percent', () {
    test('rounds down, so 100% only means done', () {
      expect(ModelLabels.percent(0.999, en), '99');
      expect(ModelLabels.percent(0.5, en), '50');
      expect(ModelLabels.percent(0, en), '0');
      expect(ModelLabels.percent(1, en), '100');
      expect(ModelLabels.percent(0.5, bn), '৫০');
    });
  });

  test('kind: Q4 files are compact, others higher quality', () {
    expect(ModelLabels.kind(_m('Q4_K_M')).key, 'aiModels.kindCompact');
    expect(ModelLabels.kind(_m('q4_0')).key, 'aiModels.kindCompact');
    expect(ModelLabels.kind(_m('Q8_0')).key, 'aiModels.kindQuality');
  });

  group('status text', () {
    test('every status has its own text', () {
      expect(
        ModelLabels.status(_item(ModelItemStatus.ready), en),
        'Downloaded',
      );
      expect(
        ModelLabels.status(_item(ModelItemStatus.notDownloaded), en),
        'Not downloaded',
      );
      expect(
        ModelLabels.status(_item(ModelItemStatus.paused, progress: 0.42), en),
        'Paused at 42%',
      );
      expect(
        ModelLabels.status(
          _item(ModelItemStatus.downloading, progress: 0.07),
          en,
        ),
        'Downloading 7%',
      );
      expect(
        ModelLabels.status(_item(ModelItemStatus.verifying), en),
        'Checking the file…',
      );
    });
    test('a failed item shows the reason', () {
      expect(
        ModelLabels.status(
          _item(ModelItemStatus.failed, failure: DownloadFailure.hashMismatch),
          en,
        ),
        contains('damaged'),
      );
    });
  });

  group('failure text', () {
    test('each reason has a different plain message', () {
      final texts = {
        for (final f in DownloadFailure.values) f: ModelLabels.failure(f),
      };
      expect(texts.values.toSet().length, DownloadFailure.values.length);
      expect(texts[DownloadFailure.network], contains('connection'));
      expect(texts[DownloadFailure.badStatus], contains('server'));
      expect(texts[DownloadFailure.hashMismatch], contains('damaged'));
      expect(texts[DownloadFailure.wrongSize], contains('not complete'));
    });
    test('an unknown reason reads like a network problem', () {
      expect(
        ModelLabels.failure(null),
        ModelLabels.failure(DownloadFailure.network),
      );
    });
  });

  group('test text', () {
    test('passed shows seconds with one decimal', () {
      expect(
        ModelLabels.test(
          const ModelTestResult(
            ModelTestOutcome.passed,
            Duration(milliseconds: 1250),
          ),
          en,
        ),
        'Works: it answered in 1.3 seconds',
      );
      expect(
        ModelLabels.test(
          const ModelTestResult(
            ModelTestOutcome.passed,
            Duration(milliseconds: 900),
          ),
          en,
        ),
        'Works: it answered in 0.9 seconds',
      );
    });
    test('wrong and failed have their own messages', () {
      expect(
        ModelLabels.test(
          const ModelTestResult(ModelTestOutcome.wrongAnswer, Duration.zero),
          en,
        ),
        contains('not correctly'),
      );
      expect(
        ModelLabels.test(
          const ModelTestResult(ModelTestOutcome.failed, Duration.zero),
          en,
        ),
        contains('could not run'),
      );
    });
  });

  test('ModelItem helpers and copyWith', () {
    final item = _item(ModelItemStatus.ready);
    expect(item.isReady, isTrue);
    expect(item.isBusy, isFalse);
    expect(_item(ModelItemStatus.downloading).isBusy, isTrue);
    expect(_item(ModelItemStatus.verifying).isBusy, isTrue);
    expect(_item(ModelItemStatus.paused).isBusy, isFalse);

    final failed = item.copyWith(
      status: ModelItemStatus.failed,
      failure: DownloadFailure.network,
    );
    expect(failed.failure, DownloadFailure.network);
    expect(failed.copyWith(clearFailure: true).failure, isNull);
    expect(failed.copyWith(progress: 0.3).failure, DownloadFailure.network);

    const fit = ModelFit(
      problem: ModelFitProblem.notEnoughRam,
      bytesToDownload: 1,
      storageNeeded: 2,
    );
    final withFit = item.copyWith(fit: fit);
    expect(withFit.fit, same(fit));
    expect(withFit.copyWith(clearFit: true).fit, isNull);
    expect(withFit.copyWith(isRecommended: true).isRecommended, isTrue);
    expect(withFit.copyWith(isSelected: true).isSelected, isTrue);
    expect(withFit.copyWith(progress: 0.5).fit, same(fit));
  });

  test('DeviceProfile keeps what it is given', () {
    const d = DeviceProfile(totalRamBytes: 5, freeStorageBytes: 7);
    expect(d.totalRamBytes, 5);
    expect(d.freeStorageBytes, 7);
  });
}
