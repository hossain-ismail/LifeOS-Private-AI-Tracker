import 'dart:convert';

import 'quick_add_item.dart';

/// The JSON shape the model is forced to answer in (llama.cpp turns this
/// into a grammar, so the answer is always valid JSON of this shape).
class QuickAddSchema {
  const QuickAddSchema._();

  static const int maxItems = 8;
  static const int minDayOffset = -30;

  static String build() {
    Map<String, Object?> number() => {
      'type': ['number', 'null'],
    };
    Map<String, Object?> integer() => {
      'type': ['integer', 'null'],
    };
    Map<String, Object?> text() => {
      'type': ['string', 'null'],
    };

    final item = {
      'type': 'object',
      'properties': {
        'kind': {
          'type': 'string',
          'enum': [for (final k in QuickAddKind.values) k.name],
        },
        'amount': number(),
        'what': text(),
        'category': text(),
        'account': text(),
        'to_account': text(),
        'hours': number(),
        'minutes': integer(),
        'systolic': integer(),
        'diastolic': integer(),
        'pulse': integer(),
        'value': number(),
        'km': number(),
        'context': text(),
        'day_offset': {
          'type': 'integer',
          'minimum': minDayOffset,
          'maximum': 0,
        },
        'time': text(),
      },
      'required': ['kind'],
    };
    return jsonEncode({
      'type': 'object',
      'properties': {
        'items': {'type': 'array', 'items': item, 'maxItems': maxItems},
        'unclear': {
          'type': 'array',
          'items': {'type': 'string'},
          'maxItems': 4,
        },
      },
      'required': ['items'],
    });
  }
}
