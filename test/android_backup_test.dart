import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The database key cannot leave the phone, so the database must not either.
/// These read the Android files themselves, because a wrong or missing line
/// there only shows up later, on a new phone.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  String xml(String name) =>
      File('android/app/src/main/res/xml/$name').readAsStringSync();

  /// The <application ...> opening tag.
  final application = RegExp(r'<application[^>]*>')
      .firstMatch(manifest)!
      .group(0)!;

  test('backup is switched off', () {
    expect(application, contains('android:allowBackup="false"'));
  });

  test('the manifest points at both rule files', () {
    expect(
      application,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(
      application,
      contains('android:fullBackupContent="@xml/backup_rules"'),
    );
  });

  const domains = ['root', 'file', 'database', 'sharedpref', 'external'];

  test(
    'Android 12+ rules exclude every domain from cloud backup and transfer',
    () {
      final rules = xml('data_extraction_rules.xml');
      for (final section in ['cloud-backup', 'device-transfer']) {
        final body = RegExp(
          '<$section>(.*?)</$section>',
          dotAll: true,
        ).firstMatch(rules)!.group(1)!;
        for (final d in domains) {
          expect(
            body,
            contains('<exclude domain="$d" />'),
            reason: '$section $d',
          );
        }
        expect(body, isNot(contains('<include')), reason: section);
      }
    },
  );

  test('Android 11 and older rules exclude every domain', () {
    final rules = xml('backup_rules.xml');
    for (final d in domains) {
      expect(rules, contains('<exclude domain="$d" />'), reason: d);
    }
    expect(rules, isNot(contains('<include')));
  });

  test('the allowBackup line is not turned back on anywhere else', () {
    expect(manifest, isNot(contains('allowBackup="true"')));
  });
}
