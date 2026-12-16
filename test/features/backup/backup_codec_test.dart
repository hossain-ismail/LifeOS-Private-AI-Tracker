import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/backup/domain/backup_codec.dart';

const codec = BackupCodec(iterations: 10);

Matcher fails(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  const content = <String, Object?>{'note': 'চা 20', 'n': 7};

  test('opens with the right password', () async {
    final file = await codec.seal(content, 'correct horse');
    expect(await codec.open(file, 'correct horse'), content);
  });

  test('nothing readable is left in the file', () async {
    final file = await codec.seal({'note': 'secretsecret'}, 'password1');
    expect(String.fromCharCodes(file), isNot(contains('secret')));
    expect(String.fromCharCodes(file.sublist(0, 8)), 'LIFEOSBK');
  });

  test('two backups of the same thing differ', () async {
    final a = await codec.seal(content, 'password1');
    final b = await codec.seal(content, 'password1');
    expect(a, isNot(b));
  });

  test('a wrong password', () async {
    final file = await codec.seal(content, 'password1');
    expect(codec.open(file, 'password2'), fails(BackupProblem.wrongPassword));
  });

  test('a changed or shortened file is refused', () async {
    final file = await codec.seal(content, 'password1');
    for (final at in [20, 40, file.length - 1]) {
      final changed = Uint8List.fromList(file)..[at] ^= 1;
      expect(
        codec.open(changed, 'password1'),
        fails(BackupProblem.wrongPassword),
        reason: 'byte $at',
      );
    }
    expect(
      codec.open(file.sublist(0, file.length - 3), 'password1'),
      fails(BackupProblem.wrongPassword),
    );
  });

  test('some other file', () async {
    expect(
      codec.open(Uint8List.fromList(List.filled(100, 65)), 'x'),
      fails(BackupProblem.notABackup),
    );
    expect(codec.open(Uint8List(3), 'x'), fails(BackupProblem.notABackup));
  });

  test('a newer format', () async {
    final file = await codec.seal(content, 'password1');
    file[8] = BackupCodec.formatVersion + 1;
    expect(codec.open(file, 'password1'), fails(BackupProblem.newer));
  });

  test('an absurd number of rounds is not attempted', () async {
    final file = await codec.seal(content, 'password1');
    ByteData.sublistView(file).setUint32(9, BackupCodec.maxIterations + 1);
    expect(codec.open(file, 'password1'), fails(BackupProblem.notABackup));
    ByteData.sublistView(file).setUint32(9, 0);
    expect(codec.open(file, 'password1'), fails(BackupProblem.notABackup));
  });
}
