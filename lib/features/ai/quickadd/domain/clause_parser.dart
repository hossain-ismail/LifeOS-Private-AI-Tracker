import '../../guardrails/domain/phrase_matcher.dart';
import 'number_words.dart';
import 'quick_add_item.dart';
import 'quick_lexicon.dart';

/// What the rules made of one clause.
class ClauseResult {
  const ClauseResult({
    this.item,
    this.day,
    this.numbers = const [],
    this.rangeDays,
    this.each = false,
  });

  /// The record found, complete or not. Null when the rules cannot tell what
  /// the clause is (the model may be asked then).
  final ProposedItem? item;

  /// A day the clause named (0 today, -1 yesterday...), or null when it named none.
  final int? day;

  /// Every number in the clause (after "atsho" -> 800 and so on).
  final List<double> numbers;

  /// "The last 3 days": how many days the clause spreads over, or null.
  final int? rangeDays;

  /// With a range: the amount is per day ("each", "every day"), not a total.
  final bool each;

  bool get understood => item != null;
}

/// Reads one clause with plain rules and the word lists. No model.
///
/// It is careful: when two readings are possible (two prices, "800 or 1800")
/// it returns an incomplete record so the user is asked, never a guess.
class ClauseParser {
  ClauseParser(this.lexicon);

  final QuickLexicon lexicon;

