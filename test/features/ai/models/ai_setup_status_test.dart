import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/models/domain/ai_setup_status.dart';
import 'package:lifeos/features/ai/models/domain/model_advisor.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';
import 'package:lifeos/features/ai/models/domain/model_download.dart';
import 'package:lifeos/features/ai/models/domain/model_item.dart';

void main() {
  final entry = ModelCatalog.parse(
    File('assets/models/model_catalog.json').readAsStringSync(),
  ).defaultModel!;

  ModelItem item(
    ModelItemStatus status, {
    double progress = 0,
    DownloadFailure? failure,
    ModelFit? fit,
  }) => ModelItem(
    entry: entry,
    status: status,
    progress: progress,
    failure: failure,
    fit: fit,
  );

  AiSetupStatus of(
    ModelItem? i, {
    bool evaluated = true,
    bool anyReady = false,
    bool wifi = false,
  }) => AiSetupStatus.of(
    evaluated: evaluated,
    item: i,
    anyReady: anyReady,
    waitingForWifi: wifi,
  );

  const noStorage = ModelFit(
    problem: ModelFitProblem.notEnoughStorage,
    bytesToDownload: 500,
    storageNeeded: 700,
  );
  const noRam = ModelFit(
    problem: ModelFitProblem.notEnoughRam,
    bytesToDownload: 500,
    storageNeeded: 700,
  );
  const fits = ModelFit(
    problem: null,
    bytesToDownload: 500,
    storageNeeded: 700,
  );

  test('nothing is shown before the first look', () {
    expect(
      of(item(ModelItemStatus.notDownloaded), evaluated: false).kind,
      AiSetupKind.checking,
    );
    expect(of(null).kind, AiSetupKind.checking);
  });

  test('any installed model means ready, even while another downloads', () {
    expect(
      of(item(ModelItemStatus.downloading), anyReady: true).kind,
      AiSetupKind.ready,
    );
    expect(of(item(ModelItemStatus.ready)).kind, AiSetupKind.ready);
  });

  test('downloading carries the progress; verifying is its own step', () {
    final d = of(item(ModelItemStatus.downloading, progress: 0.4));
    expect(d.kind, AiSetupKind.downloading);
    expect(d.progress, 0.4);
    expect(of(item(ModelItemStatus.verifying)).kind, AiSetupKind.verifying);
  });

  test('a phone without space or memory is unavailable with the reason', () {
    final s = of(item(ModelItemStatus.notDownloaded, fit: noStorage));
    expect(s.kind, AiSetupKind.unavailable);
    expect(s.problem, AiProblem.notEnoughStorage);
    expect(s.storageNeededBytes, 700);
    expect(s.isProblem, isTrue);
    expect(
      of(item(ModelItemStatus.notDownloaded, fit: noRam)).problem,
      AiProblem.notEnoughRam,
    );
    expect(
      of(item(ModelItemStatus.paused, fit: noStorage)).kind,
      AiSetupKind.unavailable,
    );
  });

  test('a phone that fits is not unavailable', () {
    expect(
      of(item(ModelItemStatus.notDownloaded, fit: fits)).kind,
      AiSetupKind.notDownloaded,
    );
    // The phone could not be checked: we do not block the user.
    expect(
      of(item(ModelItemStatus.notDownloaded)).kind,
      AiSetupKind.notDownloaded,
    );
  });

  test('a broken connection waits, it is not a red problem', () {
    final s = of(
      item(
        ModelItemStatus.failed,
        failure: DownloadFailure.network,
        progress: 0.3,
      ),
    );
    expect(s.kind, AiSetupKind.waitingForConnection);
    expect(s.isProblem, isFalse);
    expect(s.isBusy, isTrue);
    expect(s.progress, 0.3);
  });

  test('a bad file or a server error is a problem with its own reason', () {
    final hash = of(
      item(ModelItemStatus.failed, failure: DownloadFailure.hashMismatch),
    );
    expect(hash.kind, AiSetupKind.failed);
    expect(hash.problem, AiProblem.damagedFile);
    expect(
      of(item(ModelItemStatus.failed, failure: DownloadFailure.wrongSize))
          .problem,
      AiProblem.damagedFile,
    );
    final server = of(
      item(ModelItemStatus.failed, failure: DownloadFailure.badStatus),
    );
    expect(server.problem, AiProblem.serverError);
    expect(server.isProblem, isTrue);
  });

  test('mobile data holds the download back until the user agrees', () {
    final s = of(item(ModelItemStatus.notDownloaded, fit: fits), wifi: true);
    expect(s.kind, AiSetupKind.waitingForWifi);
    expect(s.isBusy, isTrue);
    expect(s.isProblem, isFalse);
    // But not when the phone cannot take the model at all.
    expect(
      of(item(ModelItemStatus.notDownloaded, fit: noStorage), wifi: true).kind,
      AiSetupKind.unavailable,
    );
  });

  test('a stopped download is paused, with how far it got', () {
    final s = of(item(ModelItemStatus.paused, progress: 0.5, fit: fits));
    expect(s.kind, AiSetupKind.paused);
    expect(s.progress, 0.5);
  });

  test('missing is true for everything except ready and checking', () {
    expect(const AiSetupStatus(AiSetupKind.ready).missing, isFalse);
    expect(const AiSetupStatus(AiSetupKind.checking).missing, isFalse);
    for (final k in AiSetupKind.values.where(
      (k) => k != AiSetupKind.ready && k != AiSetupKind.checking,
    )) {
      expect(AiSetupStatus(k).missing, isTrue, reason: '$k');
    }
  });
}
