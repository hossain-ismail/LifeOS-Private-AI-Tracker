import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/model_download.dart';
import '../domain/model_entry.dart';

/// Downloads a model with plain `dart:io` (no extra network package).
///
/// - The file grows in `<id>.gguf.part`; a stopped download resumes from the
///   bytes already there (HTTP Range).
/// - When all bytes are in, the SHA-256 must match the catalog before the
///   file gets its final name. A wrong file is deleted, never kept.
class HttpModelDownloader implements ModelDownloader {
  HttpModelDownloader({
    required this.directory,
    HttpClient Function()? clientFactory,
    this.connectionTimeout = const Duration(seconds: 30),
    this.idleTimeout = const Duration(seconds: 60),
  }) : _clientFactory = clientFactory ?? HttpClient.new;

  final Directory directory;
  final HttpClient Function() _clientFactory;
  final Duration connectionTimeout;
  final Duration idleTimeout;

  File partFile(ModelEntry m) => File('${directory.path}/${m.fileName}.part');
  File finalFile(ModelEntry m) => File('${directory.path}/${m.fileName}');

  /// Bytes of a stopped download that can be resumed (0 if none).
  int partialBytes(ModelEntry m) {
    final f = partFile(m);
    if (!f.existsSync()) return 0;
    final n = f.lengthSync();
    return n > m.sizeBytes ? 0 : n;
  }

  @override
  Future<String?> download(
    ModelEntry model, {
    void Function(DownloadProgress progress)? onProgress,
    void Function()? onVerifying,
    CancelToken? cancel,
  }) async {
    await directory.create(recursive: true);
    final part = partFile(model);
    var have = 0;
    if (part.existsSync()) {
      have = part.lengthSync();
      if (have > model.sizeBytes) {
        await part.delete();
        have = 0;
      }
    }

    if (have < model.sizeBytes) {
      final finished = await _fetch(model, part, have, onProgress, cancel);
      if (!finished) return null;
    }

    final size = part.lengthSync();
    if (size != model.sizeBytes) {
      throw DownloadException(
        DownloadFailure.wrongSize,
        'expected ${model.sizeBytes} bytes, have $size',
      );
    }
    onVerifying?.call();
    final digest = await sha256FileHex(part);
    if (digest != model.sha256) {
      await part.delete();
      throw const DownloadException(DownloadFailure.hashMismatch);
    }
    final target = finalFile(model);
    if (target.existsSync()) await target.delete();
    await part.rename(target.path);
    return target.path;
  }

  /// Returns false when cancelled.
  Future<bool> _fetch(
    ModelEntry model,
    File part,
    int have,
    void Function(DownloadProgress)? onProgress,
    CancelToken? cancel,
  ) async {
    final client = _clientFactory()..connectionTimeout = connectionTimeout;
    try {
      final request = await client.getUrl(Uri.parse(model.url));
      if (have > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
      }
      final response = await request.close().timeout(idleTimeout);

      var append = have > 0;
      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
        await response.drain<void>();
        // The server says our partial file is out of range: start over.
        await part.delete();
        return await _fetchFresh(model, part, onProgress, cancel);
      }
      if (response.statusCode == HttpStatus.ok && have > 0) {
        // The server ignored Range and is sending the whole file.
        append = false;
        have = 0;
      } else if (response.statusCode != HttpStatus.ok &&
          response.statusCode != HttpStatus.partialContent) {
        await response.drain<void>();
        throw DownloadException(
          DownloadFailure.badStatus,
          'HTTP ${response.statusCode}',
        );
      }

      final sink = part.openSync(
        mode: append ? FileMode.append : FileMode.write,
      );
      var received = have;
      try {
        await for (final chunk in response.timeout(idleTimeout)) {
          if (cancel?.isCancelled ?? false) {
            return false;
          }
          sink.writeFromSync(chunk);
          received += chunk.length;
          onProgress?.call(DownloadProgress(received, model.sizeBytes));
          if (received > model.sizeBytes) {
            throw DownloadException(
              DownloadFailure.wrongSize,
              'received more than ${model.sizeBytes} bytes',
            );
          }
        }
      } on DownloadException {
        sink.closeSync();
        await part.delete();
        rethrow;
      } finally {
        if (part.existsSync()) {
          try {
            sink.closeSync();
          } on FileSystemException {
            // Already closed above.
          }
        }
      }
      return !(cancel?.isCancelled ?? false);
    } on SocketException catch (e) {
      throw DownloadException(DownloadFailure.network, e.message);
    } on TimeoutException {
      throw const DownloadException(DownloadFailure.network, 'timed out');
    } on HttpException catch (e) {
      throw DownloadException(DownloadFailure.network, e.message);
    } on HandshakeException catch (e) {
      throw DownloadException(DownloadFailure.network, e.message);
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> _fetchFresh(
    ModelEntry model,
    File part,
    void Function(DownloadProgress)? onProgress,
    CancelToken? cancel,
  ) => _fetch(model, part, 0, onProgress, cancel);

  /// SHA-256 of a whole file as lower-case hex, read in chunks so a large
  /// model never has to fit in memory.
  static Future<String> sha256FileHex(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }
}
