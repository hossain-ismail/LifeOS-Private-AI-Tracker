import 'dart:convert';

import '../../guardrails/domain/phrase_matcher.dart';
import '../../guardrails/domain/text_normalizer.dart';
import 'ask_period.dart';
import 'ask_query.dart';

/// The word lists of `assets/ask/lexicon.json`.
class AskLexicon {
  AskLexicon._(
    this.lists,
    this.periods,
    this.weekdays,
    this.categories,
    this.accounts,
  );

  final Map<String, List<List<String>>> lists;
  final Map<String, List<List<String>>> periods;
  final Map<int, List<List<String>>> weekdays;

  /// "expense" / "income" / "time" -> category -> phrases
  final Map<String, Map<String, List<List<String>>>> categories;
  final Map<String, List<List<String>>> accounts;

  List<List<String>> list(String name) => lists[name] ?? const [];

  factory AskLexicon.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    List<List<String>> phrases(Object? raw) => [
      for (final p in (raw as List)) PhraseMatcher.parse(p as String),
    ];
    Map<String, List<List<String>>> mapOf(Object? raw) => {
      for (final e in (raw as Map<String, dynamic>).entries)
        e.key: phrases(e.value),
    };
    const skip = {
      'note',
      'periods',
      'weekdays',
      'expense_categories',
      'income_categories',
      'time_categories',
      'accounts',
    };
    return AskLexicon._(
      {
        for (final e in json.entries)
          if (!skip.contains(e.key)) e.key: phrases(e.value),
      },
      mapOf(json['periods']),
      {
        for (final e in (json['weekdays'] as Map<String, dynamic>).entries)
          int.parse(e.key): phrases(e.value),
      },
      {
        'expense': mapOf(json['expense_categories']),
        'income': mapOf(json['income_categories']),
        'time': mapOf(json['time_categories']),
      },
      mapOf(json['accounts']),
    );
  }
}

/// Reads a question with plain rules and the word lists. No model.
///
/// It returns null when the question is not about the user's own money, time
/// or health. It never invents a number: it only picks a tool and its
/// parameters.
class AskParser {
  AskParser(this.lexicon);

  final AskLexicon lexicon;

  static final RegExp _num = RegExp(r'^\d+$');

