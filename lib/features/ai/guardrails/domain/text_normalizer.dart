/// Cleans chat text so the rules can compare it reliably.
///
/// It never changes the meaning: it only removes invisible characters,
/// turns Bangla digits into 0-9, joins split Bangla letters (the "nukta"
/// forms), drops apostrophes and squeezes spaces. Case is kept; use
/// [lower] when comparing.
class TextNormalizer {
  const TextNormalizer._();

  static final RegExp _invisible = RegExp('[​‌‍⁠﻿]');
  static final RegExp _apostrophes = RegExp("['’‘`´]");
  static final RegExp _spaces = RegExp(r'\s+');
  static final RegExp _wordPart = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

  static String normalize(String input) {
    var s = input.replaceAll(_invisible, '');
    // One-code-point letters that can also be typed as letter + nukta.
    s = s
        .replaceAll('\u09DC', '\u09A1\u09BC') // ড়
        .replaceAll('\u09DD', '\u09A2\u09BC') // ঢ়
        .replaceAll('\u09DF', '\u09AF\u09BC'); // য়
    final out = StringBuffer();
    for (final unit in s.runes) {
      if (unit >= 0x09E6 && unit <= 0x09EF) {
        out.writeCharCode(0x30 + (unit - 0x09E6));
      } else {
        out.writeCharCode(unit);
      }
    }
    return out
        .toString()
        .replaceAll(_apostrophes, '')
        .replaceAll(_spaces, ' ')
        .trim();
  }

  /// Lower-case copy used for matching.
  static String lower(String normalized) => normalized.toLowerCase();

  /// Words (letters, marks, digits) with their positions in [text].
  static List<TextToken> tokens(String text) => [
    for (final m in _wordPart.allMatches(text))
      TextToken(m[0]!, m.start, m.end),
  ];

  /// Just the word strings of [text].
  static List<String> words(String text) => [
    for (final t in tokens(text)) t.text,
  ];
}

class TextToken {
  const TextToken(this.text, this.start, this.end);
  final String text;
  final int start;
  final int end;
}
