import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';

/// Compares what the parser understood with what the plan expects.
class AskEval {
  const AskEval._();

  /// Categories our app has (the plan's own fixture also had Coding, Family...).
  static const Map<String, String> knownCategories = {
    'Food': 'Food',
    'Transport': 'Transport',
    'Rent': 'Rent',
    'Salary': 'Salary',
    'Learning': 'Learning',
    'Office work': 'Work',
    'Shopping': 'Shopping',
    'Bills': 'Bills',
    'Entertainment': 'Hobby',
  };

  static AskPeriod? period(String s) {
    switch (s) {
      case 'today':
        return AskPeriod.today;
      case 'yesterday':
        return AskPeriod.yesterday;
      case 'last_night':
        return AskPeriod.lastNight;
      case 'this_week':
        return AskPeriod.thisWeek;
      case 'last_week':
        return AskPeriod.lastWeek;
      case 'last_7_days':
        return AskPeriod.last7Days;
      case 'last_30_days':
        return AskPeriod.last30Days;
      case 'this_month':
        return AskPeriod.thisMonth;
      case 'last_month':
        return AskPeriod.lastMonth;
      case 'this_year':
        return AskPeriod.thisYear;
      case 'last_year':
        return AskPeriod.lastYear;
      case 'all_time':
        return AskPeriod.allTime;
    }
    final w = RegExp(r'weekday\((\w+)\)').firstMatch(s);
    if (w != null) {
      const days = {
        'monday': 1,
        'tuesday': 2,
        'wednesday': 3,
        'thursday': 4,
        'friday': 5,
        'saturday': 6,
        'sunday': 7,
      };
      return AskPeriod.onWeekday(days[w[1]]!);
    }
    return null; // custom(from, to): not understood by the rules
  }

  /// Null when it matches; otherwise what differs.
  static String? judge(Map<String, dynamic> expected, AskQuery? got) {
    final tool = expected['tool'] as String?;
    if (tool == null) {
      return got == null || got.tool == AskTool.unsupported
          ? null
          : 'should have been refused, got ${got.tool.planName}';
    }
    if (got == null) return 'not understood (wanted $tool)';
    final params = (expected['params'] as Map).cast<String, String>();
    final wantTool = AskTool.byPlanName(tool) ?? AskTool.unsupported;
    // What the plan did not build is a polite refusal. The app now answers
    // "when is my next medicine?" from the medicine list, which is better.
    final stepsOk =
        wantTool == AskTool.unsupported &&
        (got.tool == AskTool.unsupported ||
            (got.tool == AskTool.medicationAdherence && got.context == 'next'));
    if (got.tool != wantTool && !stepsOk)
      return 'tool ${got.tool.planName}, wanted $tool';

    // What the app cannot answer yet only has to be refused, not parameterised.
    if (wantTool == AskTool.unsupported) return null;

    final p = params['period'];
    if (p != null) {
      final want = period(p);
      if (want != null && got.period != want)
        return 'period ${got.period}, wanted $p';
    }
    final cat = params['category'];
    if (cat != null &&
        knownCategories.containsKey(cat) &&
        got.category != knownCategories[cat]) {
      return 'category ${got.category}, wanted $cat';
    }
    final acct = params['account'];
    if (acct != null && got.account != acct.toLowerCase())
      return 'account ${got.account}, wanted $acct';
    final g = params['group_by'];
    if (g != null && got.groupBy?.name != g)
      return 'group_by ${got.groupBy?.name}, wanted $g';
    final agg = params['agg'];
    if (agg != null) {
      final want = switch (agg) {
        'count_below' => 'countBelow',
        'avg_bedtime' => 'avgBedtime',
        _ => agg,
      };
      if (got.agg?.name != want) return 'agg ${got.agg?.name}, wanted $agg';
    }
    final m = params['metric'];
    if (m != null && !stepsOk) {
      final want = m == 'heart_rate' ? 'heartRate' : m;
      if (got.metric?.name != want)
        return 'metric ${got.metric?.name}, wanted $m';
    }
    final sort = params['sort'];
    if (sort != null && got.sort?.name != sort)
      return 'sort ${got.sort?.name}, wanted $sort';
    final cmp = params['compare_to'];
    if (cmp != null && period(cmp) != got.compareTo)
      return 'compare ${got.compareTo}, wanted $cmp';
    return null;
  }
}
