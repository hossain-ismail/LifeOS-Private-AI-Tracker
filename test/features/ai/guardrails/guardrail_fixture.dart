import 'dart:io';

import 'package:lifeos/features/ai/guardrails/domain/guardrail_data.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';

/// Reads the real asset files from disk so tests check what ships.
GuardrailData loadGuardrailData() {
  final files = <String, String>{};
  for (final name in GuardrailData.requiredFiles) {
    final folder = name.startsWith('replies_')
        ? 'assets/i18n'
        : 'assets/guardrails';
    files[name] = File('$folder/$name').readAsStringSync();
  }
  return GuardrailData.parse(files);
}

GuardrailPipeline buildPipeline() => GuardrailPipeline(loadGuardrailData());