  AskQuery? parse(String question, {List<String> categoryNames = const []}) {
    final text = TextNormalizer.lower(TextNormalizer.normalize(question));
    final tokens = TextNormalizer.words(text);
    bool has(String list) =>
        PhraseMatcher.containsAny(tokens, lexicon.list(list));

    final comparing = has('compare');
    final period = _period(tokens, preferCurrent: comparing);
    final compare = has('compare') && period != null
        ? _compareWith(period)
        : null;
    AskQuery make(
      AskTool tool, {
      AskPeriod? fallback,
      String? category,
      String? account,
      AskGroup? groupBy,
      AskSort? sort,
      int? limit,
      AskPer? per,
      AskAgg? agg,
      AskMetric? metric,
      String? context,
      String? module,
      double? amount,
    }) => AskQuery(
      tool: tool,
      period: period ?? fallback ?? AskPeriod.thisMonth,
      compareTo: compare,
      category: category,
      account: account ?? _account(tokens),
      groupBy: groupBy,
      sort: sort,
      limit: limit,
      per: per,
      agg: agg,
      metric: metric,
      context: context,
      weekendOnly: has('weekend'),
      module: module,
      amount: amount,
    );

    final lastN = _lastN(tokens);
    final accountsNamed = _accounts(tokens);

    // ---- things the app keeps no record of (visits, symptoms, PDFs...) ----------------
    // Before documents and the money rules, so they are not mistaken for them.
    // A spending question ("what did doctor visits cost?") is still money.
    if (has('not_kept') && !has('money')) {
      return make(AskTool.unsupported, fallback: AskPeriod.last7Days);
    }

    // ---- someone else's records ("mother's sugar"): the app keeps only the user's own -----
    if (has('family') &&
        [
          'bp',
          'glucose',
          'weight',
          'bmi',
          'heart',
          'sleep',
          'medicine',
        ].any(has) &&
        !has('money')) {
      return make(AskTool.unsupported, fallback: AskPeriod.last7Days);
    }

    // ---- the user's own documents (a prescription, a report, notes) ---------------
    if (has('documents') && !has('money')) {
      return make(AskTool.searchDocuments, fallback: AskPeriod.allTime);
    }

    // ---- can I afford it? ------------------------------------------------------------
    // "can I spend 10000?" asks about an amount; "how much can I spend?" does not.
    if (has('afford') || (has('afford_spend') && _price(text) != null)) {
      return make(AskTool.canAfford, amount: _price(text));
    }

    // ---- why is it higher? ---------------------------------------------------------
    if (has('why') &&
        has('spend_change') &&
        !['time', 'sleep', 'weight', 'bp', 'glucose', 'water'].any(has)) {
      // "why more than last month?" is about now, against last month.
      final about = comparing && period?.kind == AskPeriodKind.lastMonth
          ? AskPeriod.thisMonth
          : period ?? AskPeriod.thisMonth;
      return AskQuery(
        tool: AskTool.spendChange,
        period: about,
        category: _category('expense', tokens, categoryNames),
      );
    }

    // ---- where the month is heading -----------------------------------------------
    // "last month" asks about the past, not about where this one ends.
    if (has('forecast') &&
        !has('steps') &&
        !has('time') &&
        !has('sleep') &&
        period?.kind != AskPeriodKind.lastMonth) {
      return make(AskTool.monthForecast);
    }

    // ---- medicines: today's doses, the next dose and regularity; not stock ---------
    final spending = has('money');
    if (has('medicine') && !spending) {
      if (has('adherence')) {
        return make(AskTool.medicationAdherence, fallback: AskPeriod.last7Days);
      }
      if (has('med_next')) {
        return make(
          AskTool.medicationAdherence,
          fallback: AskPeriod.today,
          context: 'next',
        );
      }
      if (has('med_today') && !has('how_much')) {
        return make(
          AskTool.medicationAdherence,
          fallback: AskPeriod.today,
          context: 'today',
        );
      }
      // Stock, refills and prices are not kept.
      return make(AskTool.unsupported, fallback: AskPeriod.last7Days);
    }

    // ---- sleep --------------------------------------------------------------
    if (has('sleep')) {
      final agg =
          has('bedtime') ||
              PhraseMatcher.containsAny(tokens, [
                ['bed'],
                ['ঘুমাতে'],
              ])
          ? AskAgg.avgBedtime
          : has('min')
          ? AskAgg.min
          : has('below')
          ? AskAgg.countBelow
          : (has('average') || has('enough'))
          ? AskAgg.avg
          : AskAgg.total;
      return make(
        AskTool.sleepStats,
        fallback: agg == AskAgg.avgBedtime
            ? AskPeriod.last30Days
            : AskPeriod.last7Days,
        agg: agg,
      );
    }

    // ---- steps counted on this phone --------------------------------------------
    if (has('steps')) {
      // Distance, walking time, streaks and pace predictions are not kept.
      if (has('steps_km') || has('steps_other') || has('forecast')) {
        return make(
          AskTool.unsupported,
          fallback: AskPeriod.last7Days,
          metric: AskMetric.steps,
          agg: AskAgg.total,
        );
      }
      final agg = has('average')
          ? AskAgg.avg
          : (has('which_day') || has('max'))
          ? AskAgg.max
          : AskAgg.total;
      if (period == null && (has('trend') || has('compare'))) {
        // "Is my walking increasing?" is this week against last week.
        return AskQuery(
          tool: AskTool.stepCount,
          period: AskPeriod.thisWeek,
          compareTo: AskPeriod.lastWeek,
          metric: AskMetric.steps,
          agg: AskAgg.total,
        );
      }
      return make(
        AskTool.stepCount,
        fallback: agg == AskAgg.total ? AskPeriod.today : AskPeriod.last7Days,
        metric: AskMetric.steps,
        agg: agg,
      );
    }

    // ---- exercise ----------------------------------------------------------------
    if (has('calories')) {
      return make(
        AskTool.exerciseSummary,
        fallback: AskPeriod.last7Days,
        metric: AskMetric.calories,
      );
    }
    if (has('exercise') && !has('run_out')) {
      return make(
        AskTool.exerciseSummary,
        fallback: AskPeriod.last7Days,
        metric: AskMetric.duration,
      );
    }

    // ---- body measurements ----------------------------------------------------------
    AskMetric? metric;
    if (has('bp')) {
      metric = AskMetric.bp;
    } else if (has('glucose')) {
      metric = AskMetric.glucose;
    } else if (has('bmi')) {
      metric = AskMetric.bmi;
    } else if (has('weight')) {
      metric = AskMetric.weight;
    } else if (has('heart')) {
      metric = AskMetric.heartRate;
    } else if (has('water')) {
      metric = AskMetric.water;
    }
    if (metric != null) {
      if (has('list') && !has('latest') && lastN == null) {
        return make(
          AskTool.healthRecords,
          fallback: AskPeriod.last30Days,
          metric: metric,
          limit: 20,
        );
      }
      final agg = metric == AskMetric.water
          ? (has('average') ? AskAgg.avg : AskAgg.total)
          : (lastN != null || has('latest')) && !has('average')
          ? AskAgg.latest
          : _agg(tokens, has, AskAgg.latest);
      final single = agg == AskAgg.latest;
      return make(
        AskTool.metricStats,
        fallback: single ? AskPeriod.allTime : AskPeriod.last30Days,
        metric: metric,
        agg: agg,
        context: has('fasting') ? 'fasting' : null,
      );
    }

    // ---- goals --------------------------------------------------------------------------
    final moneyCue =
        has('money') ||
        has('income') ||
        has('cashflow') ||
        has('balance') ||
        has('budget') ||
        has('transfer');
    final timeCue =
        has('time') ||
        has('what_did') ||
        _category('time', tokens, categoryNames) != null;
    if (has('goal')) {
      return make(
        AskTool.goalProgress,
        fallback: AskPeriod.thisWeek,
        module: moneyCue && !timeCue
            ? 'money'
            : timeCue
            ? 'time'
            : null,
        category: _category('time', tokens, categoryNames),
      );
    }

    // ---- time ----------------------------------------------------------------------------
    if (timeCue && !(moneyCue && !has('time'))) {
      final category = _category('time', tokens, categoryNames);
      final grouped =
          has('breakdown') ||
          has('which_day') ||
          has('daily') ||
          _whichMost(tokens, has) ||
          // "What takes most of my time?" The longest session is another thing.
          (has('max') && !has('longest'));
      final single =
          has('latest') || has('what_did') || has('longest') || lastN != null;
      if (has('count') && (has('list') || single) && !has('what_did')) {
        return make(AskTool.timeTotal, category: category);
      }
      if ((grouped && !has('average') && !single) || has('which_day')) {
        return make(
          AskTool.timeBreakdown,
          category: category,
          groupBy: has('topic')
              ? AskGroup.topic
              : (has('which_day') || has('daily'))
              ? AskGroup.day
              : AskGroup.category,
        );
      }
      if (single || has('list')) {
        return make(
          AskTool.timeEntries,
          fallback: (lastN != null || has('latest')) ? AskPeriod.allTime : null,
          category: category,
          sort: has('longest') ? AskSort.longest : AskSort.latest,
          limit: has('longest') ? 1 : (lastN ?? (has('latest') ? 1 : 5)),
        );
      }
      if (has('average')) {
        return make(AskTool.averageTime, category: category, per: _per(tokens));
      }
      return make(AskTool.timeTotal, category: category);
    }

    // ---- money ----------------------------------------------------------------------------
    if (has('balance'))
      return make(AskTool.accountBalance, fallback: AskPeriod.today);
    if (has('budget'))
      return make(
        AskTool.budgetStatus,
        category: _category('expense', tokens, categoryNames),
      );
    if (has('transfer') || accountsNamed.length >= 2)
      return make(AskTool.transferTotal);
    if (has('cashflow')) return make(AskTool.cashflow);
    if (has('income'))
      return make(
        AskTool.incomeTotal,
        category: _category('income', tokens, categoryNames),
      );
    if (has('biggest'))
      return make(AskTool.transactions, sort: AskSort.largest, limit: 1);
    if (has('which_day'))
      return make(AskTool.expenseBreakdown, groupBy: AskGroup.day);
    if (has('breakdown') || _whichMost(tokens, has)) {
      return make(AskTool.expenseBreakdown, groupBy: AskGroup.category);
    }
    if (has('average')) {
      return make(
        AskTool.averageExpense,
        category: _category('expense', tokens, categoryNames),
        per: _per(tokens),
      );
    }
    if (lastN != null || has('latest')) {
      return make(
        AskTool.transactions,
        fallback: AskPeriod.allTime,
        sort: AskSort.latest,
        limit: lastN ?? 1,
      );
    }
    // A category word alone ("How is my health?") is not a money question.
    if (moneyCue ||
        (_category('expense', tokens, categoryNames) != null &&
            has('how_much'))) {
      return make(
        AskTool.expenseTotal,
        category: _category('expense', tokens, categoryNames),
      );
    }
    return null;
  }

