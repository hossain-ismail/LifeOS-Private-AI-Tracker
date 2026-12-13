import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/startup/app_startup.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/key/database_key_provider.dart';

class _KeysMustNotBeRead implements DatabaseKeyProvider {
  @override
  Future<String> readKey() async => throw StateError('should not be called');
}

void main() {
  tearDown(Get.reset);

  test(
    'does nothing when the database is already open (safe to retry)',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      Get.put<AppDatabase>(database);

      await AppStartup(keyProvider: _KeysMustNotBeRead()).run();

      expect(Get.find<AppDatabase>(), same(database));
    },
  );
}
