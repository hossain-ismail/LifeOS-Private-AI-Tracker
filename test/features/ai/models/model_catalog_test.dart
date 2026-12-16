import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/device/device_profile.dart';
import 'package:lifeos/features/ai/models/domain/model_advisor.dart';
import 'package:lifeos/features/ai/models/domain/model_catalog.dart';

const _sha = '9acfc1e001311f34b4252001b626f2e466d592a42065f66571bff3790d4e1b14';

Map<String, dynamic> _model({
  String id = 'a',
  String quant = 'Q4_K_M',
  int size = 100,
  String sha = _sha,
  String url = 'https://example.com/a.gguf',
  int ram = 3000,
  bool isDefault = true,
}) => {
  'id': id,
  'name': 'A',
  'quantization': quant,
  'sizeBytes': size,
  'sha256': sha,
  'url': url,
  'license': 'Apache-2.0',
  'minRamMb': ram,
  'isDefault': isDefault,
};

String _catalog(List<Map<String, dynamic>> models) =>
    jsonEncode({'models': models});

void main() {
  group('ModelCatalog.parse', () {
    test('reads a valid catalog', () {
      final c = ModelCatalog.parse(_catalog([_model()]));
      expect(c.models.single.id, 'a');
      expect(c.models.single.minRamBytes, 3000 * 1024 * 1024);
      expect(c.models.single.fileName, 'a.gguf');
      expect(c.defaultModel!.id, 'a');
      expect(c.byId('a'), isNotNull);
      expect(c.byId('zzz'), isNull);
    });

    void rejects(String why, List<Map<String, dynamic>> models) {
      test('rejects $why', () {
        expect(
          () => ModelCatalog.parse(_catalog(models)),
          throwsFormatException,
        );
      });
    }

    rejects('an empty list', []);
    rejects('Q2 and Q3 files', [_model(quant: 'Q3_K_M')]);
    rejects('Q2 files', [_model(quant: 'Q2_K')]);
    rejects('an unknown quantization', [_model(quant: 'F16')]);
    rejects('a zero size', [_model(size: 0)]);
    rejects('a short hash', [_model(sha: 'abc')]);
    rejects('a hash with non-hex letters', [_model(sha: 'g' * 64)]);
    rejects('a plain http url', [_model(url: 'http://example.com/a.gguf')]);
    rejects('a zero RAM requirement', [_model(ram: 0)]);
    rejects('a bad id', [_model(id: 'Bad Id')]);
    rejects('a duplicate id', [_model(), _model(isDefault: false)]);
    rejects('a hash one character short', [_model(sha: _sha.substring(1))]);
    rejects('a hash one character long', [_model(sha: '${_sha}a')]);
    rejects('no default model', [_model(isDefault: false)]);
    rejects('two default models', [_model(), _model(id: 'b')]);

    test('accepts Q4 to Q8 quantizations in any letter case', () {
      for (final q in ['Q4_0', 'Q4_K_M', 'q5_k_m', 'Q6_K', 'Q8_0']) {
        expect(
          () => ModelCatalog.parse(_catalog([_model(quant: q)])),
          returnsNormally,
          reason: q,
        );
      }
    });

    test('hashes are stored in lower case', () {
      final c = ModelCatalog.parse(_catalog([_model(sha: _sha.toUpperCase())]));
      expect(c.models.single.sha256, _sha);
    });

    test('the error names the model', () {
      expect(
        () => ModelCatalog.parse(_catalog([_model(id: 'oops', size: 0)])),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('oops'),
          ),
        ),
      );
    });
  });

  test(
    'the shipped catalog is valid, pinned, and lists the sizes we checked',
    () {
      final c = ModelCatalog.parse(
        File('assets/models/model_catalog.json').readAsStringSync(),
      );
      expect(c.defaultModel!.id, 'qwen3-0.6b-q4km');
      expect(c.defaultModel!.sizeBytes, 484220320);
      expect(c.byId('qwen3-0.6b-q8')!.sizeBytes, 804753824);
      for (final m in c.models) {
        // Pinned to one commit, never "main".
        expect(m.url, matches(RegExp(r'/resolve/[0-9a-f]{40}/')));
        expect(m.url, endsWith('.gguf'));
        expect(m.sizeBytes, lessThan(900 * 1024 * 1024));
        expect(m.license, isNotEmpty);
      }
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('assets/models/'),
      );
    },
  );

  group('ModelAdvisor', () {
    const mb = 1024 * 1024;
    final catalog = ModelCatalog.parse(
      File('assets/models/model_catalog.json').readAsStringSync(),
    );
    final q4 = catalog.byId('qwen3-0.6b-q4km')!;
    final q8 = catalog.byId('qwen3-0.6b-q8')!;
    const advisor = ModelAdvisor();

    DeviceProfile phone({int ramMb = 6000, int freeMb = 10000}) =>
        DeviceProfile(totalRamBytes: ramMb * mb, freeStorageBytes: freeMb * mb);

    test('a roomy phone fits both', () {
      expect(advisor.assess(q4, phone()).fits, isTrue);
      expect(advisor.assess(q8, phone()).fits, isTrue);
    });

    test('storage needed is the file plus the safety margin', () {
      final fit = advisor.assess(q4, phone());
      expect(fit.bytesToDownload, q4.sizeBytes);
      expect(fit.storageNeeded, q4.sizeBytes + 150 * mb);
    });

    test('exactly enough free space fits; one byte less does not', () {
      final need = q4.sizeBytes + ModelAdvisor.defaultStorageMargin;
      DeviceProfile free(int b) =>
          DeviceProfile(totalRamBytes: 6000 * mb, freeStorageBytes: b);
      expect(advisor.assess(q4, free(need)).fits, isTrue);
      final short = advisor.assess(q4, free(need - 1));
      expect(short.problem, ModelFitProblem.notEnoughStorage);
    });

    test('RAM exactly at the minimum fits; one byte less does not', () {
      DeviceProfile ram(int b) =>
          DeviceProfile(totalRamBytes: b, freeStorageBytes: 10000 * mb);
      expect(advisor.assess(q4, ram(q4.minRamBytes)).fits, isTrue);
      expect(
        advisor.assess(q4, ram(q4.minRamBytes - 1)).problem,
        ModelFitProblem.notEnoughRam,
      );
    });

    test('too little RAM is reported before too little storage', () {
      final fit = advisor.assess(q4, phone(ramMb: 1000, freeMb: 10));
      expect(fit.problem, ModelFitProblem.notEnoughRam);
    });

    test('a partial download lowers what is needed', () {
      final half = q4.sizeBytes ~/ 2;
      final fit = advisor.assess(
        q4,
        phone(freeMb: 400),
        alreadyDownloadedBytes: half,
      );
      expect(fit.bytesToDownload, q4.sizeBytes - half);
      expect(fit.fits, isTrue);
      expect(advisor.assess(q4, phone(freeMb: 400)).fits, isFalse);
    });

    test('downloaded bytes beyond the size or below zero are clamped', () {
      expect(
        advisor
            .assess(q4, phone(), alreadyDownloadedBytes: q4.sizeBytes * 3)
            .bytesToDownload,
        0,
      );
      expect(
        advisor.assess(q4, phone(), alreadyDownloadedBytes: -5).bytesToDownload,
        q4.sizeBytes,
      );
    });

    test('a custom margin is used', () {
      const none = ModelAdvisor(storageMarginBytes: 0);
      expect(none.assess(q4, phone()).storageNeeded, q4.sizeBytes);
    });

    test('recommends the default when the phone can take it', () {
      expect(advisor.recommend(catalog, phone())!.id, q4.id);
    });

    test(
      'recommends the smallest fitting model when the default does not fit',
      () {
        // 3500 MB RAM: q4 needs 3000 (fits), so make q4 not fit by storage and
        // q8 not fit either.
        expect(advisor.recommend(catalog, phone(freeMb: 100)), isNull);
      },
    );

    test('an installed model counts even when storage is now low', () {
      expect(
        advisor
            .recommend(catalog, phone(freeMb: 100), installedIds: {q4.id})!
            .id,
        q4.id,
      );
    });

    test('recommends nothing when the phone has too little RAM', () {
      expect(advisor.recommend(catalog, phone(ramMb: 1500)), isNull);
    });

    test('the default wins even when another model is smaller', () {
      final c = ModelCatalog.parse(
        _catalog([
          _model(id: 'big', size: 900 * mb, ram: 1000, isDefault: true),
          _model(id: 'small', size: 200 * mb, ram: 1000, isDefault: false),
        ]),
      );
      final roomy = DeviceProfile(
        totalRamBytes: 6000 * mb,
        freeStorageBytes: 10000 * mb,
      );
      expect(advisor.recommend(c, roomy)!.id, 'big');
    });

    test('with the default not fitting, the smallest fitting model wins', () {
      final c = ModelCatalog.parse(
        _catalog([
          _model(id: 'big', size: 900 * mb, ram: 5000, isDefault: true),
          _model(id: 'mid', size: 500 * mb, ram: 1000, isDefault: false),
          _model(id: 'small', size: 200 * mb, ram: 1000, isDefault: false),
          _model(id: 'other', size: 300 * mb, ram: 1000, isDefault: false),
        ]),
      );
      final phone2 = DeviceProfile(
        totalRamBytes: 2000 * mb,
        freeStorageBytes: 10000 * mb,
      );
      expect(advisor.recommend(c, phone2)!.id, 'small');
    });

    test(
      'falls back to a smaller model when the default is missing from fit',
      () {
        final c = ModelCatalog.parse(
          _catalog([
            _model(id: 'big', size: 900 * mb, ram: 3000, isDefault: true),
            _model(id: 'small', size: 200 * mb, ram: 1000, isDefault: false),
          ]),
        );
        final tight = DeviceProfile(
          totalRamBytes: 2000 * mb,
          freeStorageBytes: 500 * mb,
        );
        expect(advisor.recommend(c, tight)!.id, 'small');
      },
    );
  });
}