  List<String> _words(String text) => TextNormalizer.words(
    TextNormalizer.lower(TextNormalizer.normalize(text)),
  );

  /// The period a message names, or null.
  AskPeriod? periodIn(String text) => _period(_words(text));

  /// Whether a message asks what something costs or cost.
  bool asksPrice(String text) =>
      PhraseMatcher.containsAny(_words(text), lexicon.list('price'));

  bool asksHowMuch(String text) =>
      PhraseMatcher.containsAny(_words(text), lexicon.list('how_much'));

  /// A short message after an answer ("and last month?", "what about food?"):
  /// the same question for another period, category or account. Null when
  /// [message] is not such a follow-up.
  AskQuery? followUp(
    String message,
    AskQuery previous, {
    List<String> categoryNames = const [],
  }) {
    if (previous.tool == AskTool.searchDocuments ||
        previous.tool == AskTool.unsupported) {
      return null;
    }
    final tokens = TextNormalizer.words(
      TextNormalizer.lower(TextNormalizer.normalize(message)),
    );
    if (tokens.isEmpty || tokens.length > 6) return null;
    // "and 5000?" after "can I afford 3000?".
    if (previous.tool == AskTool.canAfford) {
      final price = _price(
        TextNormalizer.lower(TextNormalizer.normalize(message)),
      );
      return price == null
          ? null
          : AskQuery(tool: AskTool.canAfford, amount: price);
    }
    final period = _period(tokens);
    final kind = switch (previous.tool) {
      AskTool.incomeTotal => 'income',
      AskTool.timeTotal ||
      AskTool.timeBreakdown ||
      AskTool.timeEntries ||
      AskTool.averageTime => 'time',
      _ => 'expense',
    };
    final category = _category(kind, tokens, categoryNames);
    final account = _account(tokens);
    if (period == null && category == null && account == null) return null;
    // A category narrows a breakdown to a total of that category.
    final tool = category == null
        ? previous.tool
        : switch (previous.tool) {
            AskTool.itemSpend || AskTool.itemPrice => AskTool.expenseTotal,
            AskTool.expenseBreakdown => AskTool.expenseTotal,
            AskTool.timeBreakdown => AskTool.timeTotal,
            _ => previous.tool,
          };
    // "and last month?" after a forecast asks what was spent then.
    final past = tool == AskTool.monthForecast && period != AskPeriod.thisMonth;
    return AskQuery(
      tool: past ? AskTool.expenseTotal : tool,
      period: period ?? previous.period,
      category: category ?? previous.category,
      account: account ?? previous.account,
      toAccount: previous.toAccount,
      topic: previous.topic,
      medicine: previous.medicine,
      item: category == null ? previous.item : null,
      groupBy: tool == previous.tool ? previous.groupBy : null,
      sort: previous.sort,
      limit: previous.limit,
      per: previous.per,
      agg: previous.agg,
      metric: previous.metric,
      context: previous.context,
      thresholdMinutes: previous.thresholdMinutes,
      weekendOnly: previous.weekendOnly,
      module: previous.module,
    );
  }

