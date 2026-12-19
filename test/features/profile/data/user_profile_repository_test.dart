import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/edition.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/encrypted_database.dart';
import 'package:lifeos/features/profile/data/user_profile_repository_impl.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

import '../fakes.dart';
import '../../../support/test_database_key.dart';

void main() {
  late Directory dir;
  late AppDatabase db;
  late UserProfileRepositoryImpl repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lifeos_profile_test');
    final key = randomTestKey();
    db = AppDatabase(openEncryptedFileDatabase(File('${dir.path}/t.db'), key));
    repository = UserProfileRepositoryImpl(db.userProfileDao, FakeTimezones());
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<int> rowCount() async {
    final rows = await db.customSelect('SELECT id FROM user_profile').get();
    return rows.length;
  }

  Future<void> insertRaw({
    String currency = 'BDT',
    String timezone = 'Asia/Dhaka',
    String language = 'en',
    String modules = 'money,time,health',
    String? name = 'Rina',
    String? deletedAt,
  }) {
    return db.customStatement(
      'INSERT INTO user_profile (id, created_at, updated_at, deleted_at, name, '
      'currency_code, timezone_id, language_code, enabled_modules) '
      "VALUES (lower(hex(randomblob(8))), '2026-01-01T00:00:00.000Z', "
      "'2026-01-01T00:00:00.000Z', ?, ?, ?, ?, ?, ?)",
      [deletedAt, name, currency, timezone, language, modules],
    );
  }

  final profile = UserProfile(
    name: 'Rina',
    currency: Currencies.byCode('USD')!,
    timezoneId: 'Asia/Kolkata',
    language: AppLanguage.bengali,
    modules: {AppModule.money, AppModule.medicines},
  );

  test('there is no profile before onboarding', () async {
    expect(await repository.get(), isNull);
    expect(await rowCount(), 0);
  });

  test('a saved profile comes back exactly as saved', () async {
    await repository.save(profile);
    expect(await repository.get(), profile);
  });

  test('a profile without a name round-trips with a null name', () async {
    await repository.save(UserProfile.defaults());
    final loaded = await repository.get();
    expect(loaded!.name, isNull);
    expect(loaded, UserProfile.defaults());
  });

  test('saving twice updates the one row; it does not add another', () async {
    await repository.save(profile);
    await repository.save(profile.withName('Rima'));

    expect(await rowCount(), 1);
    expect((await repository.get())!.name, 'Rima');
  });

  test('two saves at the same moment still leave exactly one row', () async {
    await Future.wait([
      repository.save(UserProfile.defaults().withName('A')),
      repository.save(UserProfile.defaults().withName('B')),
      repository.save(UserProfile.defaults().withName('C')),
    ]);

    expect(await rowCount(), 1);
    expect({'A', 'B', 'C'}, contains((await repository.get())!.name));
  });

  test(
    'created_at stays and updated_at moves forward on a later save',
    () async {
      await repository.save(profile);
      final first = await db.userProfileDao.findActive();

      await Future<void>.delayed(const Duration(milliseconds: 20));
      await repository.save(profile.withName('Rima'));
      final second = await db.userProfileDao.findActive();

      expect(second!.id, first!.id);
      expect(second.createdAt, first.createdAt);
      expect(second.updatedAt.isAfter(first.updatedAt), isTrue);
      expect(second.updatedAt.isUtc, isTrue);
    },
  );

  test(
    'a soft-deleted profile is ignored, and saving then creates a new one',
    () async {
      await insertRaw(name: 'Gone', deletedAt: '2026-02-01T00:00:00.000Z');
      expect(await repository.get(), isNull);

      await repository.save(profile);
      expect((await repository.get())!.name, 'Rina');
      expect(
        await rowCount(),
        2,
        reason: 'the deleted row is kept, not reused',
      );
    },
  );

  test('watch gives null first, then every change', () async {
    final seen = <UserProfile?>[];
    final subscription = repository.watch().listen(seen.add);
    await pumpEventQueue();

    await repository.save(profile);
    await pumpEventQueue();
    await repository.save(profile.withName('Rima'));
    await pumpEventQueue();
    await subscription.cancel();

    expect(seen.map((p) => p?.name), [null, 'Rina', 'Rima']);
  });

  group('a damaged or outdated row is repaired when read, field by field', () {
    test('unknown currency falls back to taka', () async {
      await insertRaw(currency: 'XXX');
      expect((await repository.get())!.currency, Currencies.bdt);
    });

    test('a time zone the data no longer knows falls back to Dhaka', () async {
      await insertRaw(timezone: 'Asia/Calcutta');
      expect((await repository.get())!.timezoneId, 'Asia/Dhaka');
    });

    test('unknown language falls back to English', () async {
      await insertRaw(language: 'fr');
      expect((await repository.get())!.language, AppLanguage.english);
    });

    test('no main module left gets the default modules back', () async {
      await insertRaw(modules: 'goals');
      expect((await repository.get())!.modules, AppModule.defaults);
    });

    test('Medicines is kept when the main modules are repaired', () async {
      await insertRaw(modules: 'medicines');
      expect((await repository.get())!.modules, {
        ...AppModule.defaults,
        AppModule.medicines,
      });
    });

    test('the Google Play edition drops the Medicines module', () async {
      Edition.medical = false;
      addTearDown(() => Edition.medical = true);
      await insertRaw(modules: 'money,medicines');
      expect((await repository.get())!.modules, {AppModule.money});
    });

    test(
      'the Google Play edition: only Medicines left gets the defaults',
      () async {
        Edition.medical = false;
        addTearDown(() => Edition.medical = true);
        await insertRaw(modules: 'medicines');
        expect((await repository.get())!.modules, AppModule.defaults);
      },
    );

    test('a spaces-only name becomes no name', () async {
      await insertRaw(name: '   ');
      expect((await repository.get())!.name, isNull);
    });

    test(
      'valid fields are untouched while another field is repaired',
      () async {
        await insertRaw(currency: 'XXX', language: 'bn', name: 'Rina');
        final loaded = (await repository.get())!;
        expect(loaded.language, AppLanguage.bengali);
        expect(loaded.name, 'Rina');
      },
    );

    test('repairing on read does not rewrite the row', () async {
      await insertRaw(currency: 'XXX');
      await repository.get();
      final row = await db.userProfileDao.findActive();
      expect(row!.currencyCode, 'XXX');
    });
  });
}
