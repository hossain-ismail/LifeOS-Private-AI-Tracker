/// Turns spoken-style numbers into digits before anything else reads the text:
/// "atsho" and "আটশো" become 800, "দেড়" 1.5, "সাড়ে ৩" 3.5, "2 hajar" 2000.
///
/// Only clear patterns are converted. "at show" is not: an unclear amount is
/// asked about, never guessed.
class NumberWords {
  const NumberWords._();

  static const Map<String, int> _units = {
    'ek': 1,
    'এক': 1,
    'dui': 2,
    'দুই': 2,
    'দু': 2,
    'tin': 3,
    'তিন': 3,
    'char': 4,
    'চার': 4,
    'panch': 5,
    'pach': 5,
    'পাঁচ': 5,
    'choy': 6,
    'chhoy': 6,
    'ছয়': 6,
    'sat': 7,
    'সাত': 7,
    'aat': 8,
    'aath': 8,
    'at': 8,
    'আট': 8,
    'noy': 9,
    'নয়': 9,
    'dosh': 10,
    'দশ': 10,
  };

  static const Map<String, int> _multipliers = {
    'sho': 100,
    'shoto': 100,
    'শো': 100,
    'শ': 100,
    'শত': 100,
    'hajar': 1000,
    'হাজার': 1000,
    'lakh': 100000,
    'lac': 100000,
    'লাখ': 100000,
  };

  static final RegExp _number = RegExp(r'^\d+(\.\d+)?$');

  static bool _isNumber(String w) => _number.hasMatch(w);

  static String _show(num n) =>
      n == n.truncate() ? '${n.truncate()}' : n.toString();

  /// [text] must be lower case with Bangla digits already turned into 0-9.
  static String convert(String text) {
    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final out = <String>[];
    var i = 0;
    while (i < words.length) {
      final w = words[i];
      final next = i + 1 < words.length ? words[i + 1] : null;

      if (w == 'দেড়' || w == 'der') {
        out.add('1.5');
        i++;
        continue;
      }
      if (w == 'আড়াই' || w == 'arai') {
        out.add('2.5');
        i++;
        continue;
      }
      if ((w == 'সাড়ে' || w == 'sare') &&
          next != null &&
          _isNumber(next) &&
          !next.contains('.')) {
        out.add('$next.5');
        i += 2;
        continue;
      }
      // Attached: "atsho", "আটশো".
      final attached = _attached(w);
      if (attached != null) {
        out.add(_show(attached));
        i++;
        continue;
      }
      // "দুই হাজার", "tin sho", "5 hajar", "1.5 lakh".
      final mult = next == null ? null : _multipliers[next];
      if (mult != null) {
        final base = _units[w] ?? (_isNumber(w) ? double.parse(w) : null);
        if (base != null) {
          out.add(_show(base * mult));
          i += 2;
          continue;
        }
      }
      // "hajar" alone is a thousand.
      if (w == 'hajar' || w == 'হাজার') {
        out.add('1000');
        i++;
        continue;
      }
      out.add(w);
      i++;
    }

    // "2000 500" -> 2500: a thousands number followed by a smaller one.
    final merged = <String>[];
    for (final w in out) {
      if (merged.isNotEmpty && _isNumber(w) && _isNumber(merged.last)) {
        final prev = double.parse(merged.last);
        final cur = double.parse(w);
        if (prev >= 1000 &&
            prev % 1000 == 0 &&
            cur < 1000 &&
            cur == cur.truncate()) {
          merged[merged.length - 1] = _show(prev + cur);
          continue;
        }
      }
      merged.add(w);
    }
    return merged.join(' ');
  }

  static int? _attached(String w) {
    final keys = _units.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final u in keys) {
      if (w.startsWith(u) && w.length > u.length) {
        final m = _multipliers[w.substring(u.length)];
        if (m != null) return _units[u]! * m;
      }
    }
    return null;
  }
}