  static final RegExp _priceRe = RegExp(
    r'(\d+(?:\.\d+)?)\s*(k\b|thousand|hajar|হাজার|lakh|লাখ)?',
  );

  /// The price in a question ("3,000", "5k", "2 হাজার"). With more than one
  /// number ("2 shirts 3000") the biggest is the price.
  static double? _price(String text) {
    double? best;
    final plain = text.replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
    for (final m in _priceRe.allMatches(plain)) {
      final times = switch (m[2]) {
        'k' || 'thousand' || 'hajar' || 'হাজার' => 1000,
        'lakh' || 'লাখ' => 100000,
        _ => 1,
      };
      final value = double.parse(m[1]!) * times;
      if (value > 0 && (best == null || value > best)) best = value;
    }
    return best;
  }

  // ------------------------------------------------------------------------------------------

  bool _whichMost(List<String> tokens, bool Function(String) has) =>
      has('max') &&
      (has('breakdown') ||
          PhraseMatcher.containsAny(tokens, [
            ['which'],
            ['কোন'],
            ['কোনটায়'],
          ]));

  AskAgg _agg(List<String> tokens, bool Function(String) has, AskAgg fallback) {
    if (has('trend')) return AskAgg.trend;
    if (has('average')) return AskAgg.avg;
    if (has('min')) return AskAgg.min;
    if (has('max')) return AskAgg.max;
    if (has('count')) return AskAgg.count;
    return fallback;
  }

