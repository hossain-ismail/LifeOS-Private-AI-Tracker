import '../../../../shared/time/user_clock.dart';

/// The day a clause names, and the clause without those words. [day] counts
/// from today (-1 is yesterday); it is null when no date was found, or when
/// today is not known.
/// [week] marks "last week": a day for a payment, a span for hours worked.
typedef DatedClause = ({int? day, String rest, bool week});

/// Reads "3 days ago", "last Friday", "2 months ago" and "5 December".
///
/// This runs before the numbers are read: the "2" of "2 weeks ago" or the "5"
/// of "5 December" is neither a price nor part of one.
class DateWords {
  const DateWords(this.countWords, {required this.isUnit});

  /// "two", "তিন"... to their value.
  final Map<String, int> countWords;

  /// Whether a word after a number makes it an amount ("december 20 taka").
  final bool Function(String) isUnit;

  /// Older than this is more likely a slip than a date.
  static const int oldestDays = 3650;

  static const String _start = r'(?<![\p{L}\p{M}\d.])';
  static const String _end = r'(?![\p{L}\p{M}\d])';

  static final RegExp _dayBefore = _re(r'(?:the )?day before yesterday');

  static const Map<String, int> _months = {
    'january': 1,
    'jan': 1,
    'জানুয়ারি': 1,
    'জানুয়ারী': 1,
    'february': 2,
    'feb': 2,
    'ফেব্রুয়ারি': 2,
    'ফেব্রুয়ারী': 2,
    'march': 3,
    'mar': 3,
    'মার্চ': 3,
    'april': 4,
    'apr': 4,
    'এপ্রিল': 4,
    'may': 5,
    'মে': 5,
    'june': 6,
    'jun': 6,
    'জুন': 6,
    'july': 7,
    'jul': 7,
    'জুলাই': 7,
    'august': 8,
    'aug': 8,
    'আগস্ট': 8,
    'অগাস্ট': 8,
    'september': 9,
    'sept': 9,
    'sep': 9,
    'সেপ্টেম্বর': 9,
    'october': 10,
    'oct': 10,
    'অক্টোবর': 10,
    'november': 11,
    'nov': 11,
    'নভেম্বর': 11,
    'december': 12,
    'dec': 12,
    'ডিসেম্বর': 12,
  };

  static const Map<String, int> _weekdays = {
    'monday': 1,
    'সোমবার': 1,
    'sombar': 1,
    'tuesday': 2,
    'মঙ্গলবার': 2,
    'mongolbar': 2,
    'wednesday': 3,
    'বুধবার': 3,
    'budhbar': 3,
    'thursday': 4,
    'বৃহস্পতিবার': 4,
    'brihospotibar': 4,
    'brihoshpotibar': 4,
    'friday': 5,
    'শুক্রবার': 5,
    'shukrobar': 5,
    'saturday': 6,
    'শনিবার': 6,
    'shonibar': 6,
    'sunday': 7,
    'রবিবার': 7,
    'robibar': 7,
  };

  /// Longest first, so "sept" is not read as "sep".
  static String _any(Iterable<String> words) =>
      '(?:${(words.toList()..sort((a, b) => b.length - a.length)).join('|')})';

  static RegExp _re(String body) => RegExp('$_start$body$_end', unicode: true);

  static const String _last = '(?:last|past|গত|goto|gato|gotto)';

  static final RegExp _weekday = _re(
    '$_last\\s+(${_any(_weekdays.keys)})(?:ে)?',
  );

  /// "in the last week" and "গত সপ্তাহ ধরে" are a span, not a day.
  static final RegExp _lastWeek = _re(
    r'(?<!\b(?:the|for|over|in|past) )'
    r'(?:last week|(?:গত|goto|gato|gotto)\s+(?:সপ্তাহে|সপ্তাহ|soptahe|soptaho|shoptahe|shoptaho))'
    r'(?!\s+(?:ধরে|dhore))',
  );

  static final RegExp _dayMonth = _re(
    r'(\d{1,2})(?:st|nd|rd|th|ই|শে|লা|রা|ঠা)?\s*(?:of\s+)?'
    '(${_any(_months.keys)})(?:ের|ে|র)?'
    r'(?:\s+(20\d\d))?',
  );

  static final RegExp _monthDay = _re(
    '(${_any(_months.keys)})'
    r'\s+(\d{1,2})(?:st|nd|rd|th)?'
    r'(?:\s+(20\d\d))?',
  );

