/// Why a typed duration was not accepted.
enum DurationError { empty, unclear, tooShort, tooLong }

class ParsedDuration {
  const ParsedDuration.ok(int this.minutes) : error = null;
  const ParsedDuration.fail(DurationError this.error) : minutes = null;

  final int? minutes;
  final DurationError? error;
  bool get isValid => minutes != null;
}

/// Reads the way people write a duration: "5h", "1.5h", "90 min", "2h30m",
/// "1:30", "৫ ঘণ্টা", "১ ঘণ্টা ৩০ মিনিট". A bare number is not accepted,
/// because "90" could be minutes or hours; guessing would log the wrong time.
/// Pure: no screen, no clock.
abstract class DurationParser {
  static const int minMinutes = 1;
  static const int maxMinutes = 24 * 60;

  static const _bengaliDigits = '০১২৩৪৫৬৭৮৯';

  /// [maxMinutes] is how long it may be: a day for a log line, more for a
  /// weekly goal.
  static ParsedDuration parse(String input, {int maxMinutes = maxMinutes}) {
    var text = _normalize(input);
    if (text.isEmpty) return const ParsedDuration.fail(DurationError.empty);

    int? minutes;
    // 1:30 means one hour thirty minutes.
    final clock = RegExp(r'^(\d{1,3}):([0-5]\d)$').firstMatch(text);
    if (clock != null) {
      minutes = int.parse(clock[1]!) * 60 + int.parse(clock[2]!);
    } else {
      minutes = _units(text);
    }
    if (minutes == null)
      return const ParsedDuration.fail(DurationError.unclear);
    if (minutes < minMinutes) {
      return const ParsedDuration.fail(DurationError.tooShort);
    }
    if (minutes > maxMinutes) {
      return const ParsedDuration.fail(DurationError.tooLong);
    }
    return ParsedDuration.ok(minutes);
  }

  /// Lower case, Bengali digits to 0-9, every spelling of hour and minute to
  /// "h" and "m", spaces dropped.
  static String _normalize(String input) {
    final out = StringBuffer();
    for (final rune in input.trim().toLowerCase().runes) {
      final bn = _bengaliDigits.indexOf(String.fromCharCode(rune));
      out.write(bn >= 0 ? '$bn' : String.fromCharCode(rune));
    }
    var text = out.toString();
    text = text
        .replaceAll(RegExp('ঘ[ণন]্টা|ঘ[ণন]্টায়|ঘণ্টা'), 'h')
        .replaceAll(RegExp('মিনিট|মি\\.'), 'm')
        .replaceAll(RegExp(r'hours?|hrs?'), 'h')
        .replaceAll(RegExp(r'minutes?|mins?'), 'm')
        .replaceAll(RegExp(r'\s+'), '');
    return text;
  }

  /// "<number>h", "<number>m" or both in that order, each at most once.
  /// Hours may have a fraction ("1.5h"); minutes are whole.
  static int? _units(String text) {
    final match = RegExp(r'^(?:(\d+(?:\.\d+)?|\.\d+)h)?(?:(\d+)m)?$')
        .firstMatch(text);
    if (match == null || (match[1] == null && match[2] == null)) return null;
    final hours = match[1];
    final mins = match[2];
    var total = 0;
    if (hours != null) {
      // Exact for the common cases: 1.5h = 90, 0.25h = 15.
      total += (double.parse(hours) * 60).round();
    }
    if (mins != null) total += int.parse(mins);
    return total;
  }
}
