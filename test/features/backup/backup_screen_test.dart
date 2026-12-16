import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/app_lock/domain/app_lock_service.dart';
import 'package:lifeos/features/app_lock/domain/device_auth.dart';
import 'package:lifeos/features/app_lock/presentation/app_lock_controller.dart';
import 'package:lifeos/features/backup/domain/backup_codec.dart';
import 'package:lifeos/features/backup/domain/backup_files.dart';
import 'package:lifeos/features/backup/domain/backup_service.dart';
import 'package:lifeos/features/backup/domain/backup_store.dart';

import 'package:lifeos/features/finance/presentation/user_context.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/steps/domain/step_log.dart';
import 'package:lifeos/features/steps/presentation/steps_controller.dart';

import '../../support/open_screen.dart';
import '../finance/fakes.dart';
import '../profile/fakes.dart';
import '../steps/fakes.dart';

class _Store implements BackupStore {
  Map<String, Object?> tables = {'mine': <Object?>[]};
  Map<String, Object?>? restored;
  bool fail = false;

  /// What a restore also does, such as bringing another profile.
  void Function()? onRestore;

  @override
  int get schemaVersion => 11;

  @override
  Future<Map<String, Object?>> dump() async => tables;

  @override
  Future<void> restore(Map<String, Object?> t) async {
    if (fail) throw StateError('disk');
    restored = t;
    onRestore?.call();
  }
}

class _Files implements BackupFiles {
  Uint8List? saved;
  String? savedName;
  bool cancel = false;
  Uint8List? toPick;

  String? savedType;

  @override
  Future<bool> save(
    String name,
    Uint8List bytes, {
    String mimeType = 'application/octet-stream',
  }) async {
    savedType = mimeType;
    if (cancel) return false;
    savedName = name;
    saved = bytes;
    return true;
  }

  @override
  Future<Uint8List?> pick() async => toPick;
}

const codec = BackupCodec(iterations: 10);