  DatedClause take(String clause, CalendarDay? today) {
    if (_dayBefore.hasMatch(clause)) {
      return (day: -2, rest: clause.replaceFirst(_dayBefore, ' '), week: false);
    }
    return _ago(clause, today) ??
        _named(clause, today) ??
        _written(clause, today) ??
        (day: null, rest: clause, week: false);
  }

  static String _without(String clause, Match m) =>
      clause.replaceRange(m.start, m.end, ' ');

  static int _between(CalendarDay from, CalendarDay to) =>
      to.wallStart.difference(from.wallStart).inDays;

  DatedClause? _ago(String clause, CalendarDay? today) {
    final m = _re(
      '(\\d+|an?|${_any(countWords.keys)})\\s*'
      r'(days?|din|দিনের|দিন|weeks?|সপ্তাহ|soptaho|shoptaho|hopta|'
      r'months?|মাস|mas|mash)\s+'
      r'(?:ago|back|before|আগেই|আগে|age)',
    ).firstMatch(clause);
    if (m == null) return null;
    final word = m[1]!;
    final count = word == 'a' || word == 'an'
        ? 1
        : countWords[word] ?? int.tryParse(word);
    if (count == null || count > oldestDays) return null;
    final unit = m[2]!;
    final rest = _without(clause, m);
    if (const {'month', 'months', 'মাস', 'mas', 'mash'}.contains(unit)) {
      if (today == null) return (day: null, rest: rest, week: false);
      // The same date that many months back, or that month's last day.
      final month = DateTime.utc(today.year, today.month - count);
      final last = DateTime.utc(month.year, month.month + 1, 0).day;
      final then = CalendarDay(
        month.year,
        month.month,
        today.day < last ? today.day : last,
      );
      final day = _between(today, then);
      return day < -oldestDays ? null : (day: day, rest: rest, week: false);
    }
    final weeks = const {
      'week',
      'weeks',
      'সপ্তাহ',
      'soptaho',
      'shoptaho',
      'hopta',
    }.contains(unit);
    final days = count * (weeks ? 7 : 1);
    return days > oldestDays ? null : (day: -days, rest: rest, week: false);
  }

  DatedClause? _named(String clause, CalendarDay? today) {
    final week = _lastWeek.firstMatch(clause);
    if (week != null)
      return (day: -7, rest: _without(clause, week), week: true);
    final m = _weekday.firstMatch(clause);
    if (m == null) return null;
    final rest = _without(clause, m);
    if (today == null) return (day: null, rest: rest, week: false);
    // "Last Friday" said on a Friday is a week ago, not today.
    final back = (today.weekday - _weekdays[m[1]]! + 7) % 7;
    return (day: -(back == 0 ? 7 : back), rest: rest, week: false);
  }

  DatedClause? _written(String clause, CalendarDay? today) {
    final dayFirst = _dayMonth.firstMatch(clause);
    final m = dayFirst ?? _monthDay.firstMatch(clause);
    if (m == null) return null;
    final day = int.parse(dayFirst != null ? m[1]! : m[2]!);
    final month = _months[dayFirst != null ? m[2]! : m[1]!]!;
    final after = clause.substring(m.end).trimLeft().split(RegExp(r'\s+'));
    // "December 20 taka" is money, "500 may be" is not a date.
    if (dayFirst == null && m[3] == null && isUnit(after.first)) return null;
    if (month == 5 && after.first == 'be') return null;

    var year = m[3] == null ? null : int.parse(m[3]!);
    var rest = _without(clause, m);
    // In "5 December 2000" with no other number, 2000 is what was paid.
    if (year != null && !rest.contains(RegExp(r'\d'))) {
      rest = '${_without(clause, m)} $year';
      year = null;
    }
    // A leap year stands in when today is not known.
    final real = DateTime.utc(year ?? today?.year ?? 2000, month, day);
    if (real.month != month) return null;
    if (today == null) return (day: null, rest: rest, week: false);
    var then = CalendarDay(year ?? today.year, month, day);
    // Without a year it is the last time that date came round.
    if (year == null && then.compareTo(today) > 0) {
      then = CalendarDay(today.year - 1, month, day);
    }
    final offset = _between(today, then);
    if (offset > 0 || offset < -oldestDays) return null;
    return (day: offset, rest: rest, week: false);
  }
}
