import 'package:flutter/services.dart';

import '../domain/guardrail_data.dart';

/// Reads the guardrail word lists and reply texts from the app's assets.
class GuardrailAssetLoader {
  const GuardrailAssetLoader({this.bundle});

  final AssetBundle? bundle;

  Future<GuardrailData> load() async {
    final source = bundle ?? rootBundle;
    final files = <String, String>{};
    for (final name in GuardrailData.requiredFiles) {
      final folder = name.startsWith('replies_')
          ? 'assets/i18n'
          : 'assets/guardrails';
      files[name] = await source.loadString('$folder/$name');
    }
    return GuardrailData.parse(files);
  }
}