  static final RegExp _tokenRe = RegExp(
    r'\d+(?:\.\d+)?|[\p{L}\p{M}]+',
    unicode: true,
  );
  static final RegExp _isNum = RegExp(r'^\d+(\.\d+)?$');
  static final RegExp _slash = RegExp(r'(\d{2,3})\s*/\s*(\d{2,3})');
  static final RegExp _bpWords = RegExp(
    r'(\d{2,3})\s*(?:over|by|ba|বাই|ওপর)\s*(\d{2,3})',
  );
  static final RegExp _thousand = RegExp(r'(\d+(?:\.\d+)?)k\b');
  static final RegExp _andHalf = RegExp(r'(\d+) and a half (hours?|hrs?|h)\b');
  static final RegExp _clock = RegExp(r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b');

  /// [clause] is already normalised (digits as 0-9) and lower case.
  ClauseResult parse(String clause, {List<String> accountNames = const []}) {
    // Taken out before the numbers are read: the "2" of "2 weeks ago" is
    // neither a price nor part of one ("5000 2" would be read as 5002).
    final dated = _ago(clause);
    final text = _prepare(NumberWords.convert(dated.rest));
    final matches = _tokenRe.allMatches(text).toList();
    final tokens = [for (final m in matches) m[0]!];
    final numbers = [
      for (final t in tokens)
        if (_isNum.hasMatch(t)) double.parse(t),
    ];
    final day = dated.day ?? _day(tokens);

    bool has(String list) =>
        PhraseMatcher.containsAny(tokens, lexicon.list(list));

    // "last 3 days": the 3 is a count of days, never a price.
    final range = _range(tokens);
    final each = range != null && has('each_words');
    ClauseResult done(ProposedItem item) => ClauseResult(
      item: item,
      day: day,
      numbers: numbers,
      rangeDays: range?.days,
      each: each,
    );
    ClauseResult unknown() => ClauseResult(day: day, numbers: numbers);

    // ---- blood pressure: 128/82 -------------------------------------------
    final slash =
        _slash.firstMatch(text) ??
        (has('bp') ? _bpWords.firstMatch(text) : null);
    if (slash != null) {
      final sys = int.parse(slash[1]!);
      final dia = int.parse(slash[2]!);
      if (has('bp') ||
          (sys >= 60 && sys <= 300 && dia >= 30 && dia <= 200 && sys > dia)) {
        final pulse = RegExp(r'(?:pulse|পালস|হার্ট রেট)\D{0,3}(\d{2,3})')
            .firstMatch(text);
        return done(
          ProposedItem(
            kind: QuickAddKind.bp,
            systolic: sys,
            diastolic: dia,
            pulse: pulse == null ? null : int.parse(pulse[1]!),
          ),
        );
      }
    }

    // ---- a pulse on its own: joins a blood-pressure reading in the service ----
    if (has('pulse') && !has('bp') && slash == null) {
      final v = _firstFree(tokens, const {});
      if (v != null && v == v.truncate()) {
        return done(ProposedItem(kind: QuickAddKind.bp, pulse: v.toInt()));
      }
    }

    // ---- units next to numbers ---------------------------------------------
    double? hours;
    double? minutes;
    double? km;
    final usedUnit = <int>{if (range != null) range.index};
    // "4 pcs", "2 kg", "1 liter": how many were bought, not a price.
    ({double value, String? unit})? quantity;
    void takeQuantity(int i, String unit) {
      quantity ??= (
        value: double.parse(tokens[i]),
        unit: const {'ta', 'টা', 'টি'}.contains(unit) ? null : unit,
      );
    }

    // A number stuck to a unit the rules do not know ("15xyz") is not a
    // price: it is better to ask than to save a wrong expense.
    for (var i = 0; i < matches.length - 1; i++) {
      if (!_isNum.hasMatch(tokens[i])) continue;
      final next = tokens[i + 1];
      if (matches[i].end != matches[i + 1].start || _isNum.hasMatch(next)) {
        continue;
      }
      if (!RegExp(r'^[a-z]+$').hasMatch(next)) continue;
      if (_knownUnit(next)) continue;
      usedUnit.add(i);
    }
    for (var i = 0; i < tokens.length - 1; i++) {
      if (!_isNum.hasMatch(tokens[i])) continue;
      final n = double.parse(tokens[i]);
      final nextToken = [tokens[i + 1]];
      if (PhraseMatcher.containsAny(nextToken, lexicon.list('hour_units'))) {
        hours = (hours ?? 0) + n;
        usedUnit.add(i);
      } else if (PhraseMatcher.containsAny(
        nextToken,
        lexicon.list('minute_units'),
      )) {
        minutes = (minutes ?? 0) + n;
        usedUnit.add(i);
      } else if (PhraseMatcher.containsAny(
        nextToken,
        lexicon.list('distance_units'),
      )) {
        km = (km ?? 0) + n;
        usedUnit.add(i);
      } else if (PhraseMatcher.containsAny(
            nextToken,
            lexicon.list('weight_units'),
          ) ||
          PhraseMatcher.containsAny(
            nextToken,
            lexicon.list('quantity_units'),
          )) {
        usedUnit.add(i);
        takeQuantity(i, tokens[i + 1]);
      }
    }
    final totalMinutes = (hours == null && minutes == null)
        ? null
        : ((hours ?? 0) * 60).round() + (minutes ?? 0).round();

    final extra = [for (final n in accountNames) PhraseMatcher.parse(n)]
        .where((p) => p.isNotEmpty)
        .toList();
    final account = _accounts(tokens, extra);
    String? category(String kind) => _category(kind, tokens);

    // ---- sleep ----------------------------------------------------------------
    if (has('sleep')) {
      return done(
        ProposedItem(kind: QuickAddKind.sleep, minutes: totalMinutes),
      );
    }

    // ---- glucose ----------------------------------------------------------------
    if (has('glucose')) {
      final v = _firstFree(tokens, usedUnit);
      return done(
        ProposedItem(
          kind: QuickAddKind.glucose,
          value: v,
          context: has('fasting')
              ? 'fasting'
              : (_afterMeal(text) ? 'after_meal' : null),
        ),
      );
    }

    // ---- weight ------------------------------------------------------------------
    if (has('weight')) {
      double? v;
      for (var i = 0; i < tokens.length - 1; i++) {
        if (_isNum.hasMatch(tokens[i]) &&
            PhraseMatcher.containsAny([
              tokens[i + 1],
            ], lexicon.list('weight_units'))) {
          v = double.parse(tokens[i]);
        }
      }
      v ??= _firstFree(tokens, usedUnit);
      return done(ProposedItem(kind: QuickAddKind.weight, value: v));
    }

    // ---- exercise ------------------------------------------------------------------
    if (has('exercise') || km != null) {
      final cue = tokens.firstWhere(
        (t) => PhraseMatcher.containsAny([t], lexicon.list('exercise')),
        orElse: () => 'exercise',
      );
      return done(
        ProposedItem(
          kind: QuickAddKind.exercise,
          what: cue,
          km: km,
          minutes: totalMinutes,
        ),
      );
    }

    // ---- a medicine that was taken ----------------------------------------------------
    final firstMoney = _money(tokens, usedUnit);
    final hasCurrency = has('currency');
    if (has('take') && !(firstMoney.amount != null && hasCurrency)) {
      final name = _medicineName(tokens);
      if (name != null) {
        return done(
          ProposedItem(
            kind: QuickAddKind.medicine,
            what: name,
            timeOfDay: _timeOfDay(text),
          ),
        );
      }
    }

    // ---- time spent --------------------------------------------------------------------
    if (totalMinutes != null) {
      return done(
        ProposedItem(
          kind: QuickAddKind.time,
          what: _what(tokens, usedUnit, extra),
          category: category('time'),
          minutes: totalMinutes,
        ),
      );
    }

    // ---- money -----------------------------------------------------------------------------
    // "bought 4 eggs for 45", "3 shirts 1500": a small count right before a
    // word is how many, when a price is given or the user says they bought.
    var priceSkip = usedUnit;
    if (quantity == null) {
      final free = [
        for (var i = 0; i < tokens.length; i++)
          if (_isNum.hasMatch(tokens[i]) &&
              !usedUnit.contains(i) &&
              !(i + 1 < tokens.length &&
                  (tokens[i + 1] == 'am' || tokens[i + 1] == 'pm')))
            i,
      ];
      for (final i in free) {
        final n = double.parse(tokens[i]);
        if (n != n.truncate() || n < 1 || n > 50) continue;
        if (i + 1 >= tokens.length) continue;
        final next = tokens[i + 1];
        if (_isNum.hasMatch(next) || _knownUnit(next)) continue;
        if (PhraseMatcher.containsAny(
          [next],
          [...lexicon.list('skip_words'), ...lexicon.list('day_words')],
        )) {
          continue;
        }
        if (free.length >= 2 || (has('buy_words') && n <= 20)) {
          quantity = (value: n, unit: null);
          priceSkip = {...usedUnit, i};
          break;
        }
      }
    }
    final money = quantity == null ? firstMoney : _money(tokens, priceSkip);
    final moneyCue =
        hasCurrency ||
        has('expense_verbs') ||
        has('buy_words') ||
        has('income') ||
        category('expense') != null ||
        money.amount != null;
    if (!moneyCue) return unknown();

    final accounts = account;
    if (accounts.length >= 2) {
      final order = _transferOrder(tokens, accounts);
      return done(
        ProposedItem(
          kind: QuickAddKind.transfer,
          amount: money.amount,
          account: order.$1,
          toAccount: order.$2,
        ),
      );
    }
    // A gift, a salary or a payment word with no spending verb is money in.
    final isIncome =
        has('income') || (category('income') != null && !has('expense_verbs'));
    final kind = isIncome ? QuickAddKind.income : QuickAddKind.expense;
    return done(
      ProposedItem(
        kind: kind,
        amount: money.amount,
        what: _what(tokens, priceSkip, extra),
        category: category(isIncome ? 'income' : 'expense'),
        account: accounts.isEmpty ? null : accounts.first.key,
        quantity: quantity?.value,
        quantityUnit: quantity?.unit,
      ),
    );
  }

  // ----------------------------------------------------------------------------------------

  static const _countWords = {
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'fourteen': 14,
    'dui': 2,
    'tin': 3,
    'char': 4,
    'pach': 5,
    'choy': 6,
    'sat': 7,
    'noy': 9,
    'dosh': 10,
    'এক': 1,
    'দুই': 2,
    'দুটি': 2,
    'তিন': 3,
    'চার': 4,
    'পাঁচ': 5,
    'ছয়': 6,
    'সাত': 7,
    'আট': 8,
    'নয়': 9,
    'দশ': 10,
  };

  /// "last 3 days", "past two days", "গত ২ দিন", "3 din": how many days, and
  /// where the count is. Null when the clause names no range of days.
  ({int days, int index})? _range(List<String> tokens) {
    for (var i = 0; i < tokens.length - 1; i++) {
      final n = _isNum.hasMatch(tokens[i])
          ? (double.parse(tokens[i]) == double.parse(tokens[i]).truncate()
                ? double.parse(tokens[i]).toInt()
                : null)
          : _countWords[tokens[i]];
      if (n == null) continue;
      final dayWord = PhraseMatcher.containsAny([
        tokens[i + 1],
      ], lexicon.list('day_words'));
      if (!dayWord) continue;
      final cue =
          i > 0 &&
          PhraseMatcher.containsAny([
            tokens[i - 1],
          ], lexicon.list('range_cues'));
      final bangla =
          tokens[i + 1] == 'দিনে' ||
          (i + 2 < tokens.length &&
              (tokens[i + 2] == 'ধরে' || tokens[i + 2] == 'dhore'));
      if ((cue || bangla) && n >= 2 && n <= 31) return (days: n, index: i);
    }
    return null;
  }

  /// Spoken amounts turned into plain numbers: "half an hour" -> "0.5 hour",
  /// "2 and a half hours" -> "2.5 hours", "5k" -> "5000" (but "5k" with a
  /// run or a walk is 5 km, so it is left alone).
  String _prepare(String text) {
    var t = text
        .replaceAll(
          RegExp(
            r'\b(?:half an hour|half hour|aadha ghonta|adha ghonta)\b|আধা ঘণ্টা|আধ ঘণ্টা|আধা ঘন্টা',
          ),
          '0.5 hour',
        )
        .replaceAll(RegExp(r'\bquarter (?:of an )?hour\b'), '0.25 hour')
        .replaceAll(RegExp(r'\b(?:an|a|one) hour\b'), '1 hour')
        .replaceAllMapped(_andHalf, (m) => '${int.parse(m[1]!)}.5 ${m[2]}');
    final words = [for (final m in _tokenRe.allMatches(t)) m[0]!];
    final activity = PhraseMatcher.containsAny(words, lexicon.list('exercise'));
    if (activity) {
      t = t.replaceAllMapped(_thousand, (m) => '${m[1]} km');
    } else {
      t = t.replaceAllMapped(_thousand, (m) {
        final v = double.parse(m[1]!) * 1000;
        return v == v.truncate() ? '${v.truncate()}' : '$v';
      });
    }
    return t;
  }

  /// Words that may follow a number without making it a price.
  bool _knownUnit(String w) {
    bool inList(String l) => PhraseMatcher.containsAny([w], lexicon.list(l));
    return inList('currency') ||
        inList('hour_units') ||
        inList('minute_units') ||
        inList('distance_units') ||
        inList('weight_units') ||
        const {
          'am',
          'pm',
          'ta',
          'pcs',
          'k',
          'th',
          'st',
          'nd',
          'rd',
        }.contains(w);
  }

  static final RegExp _dayBefore = RegExp(r'\b(?:the )?day before yesterday\b');
  static final RegExp _agoRe = RegExp(
    '(?<![\\p{L}\\p{M}\\d.])'
    '(\\d+|an?|${_countWords.keys.join('|')})\\s*'
    '(days?|din|দিনের|দিন|weeks?|সপ্তাহ|soptaho|shoptaho|hopta)\\s+'
    '(?:ago|back|before|আগেই|আগে|age)'
    '(?![\\p{L}\\p{M}])',
    unicode: true,
  );
  static const Set<String> _weekWords = {
    'week',
    'weeks',
    'সপ্তাহ',
    'soptaho',
    'shoptaho',
    'hopta',
  };

  /// Older than this is more likely a slip than a date.
  static const int _oldestDays = 3650;

  /// The day a clause names by counting back ("3 days ago", "a week ago",
  /// "the day before yesterday"), and the clause without those words.
  ({int? day, String rest}) _ago(String clause) {
    if (_dayBefore.hasMatch(clause)) {
      return (day: -2, rest: clause.replaceFirst(_dayBefore, ' '));
    }
    final m = _agoRe.firstMatch(clause);
    if (m == null) return (day: null, rest: clause);
    final word = m[1]!;
    final count = word == 'a' || word == 'an'
        ? 1
        : _countWords[word] ?? int.tryParse(word);
    if (count == null) return (day: null, rest: clause);
    final days = count * (_weekWords.contains(m[2]) ? 7 : 1);
    if (days > _oldestDays) return (day: null, rest: clause);
    return (day: -days, rest: clause.replaceRange(m.start, m.end, ' '));
  }

  int? _day(List<String> tokens) {
    bool any(String l) => PhraseMatcher.containsAny(tokens, lexicon.list(l));
    if (any('day_before')) return -2;
    if (any('yesterday')) return -1;
    if (any('today')) return 0;
    return null;
  }

  bool _afterMeal(String text) =>
      lexicon.list('after_meal').any((p) => text.contains(p.join(' ')));

  /// The amount of money in a clause, or null when there is none or it is
  /// unclear which number is the price.
  ({double? amount, bool ambiguous}) _money(
    List<String> tokens,
    Set<int> usedUnit,
  ) {
    final candidates = <int>[];
    for (var i = 0; i < tokens.length; i++) {
      if (!_isNum.hasMatch(tokens[i]) || usedUnit.contains(i)) continue;
      // The "9" of "9pm" and the like is a time, not a price.
      if (i + 1 < tokens.length &&
          (tokens[i + 1] == 'am' || tokens[i + 1] == 'pm')) {
        continue;
      }
      candidates.add(i);
    }
    if (candidates.isEmpty) return (amount: null, ambiguous: false);

    bool currencyAt(int i) =>
        i >= 0 &&
        i < tokens.length &&
        PhraseMatcher.containsAny([tokens[i]], lexicon.list('currency'));
    final beside = [
      for (final i in candidates)
        if (currencyAt(i + 1) || currencyAt(i - 1)) i,
    ];
    final hasChoice = PhraseMatcher.containsAny(
      tokens,
      lexicon.list('choice_words'),
    );
    final pool = beside.isNotEmpty ? beside : candidates;
    var values = {for (final i in pool) double.parse(tokens[i])};
    // "at 45", "for 45", "dam 45": the number after a price word is the price.
    if (values.length > 1 && beside.isEmpty) {
      final cued = {
        for (final i in pool)
          if (i > 0 &&
              const {
                'at',
                'for',
                'dam',
                'দাম',
                'price',
              }.contains(tokens[i - 1]))
            double.parse(tokens[i]),
      };
      if (cued.length == 1) values = cued;
    }
    if (values.length > 1 || (hasChoice && candidates.length > 1)) {
      return (amount: null, ambiguous: true);
    }
    return (amount: values.first, ambiguous: false);
  }

  double? _firstFree(List<String> tokens, Set<int> usedUnit) {
    for (var i = 0; i < tokens.length; i++) {
      if (_isNum.hasMatch(tokens[i]) && !usedUnit.contains(i)) {
        return double.parse(tokens[i]);
      }
    }
    return null;
  }

  /// Accounts named in the clause, in order, as canonical keys.
  List<MapEntry<String, int>> _accounts(
    List<String> tokens,
    List<List<String>> extra,
  ) {
    final found = <MapEntry<String, int>>[];
    for (var i = 0; i < tokens.length; i++) {
      for (final e in lexicon.accounts.entries) {
        for (final alias in e.value) {
          final t = tokens[i];
          final bangla = alias.runes.any((r) => r >= 0x0980 && r <= 0x09FF);
          final hit = t == alias || (bangla && t.startsWith(alias));
          if (hit && !found.any((f) => f.key == e.key)) {
            found.add(MapEntry(e.key, i));
          }
        }
      }
    }
    // The user's own account names ("Rocket", "City Bank"), unless the same
    // name is already one of the known words found above.
    for (final name in extra) {
      final joined = name.join(' ');
      if (lexicon.accounts.values.any((forms) => forms.contains(joined))) {
        continue;
      }
      for (var i = 0; i < tokens.length; i++) {
        final length = PhraseMatcher.matchAt(tokens, i, name);
        if (length > 0 && !found.any((f) => f.key == joined)) {
          // The user's longer name ("city bank") replaces the known word
          // ("bank") it covers.
          found.removeWhere((f) => f.value >= i && f.value < i + length);
          found.add(MapEntry(joined, i));
          found.sort((a, b) => a.value.compareTo(b.value));
        }
      }
    }
    return found;
  }

  /// (from, to) for a transfer between two accounts.
  (String, String) _transferOrder(
    List<String> tokens,
    List<MapEntry<String, int>> accounts,
  ) {
    final a = accounts[0];
    final b = accounts[1];
    bool at(int i, Set<String> words) =>
        i >= 0 && i < tokens.length && words.contains(tokens[i]);
    const fromWords = {'from'};
    const afterFrom = {'theke', 'থেকে'};
    // The first account named is the source, unless the second one is the
    // one "from" points at: "from X to Y", "Y e ... X theke".
    if (at(b.value - 1, fromWords) || at(b.value + 1, afterFrom)) {
      return (b.key, a.key);
    }
    return (a.key, b.key);
  }

  String? _category(String kind, List<String> tokens) {
    final byName = lexicon.categories[kind];
    if (byName == null) return null;
    for (final e in byName.entries) {
      if (PhraseMatcher.containsAny(tokens, e.value)) return e.key;
    }
    return null;
  }

  String? _medicineName(List<String> tokens) {
    for (final t in tokens) {
      for (final p in lexicon.list('medicine_names')) {
        if (p.length == 1 &&
            p.first == t &&
            !const {
              'medicine',
              'tablet',
              'ওষুধ',
              'ঔষধ',
              'osudh',
              'oshudh',
              'ushud',
              'ট্যাবলেট',
            }.contains(t)) {
          return t;
        }
      }
    }
    // The word right before the "took" word: "x khaisi".
    for (var i = 1; i < tokens.length; i++) {
      if (PhraseMatcher.containsAny([tokens[i]], lexicon.list('take'))) {
        final before = tokens[i - 1];
        if (!_isNum.hasMatch(before) &&
            !PhraseMatcher.containsAny([before], lexicon.list('skip_words'))) {
          return before;
        }
      }
    }
    // "took x".
    for (var i = 0; i < tokens.length - 1; i++) {
      if (PhraseMatcher.containsAny([tokens[i]], lexicon.list('take')) &&
          !_isNum.hasMatch(tokens[i + 1]) &&
          !PhraseMatcher.containsAny([
            tokens[i + 1],
          ], lexicon.list('skip_words'))) {
        return tokens[i + 1];
      }
    }
    return null;
  }

  String? _timeOfDay(String text) {
    final m = _clock.firstMatch(text);
    if (m == null) return null;
    var h = int.parse(m[1]!);
    final min = m[2] ?? '00';
    if (h < 1 || h > 12) return null;
    if (m[3] == 'pm' && h < 12) h += 12;
    if (m[3] == 'am' && h == 12) h = 0;
    return '${h.toString().padLeft(2, '0')}:$min';
  }

  /// A few words that say what it was: what is left after the numbers, units,
  /// accounts, days and filler words are taken out.
  String? _what(
    List<String> tokens,
    Set<int> usedUnit,
    List<List<String>> extraAccounts,
  ) {
    final skip = <List<String>>[
      ...lexicon.list('currency'),
      ...lexicon.list('hour_units'),
      ...lexicon.list('minute_units'),
      ...lexicon.list('distance_units'),
      ...lexicon.list('weight_units'),
      ...lexicon.list('quantity_units'),
      ...lexicon.list('buy_words'),
      ...lexicon.list('skip_words'),
      ...lexicon.list('yesterday'),
      ...lexicon.list('today'),
      ...lexicon.list('day_before'),
      ...lexicon.list('expense_verbs'),
      ...lexicon.list('take'),
      ...lexicon.list('filler_words'),
      ...lexicon.list('range_cues'),
      ...lexicon.list('day_words'),
      ...lexicon.list('each_words'),
    ];
    final accountForms = {
      for (final forms in lexicon.accounts.values) ...forms,
    };
    final extraWords = {for (final p in extraAccounts) ...p};
    final words = <String>[];
    for (final t in tokens) {
      if (extraWords.contains(t)) continue;
      if (_isNum.hasMatch(t)) continue;
      if (_countWords.containsKey(t)) continue;
      if (PhraseMatcher.containsAny([t], skip)) continue;
      if (accountForms.any(
        (a) => t == a || (a.runes.any((r) => r >= 0x0980) && t.startsWith(a)),
      )) {
        continue;
      }
      words.add(t);
      if (words.length == 4) break;
    }
    return words.isEmpty ? null : words.join(' ');
  }
}
