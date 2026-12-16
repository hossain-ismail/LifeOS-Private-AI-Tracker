import '../../../../shared/format/current_language.dart';
import '../../../../shared/time/user_clock.dart';
import '../../../documents/domain/document.dart';
import '../../../documents/domain/document_use_cases.dart';
import '../../../finance/domain/budget_use_cases.dart';
import '../../../finance/domain/finance_use_cases.dart';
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

  /// True for a question that would otherwise read like a record to save
  /// ("can I buy shoes for 3000").
  bool isAdvice(String text) {
    final tool = parser.parse(text)?.tool;
    return tool == AskTool.canAfford || tool == AskTool.monthForecast;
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
        transactions: await watchTransactions().first,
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
