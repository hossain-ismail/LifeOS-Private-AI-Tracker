import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/models/data/http_model_downloader.dart';
import 'package:lifeos/features/ai/models/data/local_model_store.dart';
import 'package:lifeos/features/ai/models/domain/model_download.dart';
import 'package:lifeos/features/ai/models/domain/model_entry.dart';

/// A tiny real HTTP server so the downloader is tested over real sockets.
class _Server {
  _Server(this.body);

  final Uint8List body;
  late HttpServer http;
  final List<String?> rangeHeaders = [];
  int requests = 0;

  /// 'range' (normal), 'ignoreRange', 'notFound', 'cutHalf', 'tooMuch', 'range416'
  String mode = 'range';

  Future<void> start() async {
    http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    http.listen((req) async {
      requests++;
      final res = req.response;
      if (req.uri.path == '/start') {
        res.statusCode = HttpStatus.found;
        res.headers.set(HttpHeaders.locationHeader, '/file');
        await res.close();
        return;
      }
      final range = req.headers.value(HttpHeaders.rangeHeader);
      rangeHeaders.add(range);
      if (mode == 'notFound') {
        res.statusCode = HttpStatus.notFound;
        await res.close();
        return;
      }
      if (mode == 'range416' && range != null) {
        res.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        await res.close();
        mode = 'range';
        return;
      }
      var start = 0;
      if (mode != 'ignoreRange' && range != null) {
        start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)![1]!);
        res.statusCode = HttpStatus.partialContent;
      }
      var data = body.sublist(start);
      if (mode == 'tooMuch') data = Uint8List.fromList([...data, 1, 2, 3]);
      res.contentLength = data.length;
      try {
        final end = mode == 'cutHalf' ? data.length ~/ 2 : data.length;
        for (var i = 0; i < end; i += 16384) {
          res.add(data.sublist(i, (i + 16384).clamp(0, end)));
          await res.flush();
          // Paced like a real network, so the client sees many small chunks.
          await Future<void>.delayed(const Duration(milliseconds: 4));
        }
        if (mode == 'cutHalf') {
          mode = 'range'; // the next try works
          (await res.detachSocket()).destroy();
          return;
        }
        await res.close();
      } on Object {
        // Client went away (cancel / timeout).
      }
    });
  }

  String url([String path = '/file']) => 'http://127.0.0.1:${http.port}$path';
  Future<void> stop() => http.close(force: true);
}

ModelEntry _entry(Uint8List body, String url, {String? sha}) => ModelEntry(
  id: 'test-model',
  name: 'Test',
  quantization: 'Q4_K_M',
  sizeBytes: body.length,
  sha256: sha ?? sha256.convert(body).toString(),
  url: url,
  license: 'x',
  minRamBytes: 1,
  isDefault: true,
);

