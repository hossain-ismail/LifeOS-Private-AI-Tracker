import 'dart:io';

import '../domain/model_entry.dart';
import '../domain/model_store.dart';

/// Keeps model files in one folder (the app's private storage).
class LocalModelStore implements ModelStore {
  LocalModelStore(this.directory);

  final Directory directory;

  File _final(ModelEntry m) => File('${directory.path}/${m.fileName}');
  File _part(ModelEntry m) => File('${directory.path}/${m.fileName}.part');

  @override
  Future<bool> isInstalled(ModelEntry model) async {
    final f = _final(model);
    return f.existsSync() && f.lengthSync() == model.sizeBytes;
  }

  @override
  Future<String?> pathOf(ModelEntry model) async =>
      await isInstalled(model) ? _final(model).path : null;

  @override
  Future<int> partialBytes(ModelEntry model) async {
    final f = _part(model);
    if (!f.existsSync()) return 0;
    final n = f.lengthSync();
    return n > model.sizeBytes ? 0 : n;
  }

  @override
  Future<void> delete(ModelEntry model) async {
    for (final f in [_final(model), _part(model)]) {
      if (f.existsSync()) await f.delete();
    }
  }
}