  AskPer? _per(List<String> tokens) {
    if (PhraseMatcher.containsAny(tokens, [
          ['week'],
          ['সপ্তাহে'],
          ['সপ্তাহ'],
        ]) &&
        PhraseMatcher.containsAny(tokens, [
          ['per'],
          ['প্রতি'],
          ['each'],
        ])) {
      return AskPer.week;
    }
    if (PhraseMatcher.containsAny(tokens, [
          ['month'],
          ['মাসে'],
        ]) &&
        PhraseMatcher.containsAny(tokens, [
          ['per'],
          ['প্রতি'],
          ['each'],
        ])) {
      return AskPer.month;
    }
    return AskPer.day;
  }

  AskPeriod? _period(List<String> tokens, {bool preferCurrent = false}) {
    // "last 7 days", "গত ৭ দিন", "past 30 days".
    for (var i = 0; i < tokens.length - 1; i++) {
      if (!_num.hasMatch(tokens[i])) continue;
      final dayWord = PhraseMatcher.containsAny([
        tokens[i + 1],
      ], lexicon.list('day_words'));
      if (!dayWord) continue;
      final before = [for (var j = (i - 2).clamp(0, i); j < i; j++) tokens[j]];
      if (PhraseMatcher.containsAny(before, lexicon.list('last_words'))) {
        final n = int.parse(tokens[i]);
        if (n == 7) return AskPeriod.last7Days;
        if (n == 30) return AskPeriod.last30Days;
        return AskPeriod.lastDays(n);
      }
    }
    // When two periods are compared, the one asked about is the current one.
    final order = preferCurrent
        ? [
            'this_week',
            'this_month',
            'this_year',
            'today',
            'all_time',
            'last_night',
            'last_week',
            'last_month',
            'last_year',
            'yesterday',
          ]
        : [
            'last_night',
            'last_week',
            'last_month',
            'last_year',
            'this_week',
            'this_month',
            'this_year',
            'yesterday',
            'today',
            // "so far this month" is this month; "so far" alone is everything.
            'all_time',
          ];
    for (final name in order) {
      final phrases = lexicon.periods[name];
      if (phrases != null && PhraseMatcher.containsAny(tokens, phrases)) {
        return switch (name) {
          'all_time' => AskPeriod.allTime,
          'last_night' => AskPeriod.lastNight,
          'last_week' => AskPeriod.lastWeek,
          'last_month' => AskPeriod.lastMonth,
          'last_year' => AskPeriod.lastYear,
          'this_week' => AskPeriod.thisWeek,
          'this_month' => AskPeriod.thisMonth,
          'this_year' => AskPeriod.thisYear,
          'yesterday' => AskPeriod.yesterday,
          _ => AskPeriod.today,
        };
      }
    }
    for (final e in lexicon.weekdays.entries) {
      if (PhraseMatcher.containsAny(tokens, e.value))
        return AskPeriod.onWeekday(e.key);
    }
    return null;
  }

