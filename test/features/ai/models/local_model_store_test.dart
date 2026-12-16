import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/models/data/local_model_store.dart';
import 'package:lifeos/features/ai/models/domain/model_entry.dart';

ModelEntry _entry({int size = 100}) => ModelEntry(
  id: 'm1',
  name: 'M',
  quantization: 'Q4_K_M',
  sizeBytes: size,
  sha256: 'a' * 64,
  url: 'https://example.com/m.gguf',
  license: 'x',
  minRamBytes: 1,
  isDefault: true,
);

void main() {
  late Directory dir;
  late LocalModelStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('model_store');
    store = LocalModelStore(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  File fin() => File('${dir.path}/m1.gguf');
  File part() => File('${dir.path}/m1.gguf.part');

  test('nothing is installed in an empty folder', () async {
    final m = _entry();
    expect(await store.isInstalled(m), isFalse);
    expect(await store.pathOf(m), isNull);
    expect(await store.partialBytes(m), 0);
  });

  test('a file of exactly the right size is installed', () async {
    fin().writeAsBytesSync(Uint8List(100));
    final m = _entry();
    expect(await store.isInstalled(m), isTrue);
    expect(await store.pathOf(m), fin().path);
  });

  test('a file that is too short or too long is not installed', () async {
    final m = _entry();
    fin().writeAsBytesSync(Uint8List(99));
    expect(await store.isInstalled(m), isFalse);
    expect(await store.pathOf(m), isNull);
    fin().writeAsBytesSync(Uint8List(101));
    expect(await store.isInstalled(m), isFalse);
  });

  test('partial bytes are the size of the .part file', () async {
    part().writeAsBytesSync(Uint8List(40));
    expect(await store.partialBytes(_entry()), 40);
  });

  test('a partial file as big as the model counts; bigger does not', () async {
    part().writeAsBytesSync(Uint8List(100));
    expect(await store.partialBytes(_entry()), 100);
    part().writeAsBytesSync(Uint8List(101));
    expect(await store.partialBytes(_entry()), 0);
  });

  test('delete removes the finished file and the partial file', () async {
    fin().writeAsBytesSync(Uint8List(100));
    part().writeAsBytesSync(Uint8List(10));
    await store.delete(_entry());
    expect(fin().existsSync(), isFalse);
    expect(part().existsSync(), isFalse);
  });

  test(
    'delete with nothing there is fine, and leaves other files alone',
    () async {
      final other = File('${dir.path}/other.gguf')
        ..writeAsBytesSync(Uint8List(5));
      await store.delete(_entry());
      expect(other.existsSync(), isTrue);
    },
  );
}
