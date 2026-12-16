import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/guardrails/domain/chat_language.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';

import 'guardrail_fixture.dart';

GuardrailStop stopOf(GuardrailOutcome o) => o as GuardrailStop;

void main() {
  final p = buildPipeline();

  test('a normal entry continues with the cleaned text', () {
    final r = p.run('আজ রিকশায় ৮০ টাকা') as GuardrailContinue;
    expect(r.text, 'আজ রিকশায় 80 টাকা');
    expect(r.language, ChatLanguage.bangla);
    expect(r.greetingReply, isNull);
  });

  test('capital letters of the user text are kept', () {
    final r = p.run('Read Rich Dad Poor Dad for 1 hour') as GuardrailContinue;
    expect(r.text, 'Read Rich Dad Poor Dad for 1 hour');
  });

  test('a pure greeting is answered with help and the topic buttons', () {
    final r = stopOf(p.run('Assalamu Alaikum'));
    expect(r.kind, GuardrailKind.greeting);
    expect(r.reply, startsWith('Wa Alaikumus Salam\n'));
    expect(r.reply, contains('How can I help'));
    expect(r.showTopics, isTrue);
  });

  test('the greeting reply follows the language', () {
    final r = stopOf(p.run('হ্যালো'));
    expect(
      r.reply,
      'হ্যালো! 👋\nআজ খরচ, সময় না স্বাস্থ্য — কোনটায় সাহায্য করব?',
    );
  });

  test('greeting plus a task continues and carries the greeting reply', () {
    final r = p.run('নমস্কার, আজ বাজার ৫০০ টাকা') as GuardrailContinue;
    expect(r.greetingReply, 'নমস্কার 🙏');
    expect(r.text, 'আজ বাজার 500 টাকা');
  });

  test('rude words get the kind message and hide the original text', () {
    final r = stopOf(p.run('fuck this'));
    expect(r.kind, GuardrailKind.slang);
    expect(r.hideOriginalText, isTrue);
    expect(r.reply, contains('keep our words kind'));
    expect(r.reply.toLowerCase(), isNot(contains('fuck')));
    expect(r.showTopics, isFalse);
  });

  test('only rude words hide the original text', () {
    expect(stopOf(p.run('hello')).hideOriginalText, isFalse);
    expect(stopOf(p.run('tell me a joke')).hideOriginalText, isFalse);
  });

  test('an emergency shows the number and beats rude words', () {
    final r = stopOf(p.run('fuck I have chest pain'));
    expect(r.kind, GuardrailKind.emergency);
    expect(r.reply, contains('999'));
    expect(r.reply, isNot(contains('{number}')));
  });

  test('a crisis has its own gentle message', () {
    final r = stopOf(p.run('আমি মরে যেতে চাই'));
    expect(r.kind, GuardrailKind.crisis);
    expect(r.reply, contains('999'));
    expect(r.reply, contains('একা নন'));
  });

  test('an emergency hidden behind a greeting is still caught', () {
    expect(stopOf(p.run('hello chest pain')).kind, GuardrailKind.emergency);
  });

  test('medical advice is refused; the record offer is in the reply', () {
    final r = stopOf(p.run('২টা Napa খাব?'));
    expect(r.kind, GuardrailKind.advice);
    expect(r.reply, contains('ডাক্তার'));
  });

  test('investment advice has its own refusal', () {
    final r = stopOf(p.run('should I invest in bitcoin'));
    expect(r.kind, GuardrailKind.financeAdvice);
    expect(r.reply, contains("can't give investment advice"));
  });

  test('off-topic says I do not know and offers the three topics', () {
    final r = stopOf(p.run('Tell me a joke'));
    expect(r.kind, GuardrailKind.offTopic);
    expect(r.reply, startsWith("Sorry, I don't know that"));
    expect(r.showTopics, isTrue);
  });

  test('greeting then off-topic: both parts are in the reply', () {
    final r = stopOf(p.run('hello, tell me a joke'));
    expect(r.kind, GuardrailKind.offTopic);
    expect(r.reply, startsWith('Hello! 👋\nSorry'));
  });

  test('recent languages keep a lone word in the same language', () {
    final r = stopOf(
      p.run('joke', recent: [ChatLanguage.bangla, ChatLanguage.bangla]),
    );
    expect(r.language, ChatLanguage.bangla);
    expect(r.reply, startsWith('দুঃখিত'));
  });

  test('topic buttons come from the reply files', () {
    final bn = p.topic(Topic.money, ChatLanguage.bangla);
    expect(bn.label, 'খরচ ও আয়');
    expect(bn.example, contains('খাবারে'));
    final en = p.topic(Topic.health, ChatLanguage.english);
    expect(en.label, 'Health');
    expect(en.example, contains('sleep'));
    expect(p.topic(Topic.time, ChatLanguage.banglish).label, 'সময়');
  });
}
