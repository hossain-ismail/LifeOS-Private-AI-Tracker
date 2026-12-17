import '../../../../shared/format/current_language.dart';
import '../../../../shared/time/user_clock.dart';
import '../../../documents/domain/document.dart';
import '../../../documents/domain/document_use_cases.dart';
import '../../../finance/domain/budget_use_cases.dart';
import '../../../goals/domain/goal_use_cases.dart';
import '../../../steps/domain/step_log.dart';
import '../../../health/domain/medicine_use_cases.dart';
import '../../../finance/domain/finance_use_cases.dart';
import '../../../finance/domain/transaction.dart';
import '../../../finance/domain/transaction_use_cases.dart';
import '../../../finance/presentation/user_context.dart';
import '../../../health/domain/health_record.dart';
import '../../../health/domain/health_use_cases.dart';
import '../../../time/domain/time_entry.dart';
import '../../../time/domain/time_use_cases.dart';
import '../domain/ask_executor.dart';
import '../domain/ask_parser.dart';
import '../domain/ask_period.dart';
import '../domain/ask_query.dart';
import '../domain/purchases.dart';
import 'ask_answer.dart';

/// An answer, and the question it came from (so "and last month?" can follow).
class AskReply {
  const AskReply(this.answer, this.query);

  final AskAnswer answer;
  final AskQuery query;
}

/// Answers a question from the user's own records. Used by the chat and by
/// Quick add, so both answer the same way.
class AskService {
  AskService({
    required this.parser,
    required this.watchAccounts,
    required this.watchCategories,
    required this.watchActivities,
    required this.watchTransactions,
    required this.context,
    this.watchTimeEntries,
    this.watchHealth,
    this.searchDocuments,
    this.watchBudgets,
    this.watchGoals,
    this.watchMedicines,
    this.watchDoseLogs,
    this.readSteps,
  });

  final AskParser parser;
  final WatchAccounts watchAccounts;
  final WatchCategories watchCategories;
  final WatchActivityCategories watchActivities;
  final WatchTransactions watchTransactions;
  final UserContext context;
  final WatchTimeEntries? watchTimeEntries;
  final WatchHealthRecords? watchHealth;
  final SearchDocuments? searchDocuments;
  final WatchBudgets? watchBudgets;
  final WatchGoals? watchGoals;
  final WatchMedicines? watchMedicines;
  final WatchDoseLogs? watchDoseLogs;

  /// Reads the steps counted on this phone.
  final Future<StepLog> Function()? readSteps;

  /// True for a question that would otherwise read like a record to save
  /// ("can I buy shoes for 3000").
  bool isAdvice(String text) {
    final tool = parser.parse(text)?.tool;
    return tool == AskTool.canAfford ||
        tool == AskTool.monthForecast ||
        tool == AskTool.spendChange;
  }

  /// Words that name a whole category, never one thing.
  static const Set<String> _categoryWords = {
    'food',
    'grocery',
    'groceries',
    'transport',
    'rent',
    'bill',
    'bills',
    'shopping',
    'health',
    'education',
    'entertainment',
    'খাবার',
    'যাতায়াত',
    'বাজার',
    'ভাড়া',
    'বিল',
    'কেনাকাটা',
    'স্বাস্থ্য',
  };

  /// Turns a money question into one about a single thing, when the words name
  /// something in the user's own notes.
  AskQuery? _aboutAThing(
    String text,
    AskQuery? query,
    AskQuery? previous,
    List<Transaction> transactions,
    List<String> categoryNames,
  ) {
    final tool = query?.tool;
    if (tool != null &&
        tool != AskTool.expenseTotal &&
        tool != AskTool.itemSpend &&
        tool != AskTool.itemPrice) {
      return query;
    }
    final price = parser.asksPrice(text);
    final item = Purchases.find(
      text,
      transactions,
      skip: {..._categoryWords, for (final n in categoryNames) n.toLowerCase()},
    );
    if (item == null) {
      // A price question about something never bought gets "no record", not
      // the total of everything.
      if (price && tool == AskTool.expenseTotal && query?.category == null) {
        return const AskQuery(
          tool: AskTool.itemPrice,
          period: AskPeriod.allTime,
        );
      }
      return query;
    }
    if (price) {
      return AskQuery(
        tool: AskTool.itemPrice,
        period: AskPeriod.allTime,
        item: item,
      );
    }
    final period = parser.periodIn(text);
    final followsItem =
        previous?.tool == AskTool.itemSpend ||
        previous?.tool == AskTool.itemPrice;
    // Naming a thing ("rickshaw today") is not asking, unless the message
    // asks how much, or follows a question about another thing.
    if (tool == null && !followsItem && !parser.asksHowMuch(text)) return null;
    if (tool != AskTool.expenseTotal && followsItem && period == null) {
      return AskQuery(
        tool: previous!.tool,
        period: previous.period,
        item: item,
      );
    }
    return AskQuery(
      tool: AskTool.itemSpend,
      period: period ?? AskPeriod.thisMonth,
      item: item,
    );
  }

  /// Null when [text] is not a question the rules understand. With
  /// [previous], a short follow-up ("and last month?") is understood too.
  Future<AskReply?> answer(String text, {AskQuery? previous}) async {
    final categories = await watchCategories(includeArchived: true).first;
    final names = [
      for (final c in categories)
        if (c.name != null) c.name!,
    ];
    var query = parser.parse(text, categoryNames: names);
    if (query == null && previous != null) {
      query = parser.followUp(text, previous, categoryNames: names);
    }
    final transactions = await watchTransactions().first;
    query = _aboutAThing(text, query, previous, transactions, names);
    // A question about the documents, or one the rules do not understand,
    // is looked up in the documents before giving up.
    var hits = const <DocumentHit>[];
    if (query == null || query.tool == AskTool.searchDocuments) {
      hits = await searchDocuments?.call(text) ?? const [];
      if (query == null && hits.isEmpty) return null;
      query ??= const AskQuery(
        tool: AskTool.searchDocuments,
        period: AskPeriod.allTime,
      );
    }
    final clock = context.clock.value;
    const from = CalendarDay(2000, 1, 1);
    final today = clock.today();
    final accounts = await watchAccounts(includeArchived: true).first;
    final activities = await watchActivities().first;
    final entries = watchTimeEntries == null
        ? <TimeEntry>[]
        : await watchTimeEntries!(from, today).first;
    final health = watchHealth == null
        ? <HealthRecord>[]
        : await watchHealth!(
            clock.startOfDay(from),
            clock.startOfDay(today.addDays(1)),
          ).first;
    final result = AskExecutor(
      AskData(
        transactions: transactions,
        accounts: accounts,
        categories: categories,
        timeEntries: entries,
        activities: activities,
        health: health,
        clock: clock,
        weekStart: context.weekStart.value,
        currency: context.currency.value,
        documentHits: hits,
        budgets: watchBudgets == null ? const [] : await watchBudgets!().first,
        goals: watchGoals == null ? const [] : await watchGoals!().first,
        medicines: watchMedicines == null
            ? const []
            : await watchMedicines!().first,
        steps: readSteps == null ? null : await readSteps!(),
        doseLogs: watchDoseLogs == null
            ? const []
            : await watchDoseLogs!(from, today).first,
      ),
    ).run(query);
    final formatted = AskAnswerFormatter(
      language: currentLanguage(),
      currency: context.currency.value,
      today: today,
      dayOf: clock.dayOf,
      categories: categories,
      activities: activities,
    ).format(result);
    return AskReply(formatted, query);
  }
}
