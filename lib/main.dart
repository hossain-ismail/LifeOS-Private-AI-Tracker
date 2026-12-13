import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/database/encrypted_database.dart';
import 'core/database/key/temporary_dev_key_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO(F03): swap TemporaryDevKeyProvider for the Keystore-backed provider.
  final executor = await openEncryptedAppDatabase(
    const TemporaryDevKeyProvider(),
  );
  final database = AppDatabase(executor);
  await database.ensureOpen();
  Get.put<AppDatabase>(database, permanent: true);

  runApp(const LifeOSApp());
}
