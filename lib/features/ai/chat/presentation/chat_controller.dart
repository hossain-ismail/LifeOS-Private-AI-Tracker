import 'package:get/get.dart';

import '../../../../app/translations/strings.dart';
import '../../ask/domain/ask_query.dart';
import '../../ask/presentation/ask_answer.dart';
import '../../ask/presentation/ask_service.dart';
import '../../guardrails/domain/guardrail_pipeline.dart';
import '../../guardrails/domain/chat_language.dart';
import '../../quickadd/domain/quick_add_prompt.dart';
import '../../quickadd/domain/quick_add_service.dart';
import '../../quickadd/domain/quick_lexicon.dart';

/// One bubble of the conversation.
class ChatMessage {
  const ChatMessage({
    required this.text,
    this.fromUser = false,
    this.lines = const [],
    this.addText,
    this.showExamples = false,
  });

  const ChatMessage.user(this.text)
    : fromUser = true,
      lines = const [],
      addText = null,
      showExamples = false;

  final String text;
  final bool fromUser;

  /// Lines under the sentence (the rows of a list or a breakdown).
  final List<String> lines;

  /// The message is a record to save: its cards are shown under this bubble.
  final String? addText;

  /// Offer the example questions under this bubble.
  final bool showExamples;
}

/// The conversation. A message that is a record is read into cards in the
/// chat; saving stays behind each card's Save button. Forgotten when the screen closes.
class ChatController extends GetxController {
  ChatController({
    required this.pipeline,
    required QuickLexicon lexicon,
    this.ask,
    this.startAdd,
  }) : _entries = QuickAddService(lexicon: lexicon);

  final GuardrailPipeline pipeline;

  /// Null: questions cannot be answered.
  final AskService? ask;

  /// Reads a message as records for the user to check and save. Saving never
  /// happens here: the cards have their own Save buttons.
  final void Function(String message)? startAdd;

  /// Rules only (no model): just to notice that a message is a record.
  final QuickAddService _entries;

  final RxList<ChatMessage> messages = <ChatMessage>[].obs;
  final RxBool busy = false.obs;

  final List<ChatLanguage> _recent = [];
  AskQuery? _previous;

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || busy.value) return;
    busy.value = true;
    messages.add(ChatMessage.user(message));
    try {
      messages.add(await _reply(message));
    } catch (_) {
      messages.add(ChatMessage(text: Strings.chatFailed.text));
    } finally {
      busy.value = false;
    }
  }

  Future<ChatMessage> _reply(String message) async {
    final guard = pipeline.run(message, recent: _recent);
    _recent.insert(0, guard.language);
    if (_recent.length > 3) _recent.removeLast();

    if (guard is GuardrailStop) {
      // Outside money, time and health, the user's documents may still know.
      if (guard.kind == GuardrailKind.offTopic) {
        final found = await ask?.searchDocuments?.call(message) ?? const [];
        if (found.isNotEmpty) {
          final a = AskAnswerFormatter.documents(found);
          return ChatMessage(text: a.text, lines: a.lines);
        }
      }
      // "and last month?" alone looks off topic but follows the question, and
      // "ডিমের দাম" is about something the user bought.
      if (guard.kind == GuardrailKind.offTopic) {
        final reply = await ask?.answer(message, previous: _previous);
        if (reply != null &&
            (_previous != null ||
                reply.query.item != null ||
                (ask?.isAdvice(message) ?? false))) {
          return _answered(reply);
        }
      }
      return ChatMessage(text: guard.reply, showExamples: guard.showTopics);
    }
    guard as GuardrailContinue;

    final question =
        message.contains('?') ||
        message.contains('？') ||
        (ask?.isAdvice(guard.text) ?? false);
    final entry = question
        ? null
        : await _entries.understand(guard.text, const QuickAddContext());
    // A complete record ("lunch 250") is offered to Add before anything else.
    if (entry != null && entry.items.isNotEmpty) return _offerAdd(message);

    final reply = await ask?.answer(guard.text, previous: _previous);
    if (reply != null) return _answered(reply);

    // An incomplete record ("lunch") is still a record.
    if (entry != null && entry.questions.isNotEmpty) return _offerAdd(message);

    final greeting = guard.greetingReply;
    if (greeting != null) {
      return ChatMessage(text: greeting, showExamples: true);
    }
    return ChatMessage(
      text: Strings.chatNotUnderstood.text,
      showExamples: true,
    );
  }

  ChatMessage _answered(AskReply reply) {
    _previous = reply.query;
    return ChatMessage(text: reply.answer.text, lines: reply.answer.lines);
  }

  ChatMessage _offerAdd(String message) {
    startAdd?.call(message);
    return ChatMessage(text: Strings.chatLooksAdd.text, addText: message);
  }
}
