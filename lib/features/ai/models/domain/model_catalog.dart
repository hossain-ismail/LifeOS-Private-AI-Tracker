import 'dart:convert';

import 'model_entry.dart';

/// The list of models the app offers, read from `assets/models/model_catalog.json`.
class ModelCatalog {
  const ModelCatalog(this.models);

  final List<ModelEntry> models;

  ModelEntry? byId(String id) {
    for (final m in models) {
      if (m.id == id) return m;
    }
    return null;
  }

  ModelEntry? get defaultModel {
    for (final m in models) {
      if (m.isDefault) return m;
    }
    return null;
  }

  static final RegExp _hex64 = RegExp(r'^[0-9a-f]{64}$');
  static final RegExp _allowedQuant = RegExp(
    r'^(Q4|Q5|Q6|Q8)_',
    caseSensitive: false,
  );

  /// Reads and checks the catalog. A bad entry stops the whole catalog, so a
  /// typo can never put a wrong or unsafe download in front of a user.
  factory ModelCatalog.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final seen = <String>{};
    final models = <ModelEntry>[];
    var defaults = 0;
    for (final raw in (json['models'] as List)) {
      final m = raw as Map<String, dynamic>;
      final id = m['id'] as String;
      void fail(String why) => throw FormatException('Model "$id": $why');

      if (id.isEmpty || !RegExp(r'^[a-z0-9._-]+$').hasMatch(id)) {
        fail('id must be lower-case letters, digits, . _ -');
      }
      if (!seen.add(id)) fail('duplicate id');
      final quant = m['quantization'] as String;
      if (!_allowedQuant.hasMatch(quant)) {
        fail('quantization $quant is not allowed (only Q4-Q8)');
      }
      final size = m['sizeBytes'] as int;
      if (size <= 0) fail('sizeBytes must be positive');
      final sha = (m['sha256'] as String).toLowerCase();
      if (!_hex64.hasMatch(sha)) fail('sha256 must be 64 hex characters');
      final url = m['url'] as String;
      if (!url.startsWith('https://')) fail('url must be https');
      final ramMb = m['minRamMb'] as int;
      if (ramMb <= 0) fail('minRamMb must be positive');
      final isDefault = m['isDefault'] == true;
      if (isDefault) defaults++;
      models.add(
        ModelEntry(
          id: id,
          name: m['name'] as String,
          quantization: quant,
          sizeBytes: size,
          sha256: sha,
          url: url,
          license: m['license'] as String,
          minRamBytes: ramMb * 1024 * 1024,
          isDefault: isDefault,
        ),
      );
    }
    if (models.isEmpty) throw const FormatException('The catalog is empty');
    if (defaults != 1) {
      throw FormatException(
        'Exactly one default model needed, found $defaults',
      );
    }
    return ModelCatalog(List.unmodifiable(models));
  }
}
