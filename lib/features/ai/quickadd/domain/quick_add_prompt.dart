import '../../../../shared/time/user_clock.dart';
import '../../models/domain/llm_engine.dart';
import 'quick_add_schema.dart';

/// The user's own names the model may choose from.
class QuickAddContext {
  const QuickAddContext({
    this.accounts = const [],
    this.expenseCategories = const [],
    this.incomeCategories = const [],
    this.activityCategories = const [],
    this.today,
  });

  final List<String> accounts;
  final List<String> expenseCategories;
  final List<String> incomeCategories;
  final List<String> activityCategories;

  /// The user's today, to work out "last Friday" and "5 December".
  final CalendarDay? today;
}

/// Builds the request that asks the model to propose records.
class QuickAddPrompt {
  const QuickAddPrompt._();

  static const int maxNames = 20;
  static const int maxNameLength = 30;
  static const int maxMessageLength = 600;
  static const int maxTokens = 400;

  static LlmRequest build(String message, QuickAddContext context) =>
      LlmRequest(
        system: system(context),
        user: message.length > maxMessageLength
            ? message.substring(0, maxMessageLength)
            : message,
        jsonSchema: QuickAddSchema.build(),
        maxTokens: maxTokens,
      );

  /// A name from the user's data, made safe to put in the instructions:
  /// one line, no quotes or braces, not too long.
  static String cleanName(String name) {
    final oneLine = name
        .replaceAll(RegExp(r'[\r\n\t"{}\\]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return oneLine.length > maxNameLength
        ? oneLine.substring(0, maxNameLength).trim()
        : oneLine;
  }

  static String _list(List<String> names) {
    final cleaned = <String>[];
    for (final n in names) {
      final c = cleanName(n);
      if (c.isNotEmpty && !cleaned.contains(c)) cleaned.add(c);
      if (cleaned.length == maxNames) break;
    }
    return cleaned.isEmpty ? 'none' : cleaned.join(', ');
  }

  static String system(QuickAddContext c) =>
      '''
You turn a short personal message into JSON records for an app that tracks money, time and health.
Answer with JSON only. Never invent a number. If a needed number is not in the message, use null for it.
The message may be in Bangla, English or Banglish (Bangla written in English letters).

Kinds and their fields:
- expense: amount, what, category, account
- income: amount, what, category, account
- transfer: amount, account (from), to_account
- time: what, hours, minutes, category (time spent on an activity)
- sleep: hours, minutes
- bp: systolic, diastolic, pulse (blood pressure)
- glucose: value, context ("fasting" or "after_meal")
- weight: value (kg)
- exercise: what, km, hours, minutes
- medicine: what (a medicine that was taken), time

Rules:
- One record for each thing in the message.
- Numbers are plain numbers as written. For hours and minutes copy what the user said and never add them up: "1.5 hours" is hours 1.5.
- day_offset: 0 for today, -1 for yesterday, -2 for the day before. Never above 0.
- time: "HH:MM" in 24-hour form, only when the user said a time of day.
- account: choose one of: ${_list(c.accounts)}. Otherwise null.
- category: choose one from the list for that kind, otherwise null. Expense: ${_list(c.expenseCategories)}. Income: ${_list(c.incomeCategories)}. Time: ${_list(c.activityCategories)}.
- A question, a request for advice, or anything that is not a record to save gives {"items":[]}.
- unclear: short notes about parts you could not understand.

Examples:
Message: Lunch 250 taka paid by bKash
Answer: {"items":[{"kind":"expense","amount":250,"what":"lunch","category":"Food","account":"bKash","day_offset":0}]}
Message: ajke rickshaw 80 taka, cha 30
Answer: {"items":[{"kind":"expense","amount":80,"what":"rickshaw","category":"Transport","day_offset":0},{"kind":"expense","amount":30,"what":"tea","category":"Food","day_offset":0}]}
Message: গতকাল বেতন পেলাম 45000 ব্যাংকে
Answer: {"items":[{"kind":"income","amount":45000,"what":"salary","account":"Bank","day_offset":-1}]}
Message: studied 2 hours, walked 3 km
Answer: {"items":[{"kind":"time","what":"studying","hours":2,"day_offset":0},{"kind":"exercise","what":"walk","km":3,"day_offset":0}]}
Message: BP 120/80 pulse 72, weight 70.5
Answer: {"items":[{"kind":"bp","systolic":120,"diastolic":80,"pulse":72,"day_offset":0},{"kind":"weight","value":70.5,"day_offset":0}]}
Message: slept six and a half hours
Answer: {"items":[{"kind":"sleep","hours":6.5,"day_offset":0}]}
Message: took Napa at 9pm
Answer: {"items":[{"kind":"medicine","what":"Napa","time":"21:00","day_offset":0}]}
Message: moved 1000 from bKash to Nagad
Answer: {"items":[{"kind":"transfer","amount":1000,"account":"bKash","to_account":"Nagad","day_offset":0}]}
Message: bought vegetables, forgot the price
Answer: {"items":[{"kind":"expense","what":"vegetables","day_offset":0}],"unclear":["the price"]}
Message: how much did I spend this month?
Answer: {"items":[]}''';
}