  AskPeriod? _compareWith(AskPeriod p) => switch (p.kind) {
    AskPeriodKind.thisMonth => AskPeriod.lastMonth,
    AskPeriodKind.thisWeek => AskPeriod.lastWeek,
    AskPeriodKind.today => AskPeriod.yesterday,
    AskPeriodKind.thisYear => AskPeriod.lastYear,
    _ => null,
  };

  String? _category(String kind, List<String> tokens, List<String> own) {
    // The user's own category named in the question comes first.
    for (final name in own) {
      final phrase = PhraseMatcher.parse(name);
      if (phrase.isNotEmpty && PhraseMatcher.containsAny(tokens, [phrase]))
        return name;
    }
    final byName = lexicon.categories[kind];
    if (byName == null) return null;
    for (final e in byName.entries) {
      if (PhraseMatcher.containsAny(tokens, e.value)) return e.key;
    }
    return null;
  }

  /// "last 5 ...", "শেষ ৫টা ...": how many of the latest records.
  int? _lastN(List<String> tokens) {
    final number = RegExp(r'^(\d+)(টা|টি|ta)?$');
    for (var i = 0; i < tokens.length; i++) {
      final m = number.firstMatch(tokens[i]);
      if (m == null) continue;
      final before =
          i > 0 &&
          PhraseMatcher.containsAny(
            [tokens[i - 1]],
            [
              ['last'],
              ['শেষ'],
              ['latest'],
            ],
          );
      final dayAfter =
          i + 1 < tokens.length &&
          PhraseMatcher.containsAny([tokens[i + 1]], lexicon.list('day_words'));
      if (before && !dayAfter) return int.parse(m[1]!);
    }
    // "last expense", "শেষ খরচ": the one latest record.
    const nouns = {
      'expense',
      'expenses',
      'transaction',
      'transactions',
      'entry',
      'entries',
      'activity',
      'reading',
      'readings',
      'খরচ',
      'লেনদেন',
      'এন্ট্রি',
      'কাজ',
    };
    for (var i = 0; i < tokens.length - 1; i++) {
      if (PhraseMatcher.containsAny(
            [tokens[i]],
            [
              ['last'],
              ['শেষ'],
              ['সর্বশেষ'],
            ],
          ) &&
          nouns.contains(tokens[i + 1]))
        return 1;
    }
    return null;
  }

  List<String> _accounts(List<String> tokens) {
    final found = <String>[];
    for (final e in lexicon.accounts.entries) {
      for (final p in e.value) {
        for (final t in tokens) {
          final bangla = p.first.runes.any((r) => r >= 0x0980 && r <= 0x09FF);
          if ((t == p.first || (bangla && t.startsWith(p.first))) &&
              !found.contains(e.key))
            found.add(e.key);
        }
      }
    }
    return found;
  }

  String? _account(List<String> tokens) {
    for (final e in lexicon.accounts.entries) {
      for (final p in e.value) {
        for (final t in tokens) {
          final bangla = p.first.runes.any((r) => r >= 0x0980 && r <= 0x09FF);
          if (t == p.first || (bangla && t.startsWith(p.first))) return e.key;
        }
      }
    }
    return null;
  }
}
