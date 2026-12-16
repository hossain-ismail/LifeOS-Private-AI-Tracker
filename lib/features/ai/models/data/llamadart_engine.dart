import 'dart:convert';

import 'package:llamadart/llamadart.dart';

import '../domain/llm_engine.dart';

/// Runs a downloaded GGUF model with llama.cpp (through the `llamadart`
/// package). Nothing else in the app knows about that package.
class LlamaDartEngine implements LlmEngine {
  LlamaEngine? _engine;

  /// Room for the instructions, the user's text and the answer.
  static const int contextSize = 2048;

  @override
  bool get isLoaded => _engine != null;

  @override
  Future<void> load(String path) async {
    await unload();
    try {
      _engine = await LlamaEngine.load(
        LlamaModel(ModelSource.path(path)),
        params: const ModelParams(contextSize: contextSize),
      );
    } on Object catch (e) {
      _engine = null;
      throw LlmEngineException('The model could not be loaded: $e');
    }
  }

  @override
  Future<String> complete(LlmRequest request) async {
    final engine = _engine;
    if (engine == null) {
      throw const LlmEngineException('No model is loaded.');
    }
    try {
      final schema = request.jsonSchema;
      return await engine
          .create(
            [
              LlamaChatMessage.fromText(
                role: LlamaChatRole.system,
                text: request.system,
              ),
              LlamaChatMessage.fromText(
                role: LlamaChatRole.user,
                text: request.user,
              ),
            ],
            params: GenerationParams(
              maxTokens: request.maxTokens,
              // Same input, same answer: entries must not change between runs.
              temp: 0,
            ),
            // Qwen3 would otherwise write a long "thinking" part first.
            enableThinking: false,
            responseFormat: schema == null
                ? null
                : {
                    'type': 'json_schema',
                    'json_schema': {
                      'name': 'answer',
                      'schema': jsonDecode(schema),
                    },
                  },
          )
          .text();
    } on Object catch (e) {
      throw LlmEngineException('The model could not answer: $e');
    }
  }

  @override
  Future<void> unload() async {
    final engine = _engine;
    _engine = null;
    if (engine != null) await engine.dispose();
  }
}
