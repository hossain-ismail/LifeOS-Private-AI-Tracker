import 'dart:convert';

import 'quick_add_item.dart';
import 'quick_add_schema.dart';

/// What was understood from the model's answer.
class QuickAddProposal {
  const QuickAddProposal({
    required this.items,
    required this.questions,
    required this.unclear,
    required this.dropped,
  });

  /// Records with everything they need, ready to become cards.
  final List<ProposedItem> items;

  /// Records the model found but that miss something (an amount, a name...).
  /// The user is asked; nothing is guessed.
  final List<IncompleteItem> questions;

  /// Parts of the message the model said it could not understand.
  final List<String> unclear;

  /// How many entries were thrown away because they made no sense.
  final int dropped;

  bool get isEmpty => items.isEmpty && questions.isEmpty;
}

class IncompleteItem {
  const IncompleteItem(this.item, this.missing);

  final ProposedItem item;
  final List<QuickAddField> missing;
}

class QuickAddParseException implements Exception {
  const QuickAddParseException(this.message);
  final String message;

  @override
  String toString() => 'QuickAddParseException: $message';
}

/// Turns the model's JSON text into a [QuickAddProposal], strictly.
///
/// The model only proposes. Anything that is not clearly valid is dropped or
/// turned into a question; it is never repaired by guessing. Numbers must be
/// numbers (a "250" in quotes is not accepted).
class QuickAddParser {
  const QuickAddParser._();

  static const int _maxMoney = 1000000000;

  static QuickAddProposal parse(String source) {
    Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException {
      throw const QuickAddParseException('The answer is not JSON.');
    }
    if (json is! Map) {
      throw const QuickAddParseException('The answer is not an object.');
    }
    final raw = json['items'];
    if (raw is! List) {
      throw const QuickAddParseException('The answer has no items list.');
    }

    final items = <ProposedItem>[];
    final questions = <IncompleteItem>[];
    var dropped = 0;
    for (final entry in raw.take(QuickAddSchema.maxItems)) {
      final item = entry is Map ? _item(entry) : null;
      if (item == null) {
        dropped++;
        continue;
      }
      final missing = item.missing;
      if (missing.isEmpty) {
        items.add(item);
      } else {
        questions.add(IncompleteItem(item, missing));
      }
    }

    final unclear = <String>[];
    final rawUnclear = json['unclear'];
    if (rawUnclear is List) {
      for (final u in rawUnclear) {
        if (u is String && u.trim().isNotEmpty) unclear.add(u.trim());
      }
    }
    return QuickAddProposal(
      items: List.unmodifiable(items),
      questions: List.unmodifiable(questions),
      unclear: List.unmodifiable(unclear),
      dropped: dropped,
    );
  }

  static ProposedItem? _item(Map<dynamic, dynamic> m) {
    final kindName = m['kind'];
    QuickAddKind? kind;
    for (final k in QuickAddKind.values) {
      if (k.name == kindName) kind = k;
    }
    if (kind == null) return null;

    // A day that is given but not a whole number is not "today": drop it,
    // so a record is never saved on the wrong day.
    if (_bad(m['day_offset'], _int(m['day_offset']))) return null;
    final dayOffset = _int(m['day_offset']) ?? 0;
    if (dayOffset > 0 || dayOffset < QuickAddSchema.minDayOffset) return null;

    final amount = _positive(m['amount'], max: _maxMoney.toDouble());
    // The model reports the hours and minutes the user said; Dart adds them
    // up, so the model never does arithmetic.
    final hours = _positive(m['hours'], max: 24);
    final minutesPart = _wholePositive(m['minutes'], max: 1440);
    int? minutes;
    if (hours != null || minutesPart != null) {
      minutes = ((hours ?? 0) * 60).round() + (minutesPart ?? 0);
      if (minutes <= 0 || minutes > 1440) return null;
    }
    final value = _positive(m['value'], max: 100000);
    final km = _positive(m['km'], max: 1000);
    // A number that is present but impossible (negative, zero, too big) is
    // not the same as a missing one: the whole entry is dropped.
    if (_bad(m['amount'], amount) ||
        _bad(m['hours'], hours) ||
        _bad(m['minutes'], minutesPart) ||
        _bad(m['value'], value) ||
        _bad(m['km'], km)) {
      return null;
    }
    final systolic = _wholePositive(m['systolic'], max: 400);
    final diastolic = _wholePositive(m['diastolic'], max: 300);
    final pulse = _wholePositive(m['pulse'], max: 300);
    if (_bad(m['systolic'], systolic) ||
        _bad(m['diastolic'], diastolic) ||
        _bad(m['pulse'], pulse)) {
      return null;
    }

    return ProposedItem(
      kind: kind,
      amount: amount,
      what: _text(m['what']),
      category: _text(m['category']),
      account: _text(m['account']),
      toAccount: _text(m['to_account']),
      minutes: minutes,
      systolic: systolic,
      diastolic: diastolic,
      pulse: pulse,
      value: value,
      km: km,
      context: _text(m['context']),
      dayOffset: dayOffset,
      timeOfDay: _clock(m['time']),
    );
  }

  /// True when a value was given but could not be used.
  static bool _bad(Object? raw, Object? parsed) =>
      raw != null && parsed == null;

  static String? _text(Object? v) {
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  static int? _int(Object? v) {
    if (v is int) return v;
    if (v is double && v == v.truncateToDouble() && v.isFinite) {
      return v.toInt();
    }
    return null;
  }

  static double? _positive(Object? v, {required double max}) {
    if (v is! num || !v.isFinite) return null;
    final d = v.toDouble();
    return d > 0 && d <= max ? d : null;
  }

  static int? _wholePositive(Object? v, {required int max}) {
    final n = _int(v);
    return n != null && n > 0 && n <= max ? n : null;
  }

  static final RegExp _hhmm = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$');

  /// "9:05" and "21:00" are accepted and written as "HH:MM"; anything else
  /// is ignored (the user is not asked to retype a time that was not clear).
  static String? _clock(Object? v) {
    if (v is! String) return null;
    final m = _hhmm.firstMatch(v.trim());
    if (m == null) return null;
    return '${m[1]!.padLeft(2, '0')}:${m[2]}';
  }
}
