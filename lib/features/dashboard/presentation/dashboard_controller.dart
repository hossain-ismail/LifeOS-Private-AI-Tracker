import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../ai/ask/domain/month_forecast.dart';
import '../../finance/domain/account.dart';
import '../../finance/domain/finance_use_cases.dart';
import '../../finance/domain/transaction.dart';
import '../../finance/domain/transaction_type.dart';
import '../../finance/domain/transaction_use_cases.dart';
import '../../finance/presentation/user_context.dart';
import '../../health/domain/health_record.dart';
import '../../profile/domain/currency.dart';
import '../../profile/domain/user_profile.dart';
import '../../health/domain/health_use_cases.dart';
import '../../time/domain/time_entry.dart';
import '../../time/domain/time_rules.dart';
import '../../time/domain/time_use_cases.dart';
import '../../finance/domain/category.dart';
import '../domain/forecast_bars.dart';
import '../domain/noticed.dart';
import '../domain/dashboard_math.dart';

/// State of the Home dashboard (S04). Each card has its own stream, so a
/// change anywhere (an expense, a log, a record) shows here by itself. A card
/// whose feature is not registered simply stays empty.
class DashboardController extends GetxController {
  DashboardController({
    required UserContext context,
    WatchPeriodTotals? watchTotals,
    WatchTimeEntries? watchTime,
    WatchLatestHealth? watchLatest,
    WatchTransactions? watchTransactions,
    WatchAccounts? watchAccounts,
    WatchActivityCategories? watchActivities,
    WatchHealthRecords? watchHealth,
    WatchCategories? watchCategories,
    Stream<UserProfile?>? profile,
  }) : _context = context,
       _watchTransactions = watchTransactions,
       _watchAccounts = watchAccounts,
       _watchActivities = watchActivities,
       _watchHealth = watchHealth,
       _watchCategories = watchCategories,
       _profile = profile,
       _watchTotals = watchTotals,
       _watchTime = watchTime,
       _watchLatest = watchLatest;

  final UserContext _context;
  final WatchPeriodTotals? _watchTotals;
  final WatchTimeEntries? _watchTime;
  final WatchLatestHealth? _watchLatest;
  final WatchTransactions? _watchTransactions;
  final WatchAccounts? _watchAccounts;
  final WatchActivityCategories? _watchActivities;
  final WatchHealthRecords? _watchHealth;
  final WatchCategories? _watchCategories;
  final Stream<UserProfile?>? _profile;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<Object?>? _totalsSubscription;
  StreamSubscription<Object?>? _timeSubscription;
  StreamSubscription<Object?>? _healthSubscription;
  StreamSubscription<Object?>? _pastHealthSubscription;

  final RxMap<String, PeriodTotals> todayTotals = <String, PeriodTotals>{}.obs;
  final RxList<TimeEntry> todayEntries = <TimeEntry>[].obs;
  final Rxn<SleepRecord> sleep = Rxn<SleepRecord>();
  final RxList<Transaction> transactions = <Transaction>[].obs;
  final RxList<Account> accounts = <Account>[].obs;
  final RxList<ActivityCategory> activities = <ActivityCategory>[].obs;
  final RxList<HealthRecord> todayHealth = <HealthRecord>[].obs;

  final RxList<Category> categories = <Category>[].obs;

  /// The health records of the days before today that sleep and spending are
  /// compared over.
  final RxList<HealthRecord> pastHealth = <HealthRecord>[].obs;

  /// Empty when the user gave no name.
  final RxString name = ''.obs;

  UserClock get clock => _context.clock.value;
  Currency get currency => _context.currency.value;

  @override
  void onInit() {
    super.onInit();
    _listenToday();
    _subscriptions.add(
      (_watchLatest?.call() ??
              const Stream<Map<HealthKind, HealthRecord>>.empty())
          .listen((m) => sleep.value = m[HealthKind.sleep] as SleepRecord?),
    );
    ever(_context.clock, (_) => _listenToday());
    void keep(StreamSubscription<Object?>? s) {
      if (s != null) _subscriptions.add(s);
    }

    keep(_watchTransactions?.call().listen(transactions.assignAll));
    keep(
      _watchAccounts?.call(includeArchived: true).listen(accounts.assignAll),
    );
    keep(_watchActivities?.call().listen(activities.assignAll));
    keep(_watchCategories?.call().listen(categories.assignAll));
    keep(_profile?.listen((p) => name.value = p?.name?.trim() ?? ''));
  }

