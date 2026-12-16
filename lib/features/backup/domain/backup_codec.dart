import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Why a file could not be read as a backup.
enum BackupProblem {
  /// Not a LifeOS backup at all.
  notABackup,

  /// The password does not open it, or the file was changed or cut short.
  /// Encryption cannot tell these apart.
  wrongPassword,

  /// Written by a newer version of the app.
  newer,
}

class BackupException implements Exception {
  const BackupException(this.problem);
  final BackupProblem problem;

  @override
  String toString() => 'BackupException(${problem.name})';
}

/// Turns a backup's content into a password-protected file and back.
///
/// The file is: "LIFEOSBK", format version (1 byte), PBKDF2 iterations (4),
/// salt (16), nonce (12), the gzipped JSON encrypted with AES-256-GCM, and the
/// authentication tag (16). The header is authenticated too.
class BackupCodec {
  const BackupCodec({this.iterations = 150000});

  final int iterations;

  static const int formatVersion = 1;

  /// A crafted file must not be able to keep the phone busy for hours.
  static const int maxIterations = 1000000;

  static final List<int> _magic = ascii.encode('LIFEOSBK');
  static const int _saltLength = 16;
  static const int _nonceLength = 12;
  static const int _macLength = 16;
  static final int _headerLength =
      _magic.length + 1 + 4 + _saltLength + _nonceLength;

  Future<Uint8List> seal(Map<String, Object?> content, String password) async {
    final random = Random.secure();
    List<int> bytes(int n) => List.generate(n, (_) => random.nextInt(256));
    final salt = bytes(_saltLength);
    final nonce = bytes(_nonceLength);
    final count = ByteData(4)..setUint32(0, iterations);
    final header = [
      ..._magic,
      formatVersion,
      ...count.buffer.asUint8List(),
      ...salt,
      ...nonce,
    ];
    final box = await AesGcm.with256bits().encrypt(
      gzip.encode(utf8.encode(jsonEncode(content))),
      secretKey: await _key(password, salt, iterations),
      nonce: nonce,
      aad: header,
    );
    return Uint8List.fromList([...header, ...box.cipherText, ...box.mac.bytes]);
  }

  Future<Map<String, Object?>> open(Uint8List file, String password) async {
    if (file.length < _headerLength + _macLength) {
      throw const BackupException(BackupProblem.notABackup);
    }
    for (var i = 0; i < _magic.length; i++) {
      if (file[i] != _magic[i]) {
        throw const BackupException(BackupProblem.notABackup);
      }
    }
    var at = _magic.length;
    if (file[at] > formatVersion) {
      throw const BackupException(BackupProblem.newer);
    }
    at += 1;
    final count = ByteData.sublistView(file, at, at + 4).getUint32(0);
    if (count < 1 || count > maxIterations) {
      throw const BackupException(BackupProblem.notABackup);
    }
    at += 4;
    final salt = file.sublist(at, at + _saltLength);
    at += _saltLength;
    final nonce = file.sublist(at, at + _nonceLength);
    try {
      final plain = await AesGcm.with256bits().decrypt(
        SecretBox(
          file.sublist(_headerLength, file.length - _macLength),
          nonce: nonce,
          mac: Mac(file.sublist(file.length - _macLength)),
        ),
        secretKey: await _key(password, salt, count),
        aad: file.sublist(0, _headerLength),
      );
      return jsonDecode(utf8.decode(gzip.decode(plain)))
          as Map<String, Object?>;
    } on SecretBoxAuthenticationError {
      throw const BackupException(BackupProblem.wrongPassword);
    }
  }

  Future<SecretKey> _key(String password, List<int> salt, int count) => Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: count,
    bits: 256,
  ).deriveKeyFromPassword(password: password, nonce: salt);
}
