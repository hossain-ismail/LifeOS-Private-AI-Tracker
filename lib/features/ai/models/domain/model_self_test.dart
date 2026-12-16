import 'dart:convert';

import 'llm_engine.dart';

enum ModelTestOutcome {
  /// The model gave the right amount as valid JSON.
  passed,

  /// It answered, but not with the expected amount.
  wrongAnswer,

  /// The model could not run the test.
  failed,
}

class ModelTestResult {
  const ModelTestResult(this.outcome, this.elapsed);

  final ModelTestOutcome outcome;
  final Duration elapsed;
}

/// A small fixed question that shows a model really works on this phone and
/// how fast it is. It uses the same JSON-forced output the assistant will use.
class ModelSelfTest {
  const ModelSelfTest._();

  static const int expectedAmount = 250;

  static const String schema =
      '{"type":"object","properties":{"amount":{"type":"integer"}},'
      '"required":["amount"]}';

  static const LlmRequest request = LlmRequest(
    system: 'Read the message and answer only with JSON that has the amount.',
    user: 'Spent 250 on lunch',
    jsonSchema: schema,
    maxTokens: 24,
  );

  /// Judges the model's answer.
  static ModelTestOutcome judge(String answer) {
    try {
      final json = jsonDecode(answer);
      if (json is Map && json['amount'] == expectedAmount) {
        return ModelTestOutcome.passed;
      }
    } on FormatException {
      // Not JSON at all.
    }
    return ModelTestOutcome.wrongAnswer;
  }
}