  void _listenToday() {
    _totalsSubscription?.cancel();
    _timeSubscription?.cancel();
    final today = clock.today();
    _totalsSubscription = _watchTotals
        ?.call(
          fromUtc: clock.startOfDay(today),
          toUtc: clock.startOfDay(today.addDays(1)),
        )
        .listen(todayTotals.assignAll);
    _timeSubscription = _watchTime
        ?.call(today, today)
        .listen(todayEntries.assignAll);
    _healthSubscription?.cancel();
    _healthSubscription = _watchHealth
        ?.call(clock.startOfDay(today), clock.startOfDay(today.addDays(1)))
        .listen(todayHealth.assignAll);
    _pastHealthSubscription?.cancel();
    _pastHealthSubscription = _watchHealth
        ?.call(
          clock.startOfDay(today.addDays(-Noticed.sleepWindowDays)),
          clock.startOfDay(today),
        )
        .listen(pastHealth.assignAll);
  }

  // ---- what the cards show -------------------------------------------------

  Greeting get greeting =>
      DashboardMath.greetingFor(clock.minutesOfDay(clock.now()) ~/ 60);

  /// Spent today in the user's own currency, in small units.
  int get spentTodayMinor =>
      DashboardMath.spentIn(todayTotals, _context.currency.value.code);

  int get loggedTodayMinutes => TimeRules.dayTotal(todayEntries);

  /// Expenses in accounts of the user's own currency.
  List<Transaction> get _expenses {
    final own = {
      for (final a in accounts)
        if (a.currency.code == currency.code) a.id,
    };
    return [
      for (final t in transactions)
        if (t.type == TransactionType.expense && own.contains(t.accountId)) t,
    ];
  }

  List<Spend> get _spends => [
    for (final t in _expenses)
      (day: clock.dayOf(t.occurredAt), amountMinor: t.amountMinor),
  ];

  bool get hasExpenses => _expenses.isNotEmpty;

  /// Where this month's spending is heading; null with too few records.
  MonthForecast? get forecast => MonthForecast.of(_spends, clock.today());

  ForecastBars? get forecastBars {
    final now = forecast;
    return now == null ? null : ForecastBars.of(_spends, clock.today(), now);
  }

  int get spentThisMonthMinor {
    final today = clock.today();
    var sum = 0;
    for (final t in _expenses) {
      final day = clock.dayOf(t.occurredAt);
      if (day.year == today.year && day.month == today.month) {
        sum += t.amountMinor;
      }
    }
    return sum;
  }

  /// The category that moved most since the same days last week.
  CategoryChange? get categoryChange {
    return Noticed.categoryChange(
      [
        for (final t in _expenses)
          if (t.categoryId != null)
            (
              day: clock.dayOf(t.occurredAt),
              categoryId: t.categoryId!,
              amountMinor: t.amountMinor,
            ),
      ],
      weekStart: clock.today().startOfWeek(_context.weekStart.value),
      today: clock.today(),
    );
  }

  SleepSpending? get sleepSpending {
    final nights = <CalendarDay, int>{};
    for (final r in pastHealth.whereType<SleepRecord>()) {
      final day = clock.dayOf(r.endAt);
      nights[day] = (nights[day] ?? 0) + r.minutes;
    }
    final spent = <CalendarDay, int>{};
    for (final s in _spends) {
      spent[s.day] = (spent[s.day] ?? 0) + s.amountMinor;
    }
    return Noticed.sleepSpending(
      nights: nights,
      spentOn: spent,
      today: clock.today(),
    );
  }

  int get exerciseTodayMinutes =>
      todayHealth.whereType<ExerciseRecord>().fold(0, (a, r) => a + r.minutes);

  /// Today's walked or run distance, in hundredths of a kilometre.
  int get exerciseTodayDistanceX100 => todayHealth
      .whereType<ExerciseRecord>()
      .fold(0, (a, r) => a + (r.distanceX100 ?? 0));

  /// Whether anything at all has been recorded.
  bool get anyRecords =>
      transactions.isNotEmpty ||
      todayEntries.isNotEmpty ||
      todayHealth.isNotEmpty ||
      sleep.value != null;

  /// Last night's sleep, or null when there is none or it is too old.
  SleepRecord? get lastNight =>
      DashboardMath.lastNight(sleep.value, clock.now());

  @override
  void onClose() {
    _totalsSubscription?.cancel();
    _timeSubscription?.cancel();
    _healthSubscription?.cancel();
    _pastHealthSubscription?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
