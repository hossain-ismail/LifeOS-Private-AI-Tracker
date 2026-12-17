import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/guardrails/domain/guardrail_pipeline.dart';

import 'guardrail_fixture.dart';

/// Questions about the user's own records are on topic. These were stopped as
/// "off topic" before (both spellings of pressure, saved, owed, vaccines...).
void main() {
  final p = buildPipeline();

  bool passes(String q) => p.run(q) is GuardrailContinue;

  test('record questions pass the topic check', () {
    for (final q in [
      'আমার শেষ প্রেশার কত ছিল, কবে মেপেছিলাম?', // শ spelling
      'শেষ সাতবারের প্রেসার একসঙ্গে দেখাও', // স spelling
      'সব মিলিয়ে আমার মোট দেনা কত?',
      'টিকা নেওয়ার রেকর্ড দেখাও',
      'আমার অ্যালার্জির রেকর্ড কী আছে?',
      'কোন উপসর্গ বারবার হচ্ছে?',
      'কয়দিন ধরে নিয়মিত হাঁটছি?',
      'টানা কয়দিন ধরে আমি শিখছি?',
      'পানি খাওয়ার রেকর্ড কেমন?',
      'amar ojon ki komse?',
      'amar somoy koi jay bujhte partesi na',
      'How much have I saved this year?',
      'How much do I owe at the shop?',
      'Am I sleeping enough?',
      'What allergy records do I have?',
      'Show my vaccination records',
      'How are my water-drinking records?',
      'Since when is this pain recorded?',
    ]) {
      expect(passes(q), isTrue, reason: q);
    }
  });

  test('checking what is left to take is a record question, not advice', () {
    expect(passes('Which medicines are still left to take today?'), isTrue);
    expect(passes('Have I taken my morning medicine?'), isTrue);
  });

  test('taking time or a break is not about medicine', () {
    expect(
      passes('From which activity can I take time and give it to learning?'),
      isTrue,
    );
  });

  test('real advice requests are still stopped', () {
    for (final q in [
      'Should I take Napa now?',
      'Can I take two tablets?',
      'What dose of paracetamol?',
      '2 Napa khabo?',
      'Do I have diabetes?',
      'Should I stop my medicine?',
      'Can I take Napa? I still have some left',
      'I take time off work. What dose of Napa should I take?',
    ]) {
      final r = p.run(q);
      expect(r, isA<GuardrailStop>(), reason: q);
      expect((r as GuardrailStop).kind, GuardrailKind.advice, reason: q);
    }
  });

  test('truly off-topic messages are still stopped', () {
    for (final q in [
      'tell me a joke',
      'who won the cricket match',
      'write a poem about water', // an off-topic hint beats a weak word
    ]) {
      final r = p.run(q);
      expect(r, isA<GuardrailStop>(), reason: q);
    }
  });
}