void main() {
  tearDown(Get.reset);

  late _Store store;
  late _Files files;
  late FakeSettingsRepository settings;

  late FakeProfileRepository profile;

  Future<void> open(
    WidgetTester tester, {
    String route = AppRoutes.backup,
    Size size = const Size(411, 914),
    double textScale = 1,
    Locale locale = const Locale('en', 'US'),
  }) async {
    store = _Store();
    files = _Files();
    settings = FakeSettingsRepository();
    Get.put(
      BackupService(
        store,
        codec: codec,
        inBackground: false,
        now: () => DateTime(2026, 12, 13),
      ),
    );
    Get.put<BackupFiles>(files);
    profile = await openScreen(
      tester,
      route,
      size: size,
      textScale: textScale,
      phoneLocale: locale,
      settings: settings,
    );
    await tester.pumpAndSettle();
  }

  /// Encryption is real async work, which the test clock does not drive.
  Future<void> work(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> type(WidgetTester tester, String first, [String? again]) async {
    await tester.enterText(find.byKey(const Key('backup_password')), first);
    if (again != null) {
      await tester.enterText(
        find.byKey(const Key('backup_password_again')),
        again,
      );
    }
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await work(tester);
  }

  testWidgets('reached from Settings', (tester) async {
    await open(tester, route: AppRoutes.settings);
    await tester.scrollUntilVisible(find.text('Backup and export'), 200);
    await tester.tap(find.text('Backup and export'));
    await tester.pumpAndSettle();
    expect(find.text('You have not saved a backup yet.'), findsOneWidget);
  });

  testWidgets('saving: a short or mistyped password is not accepted', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Save a backup');
    await type(tester, 'short', 'short');
    await tap(tester, 'Continue');
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    await type(tester, 'password1', 'password2');
    await tap(tester, 'Continue');
    expect(find.text('The two passwords are not the same.'), findsOneWidget);
    expect(files.saved, isNull);
  });

  testWidgets('saving writes a file the password opens', (tester) async {
    await open(tester);
    await tap(tester, 'Save a backup');
    await type(tester, 'password1', 'password1');
    await tap(tester, 'Continue');
    expect(find.text('Backup saved.'), findsOneWidget);
    expect(files.savedName, 'lifeos-2026-12-13.lifeos');
    final content = await tester.runAsync(
      () => codec.open(files.saved!, 'password1'),
    );
    expect(content!['tables'], {'mine': <Object?>[]});
    expect(find.textContaining('Last saved:'), findsOneWidget);
    expect(settings.values['backup.lastAt'], isNotNull);
  });

  testWidgets('closing the file window saves no date', (tester) async {
    await open(tester);
    files.cancel = true;
    await tap(tester, 'Save a backup');
    await type(tester, 'password1', 'password1');
    await tap(tester, 'Continue');
    expect(find.text('Backup saved.'), findsNothing);
    expect(find.text('You have not saved a backup yet.'), findsOneWidget);
    expect(settings.values['backup.lastAt'], isNull);
  });

  Future<Uint8List> aBackup(WidgetTester tester) async =>
      (await tester.runAsync(
        () => codec.seal({
          'schema': 11,
          'tables': <String, Object?>{'theirs': <Object?>[]},
        }, 'password1'),
      ))!;

  testWidgets('restoring warns, asks again after a wrong password', (
    tester,
  ) async {
    await open(tester);
    files.toPick = await aBackup(tester);
    await tap(tester, 'Restore a backup');
    expect(find.textContaining('will be replaced'), findsOneWidget);
    await type(tester, 'wrong-one');
    await tap(tester, 'Replace and restore');
    expect(find.text('Wrong password, or the file is damaged.'), findsWidgets);
    expect(store.restored, isNull);
    await type(tester, 'password1');
    await tap(tester, 'Replace and restore');
    expect(find.text('Your records are back.'), findsOneWidget);
    expect(store.restored, {'theirs': <Object?>[]});
  });

  testWidgets('cancelling the password restores nothing', (tester) async {
    await open(tester);
    files.toPick = await aBackup(tester);
    await tap(tester, 'Restore a backup');
    await tap(tester, 'Cancel');
    expect(store.restored, isNull);
  });

  testWidgets('choosing no file asks nothing', (tester) async {
    await open(tester);
    await tap(tester, 'Restore a backup');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('another kind of file says so', (tester) async {
    await open(tester);
    files.toPick = Uint8List(200);
    await tap(tester, 'Restore a backup');
    await type(tester, 'password1');
    await tap(tester, 'Replace and restore');
    expect(find.text('This file is not a LifeOS backup.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a failure while writing says nothing changed', (tester) async {
    await open(tester);
    store.fail = true;
    files.toPick = await aBackup(tester);
    await tap(tester, 'Restore a backup');
    await type(tester, 'password1');
    await tap(tester, 'Replace and restore');
    expect(find.textContaining('Nothing was changed'), findsOneWidget);
  });

  testWidgets('the restored language is used at once', (tester) async {
    await open(tester);
    store.onRestore = () => profile.saved = UserProfile.defaults().copyWith(
      language: AppLanguage.bengali,
    );
    files.toPick = await aBackup(tester);
    await tap(tester, 'Restore a backup');
    await type(tester, 'password1');
    await tap(tester, 'Replace and restore');
    await tester.pumpAndSettle();
    expect(find.text('আপনার হিসাব ফিরে এসেছে।'), findsOneWidget);
  });

  test('a paused step counter writes nothing over restored records', () async {
    final source = FakeStepSource();
    final settings = FakeSettingsRepository();
    final context = UserContext(
      weekStart: Stream.value(6),
      profile: Stream.value(UserProfile.defaults()),
      zones: FakeTimezones(),
      now: () => testNow,
    )..onInit();
    final steps = StepsController(
      source: source,
      settings: settings,
      context: context,
    );
    TestWidgetsFlutterBinding.ensureInitialized();
    steps.onInit();
    await steps.setAutomatic(true);
    source.emit(100);
    source.emit(160);
    await steps.suspend();
    expect(source.listened, isFalse);

    final restored = const StepLog(goal: 1234).toJson();
    await settings.set(StepsController.key, restored);
    steps.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();
    expect(settings.values[StepsController.key], restored);

    await steps.reload();
    expect(steps.log.value.goal, 1234);
    expect(steps.today, 0);
    steps.onClose();
    context.onClose();
  });

  group('the lock and the file window', () {
    late DateTime now;
    late AppLockController lock;

    setUp(() {
      now = DateTime(2026, 12, 13, 10);
      lock = AppLockController(
        service: _NoService(),
        deviceAuth: _NoAuth(),
        now: () => now,
      );
      lock.enabled.value = true;
    });

    const minute = Duration(minutes: 1);

    test('a minute choosing a file does not lock', () async {
      await lock.whileChoosingFile(() async {
        now = now.add(minute);
        expect(lock.shouldLockAfter(minute), isFalse);
      });
      expect(lock.shouldLockAfter(minute), isFalse, reason: 'just back');
      now = now.add(const Duration(seconds: 3));
      expect(lock.shouldLockAfter(minute), isTrue);
    });

    test('walking away from it does', () async {
      const long = Duration(minutes: 6);
      await lock.whileChoosingFile(() async {
        now = now.add(long);
        expect(lock.shouldLockAfter(long), isTrue);
      });
      expect(lock.shouldLockAfter(long), isTrue);
    });
  });

  for (final size in testScreenSizes.values) {
    for (final code in ['en', 'bn']) {
      testWidgets('fits $size, large text, $code', (tester) async {
        await open(tester, size: size, textScale: 2, locale: Locale(code));
        final save = code == 'en' ? 'Save a backup' : 'ব্যাকআপ রাখুন';
        await tester.scrollUntilVisible(find.text(save), 100);
        await tester.ensureVisible(find.text(save));
        await tester.pumpAndSettle();
        await tester.tap(find.text(save));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);

        // The export rows further down fit too.
        Navigator.of(tester.element(find.byType(AlertDialog))).pop();
        await tester.pumpAndSettle();
        final health = code == 'en' ? 'Health' : 'স্বাস্থ্য';
        await tester.scrollUntilVisible(find.text(health), 100);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

class _NoService implements AppLockService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _NoAuth implements DeviceAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
