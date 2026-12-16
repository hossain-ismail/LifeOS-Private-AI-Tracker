/// A request to the on-device language model.
class LlmRequest {
  const LlmRequest({
    required this.system,
    required this.user,
    this.jsonSchema,
    this.maxTokens = 256,
  });

  /// Fixed instructions written by us.
  final String system;

  /// The user's (already guard-checked) text.
  final String user;

  /// When set, the answer is forced to match this JSON schema.
  final String? jsonSchema;
  final int maxTokens;
}

/// Runs a downloaded model. The rest of the app only knows this interface,
/// so the engine package can be replaced without touching other code.
abstract class LlmEngine {
  bool get isLoaded;

  /// Loads the model file at [path]. Throws [LlmEngineException] on failure.
  Future<void> load(String path);

  /// Runs one request and returns the whole answer.
  Future<String> complete(LlmRequest request);

  /// Frees the memory the model uses.
  Future<void> unload();
}

class LlmEngineException implements Exception {
  const LlmEngineException(this.message);
  final String message;

  @override
  String toString() => 'LlmEngineException: $message';
}