void main() {
  late Directory dir;
  late Uint8List body;
  late _Server server;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('model_dl');
    body = Uint8List.fromList(List.generate(300000, (i) => (i * 31 + 7) % 256));
    server = _Server(body);
    await server.start();
  });

  tearDown(() async {
    await server.stop();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  HttpModelDownloader downloader() => HttpModelDownloader(
    directory: dir,
    idleTimeout: const Duration(seconds: 5),
  );

  test(
    'downloads, verifies and renames the file; progress reaches 100%',
    () async {
      final m = _entry(body, server.url());
      final progress = <double>[];
      final path = await downloader().download(
        m,
        onProgress: (p) => progress.add(p.fraction),
      );
      expect(path, '${dir.path}/test-model.gguf');
      expect(File(path!).readAsBytesSync(), body);
      expect(File('$path.part').existsSync(), isFalse);
      expect(progress.last, 1.0);
      expect(progress.first, lessThan(1.0));
      expect(progress, orderedEquals([...progress]..sort()));
    },
  );

  test('resumes from the partial file using a Range request', () async {
    final m = _entry(body, server.url());
    File('${dir.path}/test-model.gguf.part')
        .writeAsBytesSync(body.sublist(0, 120000));
    final d = downloader();
    expect(await LocalModelStore(dir).partialBytes(m), 120000);
    final first = <int>[];
    final path = await d.download(
      m,
      onProgress: (p) => first.add(p.receivedBytes),
    );
    expect(server.rangeHeaders.single, 'bytes=120000-');
    expect(File(path!).readAsBytesSync(), body);
    // Progress counts the old bytes too.
    expect(first.first, greaterThan(120000));
  });

  test(
    'a server that ignores Range gives a correct file, not a doubled one',
    () async {
      server.mode = 'ignoreRange';
      final m = _entry(body, server.url());
      File('${dir.path}/test-model.gguf.part')
          .writeAsBytesSync(body.sublist(0, 50000));
      final path = await downloader().download(m);
      expect(File(path!).readAsBytesSync(), body);
    },
  );

  test('a 416 answer restarts the download from zero', () async {
    server.mode = 'range416';
    final m = _entry(body, server.url());
    File('${dir.path}/test-model.gguf.part')
        .writeAsBytesSync(body.sublist(0, 50000));
    final path = await downloader().download(m);
    expect(File(path!).readAsBytesSync(), body);
    expect(server.rangeHeaders, ['bytes=50000-', null]);
  });

  test('keeps the Range header through a redirect', () async {
    final m = _entry(body, server.url('/start'));
    File('${dir.path}/test-model.gguf.part')
        .writeAsBytesSync(body.sublist(0, 70000));
    final path = await downloader().download(m);
    expect(File(path!).readAsBytesSync(), body);
    expect(server.rangeHeaders.single, 'bytes=70000-');
  });

  test('a wrong hash deletes the file and nothing is installed', () async {
    final m = _entry(body, server.url(), sha: 'a' * 64);
    await expectLater(
      downloader().download(m),
      throwsA(
        isA<DownloadException>().having(
          (e) => e.failure,
          'failure',
          DownloadFailure.hashMismatch,
        ),
      ),
    );
    expect(dir.listSync(), isEmpty);
  });

  test('an HTTP error is reported and leaves no files', () async {
    server.mode = 'notFound';
    final m = _entry(body, server.url());
    await expectLater(
      downloader().download(m),
      throwsA(
        isA<DownloadException>()
            .having((e) => e.failure, 'failure', DownloadFailure.badStatus)
            .having((e) => e.detail, 'detail', contains('404')),
      ),
    );
    expect(dir.listSync(), isEmpty);
  });

  test(
    'a broken connection keeps the partial file; the next try finishes it',
    () async {
      server.mode = 'cutHalf';
      final m = _entry(body, server.url());
      final d = downloader();
      await expectLater(
        d.download(m),
        throwsA(
          isA<DownloadException>().having(
            (e) => e.failure,
            'failure',
            DownloadFailure.network,
          ),
        ),
      );
      final kept = await LocalModelStore(dir).partialBytes(m);
      expect(kept, greaterThan(0));
      expect(kept, lessThan(body.length));
      expect(d.finalFile(m).existsSync(), isFalse);

      final path = await d.download(m);
      expect(File(path!).readAsBytesSync(), body);
      expect(server.rangeHeaders.last, 'bytes=$kept-');
    },
  );

  test('an unreachable server is a network failure', () async {
    final m = _entry(body, server.url());
    await server.stop();
    await expectLater(
      downloader().download(m),
      throwsA(
        isA<DownloadException>().having(
          (e) => e.failure,
          'failure',
          DownloadFailure.network,
        ),
      ),
    );
  });

  test(
    'cancel stops the download, returns null and keeps the partial file',
    () async {
      final m = _entry(body, server.url());
      final cancel = CancelToken();
      final d = downloader();
      final result = await d.download(
        m,
        cancel: cancel,
        onProgress: (p) {
          if (p.receivedBytes > 100000) cancel.cancel();
        },
      );
      expect(result, isNull);
      final left = await LocalModelStore(dir).partialBytes(m);
      expect(left, greaterThan(100000));
      expect(left, lessThan(body.length));
      expect(d.finalFile(m).existsSync(), isFalse);

      final path = await d.download(m);
      expect(File(path!).readAsBytesSync(), body);
    },
  );

  test(
    'a server sending too many bytes fails and the file is removed',
    () async {
      server.mode = 'tooMuch';
      final m = _entry(body, server.url());
      await expectLater(
        downloader().download(m),
        throwsA(
          isA<DownloadException>().having(
            (e) => e.failure,
            'failure',
            DownloadFailure.wrongSize,
          ),
        ),
      );
      expect(dir.listSync(), isEmpty);
    },
  );

  test(
    'a partial file bigger than the model is thrown away and restarted',
    () async {
      final m = _entry(body, server.url());
      File('${dir.path}/test-model.gguf.part')
          .writeAsBytesSync(Uint8List(body.length + 10));
      final d = downloader();
      expect(await LocalModelStore(dir).partialBytes(m), 0);
      final path = await d.download(m);
      expect(File(path!).readAsBytesSync(), body);
      expect(server.rangeHeaders.single, isNull);
    },
  );

  test(
    'a complete partial file is only verified, with no request at all',
    () async {
      final m = _entry(body, server.url());
      File('${dir.path}/test-model.gguf.part').writeAsBytesSync(body);
      final path = await downloader().download(m);
      expect(File(path!).readAsBytesSync(), body);
      expect(server.requests, 0);
    },
  );

  test('a complete but corrupted partial file is deleted', () async {
    final m = _entry(body, server.url());
    final bad = Uint8List.fromList(body)..[10] ^= 0xFF;
    File('${dir.path}/test-model.gguf.part').writeAsBytesSync(bad);
    await expectLater(
      downloader().download(m),
      throwsA(
        isA<DownloadException>().having(
          (e) => e.failure,
          'failure',
          DownloadFailure.hashMismatch,
        ),
      ),
    );
    expect(dir.listSync(), isEmpty);
  });

  test(
    'says "checking" once, after the last byte and before it finishes',
    () async {
      final m = _entry(body, server.url());
      final events = <String>[];
      final path = await downloader().download(
        m,
        onProgress: (p) {
          if (p.receivedBytes == body.length) events.add('last byte');
        },
        onVerifying: () => events.add('verifying'),
      );
      expect(path, isNotNull);
      expect(events, ['last byte', 'verifying']);
    },
  );

  test('cancel at the very last chunk still counts as cancelled', () async {
    final m = _entry(body, server.url());
    final cancel = CancelToken();
    final d = downloader();
    final result = await d.download(
      m,
      cancel: cancel,
      onProgress: (p) {
        if (p.receivedBytes == body.length) cancel.cancel();
      },
    );
    expect(result, isNull);
    expect(d.finalFile(m).existsSync(), isFalse);
    // All bytes are kept for the next try, which only has to check them.
    expect(await LocalModelStore(dir).partialBytes(m), body.length);
    final path = await d.download(m);
    expect(File(path!).readAsBytesSync(), body);
  });

  test('creates the folder when it does not exist', () async {
    final nested = Directory('${dir.path}/a/b');
    final d = HttpModelDownloader(directory: nested);
    final path = await d.download(_entry(body, server.url()));
    expect(File(path!).existsSync(), isTrue);
  });

  test('replaces an older final file', () async {
    final m = _entry(body, server.url());
    File('${dir.path}/test-model.gguf').writeAsStringSync('old');
    final path = await downloader().download(m);
    expect(File(path!).readAsBytesSync(), body);
  });

  test('sha256FileHex matches the crypto package', () async {
    final f = File('${dir.path}/x')..writeAsBytesSync(body);
    expect(
      await HttpModelDownloader.sha256FileHex(f),
      sha256.convert(body).toString(),
    );
  });

  test('DownloadProgress fraction is clamped and safe for unknown totals', () {
    expect(const DownloadProgress(5, 10).fraction, 0.5);
    expect(const DownloadProgress(20, 10).fraction, 1.0);
    expect(const DownloadProgress(5, 0).fraction, 0.0);
  });
}
