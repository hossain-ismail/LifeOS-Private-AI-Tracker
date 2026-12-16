import 'package:get/get.dart';

import '../../../../shared/format/current_language.dart';
import '../../../../shared/time/user_clock.dart';
import '../../../finance/domain/account.dart';
import '../../../finance/domain/category.dart';
import '../../../finance/domain/transaction.dart';
import '../../../health/domain/health_record.dart';
import '../../../time/domain/time_entry.dart';

import '../../../finance/domain/finance_use_cases.dart';
import '../../../finance/domain/transaction_use_cases.dart';
import '../../../finance/presentation/user_context.dart';
import '../../../health/domain/health_use_cases.dart';
import '../../../health/domain/medicine_use_cases.dart';
import '../../../time/domain/time_use_cases.dart';
import '../../ask/domain/ask_executor.dart';
import '../../ask/domain/ask_parser.dart';
import '../../ask/domain/ask_period.dart';
import '../../ask/domain/ask_query.dart';
import '../../../documents/domain/document.dart';
import '../../../documents/domain/document_use_cases.dart';
import '../../ask/presentation/ask_answer.dart';
import '../../guardrails/domain/chat_language.dart';
import '../../guardrails/domain/guardrail_pipeline.dart';
import '../../models/domain/llm_engine.dart';
import '../domain/quick_add_card.dart';
import '../domain/quick_add_item.dart';
import '../domain/quick_add_parser.dart';
import '../domain/quick_add_prompt.dart';
import '../domain/quick_add_resolver.dart';
import '../domain/quick_add_saver.dart';
import '../domain/quick_add_service.dart';
import '../domain/quick_lexicon.dart';

enum CardStatus { pending, saving, saved, failed }

/// A card on the screen and what happened to it.
class CardState {
  const CardState({
    required this.card,
    this.choices = const CardChoices(),
    this.status = CardStatus.pending,
    this.error,
  });

  final QuickAddCard card;
  final CardChoices choices;
  final CardStatus status;
  final Object? error;

  bool get canSave =>
      status != CardStatus.saved && status != CardStatus.saving && card.canSave;

  CardState copyWith({
    QuickAddCard? card,
    CardChoices? choices,
    CardStatus? status,
    Object? error,
    bool clearError = false,
  }) => CardState(
    card: card ?? this.card,
    choices: choices ?? this.choices,
    status: status ?? this.status,
    error: clearError ? null : (error ?? this.error),
  );
}

/// The Quick Add screen: a message goes through the guardrails, becomes
/// cards, and only the cards the user presses Save on are saved.
class QuickAddController extends GetxController {
  QuickAddController({
    required this.pipeline,
    required this.service,
    required this.lexicon,
    required this.engine,
    required this.watchAccounts,
    required this.watchCategories,
    required this.watchActivities,
    required this.watchMedicines,
    required this.watchTransactions,
    required this.saver,
    required this.context,
    this.askParser,
    this.watchTimeEntries,
    this.watchHealth,
    this.searchDocuments,
  });

  final GuardrailPipeline pipeline;
  final QuickAddService service;
  final QuickLexicon lexicon;
  final LlmEngine engine;
  final WatchAccounts watchAccounts;
  final WatchCategories watchCategories;
  final WatchActivityCategories watchActivities;
  final WatchMedicines watchMedicines;
  final WatchTransactions watchTransactions;
  final QuickAddSaver saver;
  final UserContext context;

  /// Answers questions about the user's own data (Ask). Null: Quick add only.
  final AskParser? askParser;
  final WatchTimeEntries? watchTimeEntries;
  final WatchHealthRecords? watchHealth;

  /// Looks in the documents the user saved. Null: no documents feature.
  final SearchDocuments? searchDocuments;

  /// How far back a repeat or an odd amount is looked for.
  static const int historyDays = 60;

  final RxBool busy = false.obs;
  final RxList<CardState> cards = <CardState>[].obs;
  final RxList<IncompleteItem> questions = <IncompleteItem>[].obs;
  final RxList<String> unclear = <String>[].obs;

  /// What the guardrails said (a greeting, a kind refusal, an emergency
  /// message...), or null.
  final Rxn<String> reply = Rxn<String>();
  final RxBool showTopics = false.obs;
  final RxBool searched = false.obs;

  /// The answer to a question about the user's data (Ask).
  final Rxn<AskAnswer> askAnswer = Rxn<AskAnswer>();

  /// A question mark was there, but the question was not understood.
  final RxBool notUnderstood = false.obs;
  final Rx<ChatLanguage> language = ChatLanguage.english.obs;

  /// The user's data as of the last message (for the pickers on a card).
  ResolveData? get data => _resolver?.data;

  final List<ChatLanguage> _recent = [];
  QuickAddResolver? _resolver;

  void _clear() {
    cards.clear();
    questions.clear();
    unclear.clear();
    reply.value = null;
    showTopics.value = false;
    searched.value = false;
    askAnswer.value = null;
    notUnderstood.value = false;
  }

  /// Runs a message. Nothing is saved.
  Future<void> submit(String text) async {
    final message = text.trim();
    if (message.isEmpty || busy.value) return;
    busy.value = true;
    try {
      _clear();
      final guard = pipeline.run(message, recent: _recent);
      _recent.insert(0, guard.language);
      if (_recent.length > 3) _recent.removeLast();
      language.value = guard.language;

      if (guard is GuardrailStop) {
        // "Out of scope" only means the words are not about money, time or
        // health. If they match something the user saved, show that.
        if (guard.kind == GuardrailKind.offTopic) {
          final hits = await searchDocuments?.call(message) ?? const [];
          if (hits.isNotEmpty) {
            askAnswer.value = AskAnswerFormatter.documents(hits);
            searched.value = true;
            return;
          }
        }
        reply.value = guard.reply;
        showTopics.value = guard.showTopics;
        searched.value = true;
        return;
      }
      guard as GuardrailContinue;
      reply.value = guard.greetingReply;

      final accounts = await watchAccounts(includeArchived: true).first;
      final categories = await watchCategories(includeArchived: true).first;
      final activities = await watchActivities().first;
      final medicines = await watchMedicines().first;
      final clock = context.clock.value;
      final since = clock.startOfDay(clock.today().addDays(-historyDays));
      final transactions = await watchTransactions(fromUtc: since).first;
      final data = ResolveData(
        accounts: accounts,
        categories: categories,
        activities: activities,
        medicines: medicines,
        currency: context.currency.value,
        clock: clock,
        lexicon: lexicon,
        recent: [
          for (final t in transactions)
            if (!t.isTransfer && t.categoryId != null)
              RecentMoney(
                amountMinor: t.amountMinor,
                day: clock.dayOf(t.occurredAt),
                type: t.type,
                categoryId: t.categoryId!,
              ),
        ],
      );
      _resolver = QuickAddResolver(data);

      final names = QuickAddContext(
        accounts: [
          for (final a in accounts)
            if (!a.archived) a.name,
        ],
        expenseCategories: [
          for (final c in categories)
            if (!c.archived && c.name != null) c.name!,
        ],
        activityCategories: [
          for (final c in activities)
            if (!c.archived && c.name != null) c.name!,
        ],
      );
      // A question mark means a question about the user's own data (Ask).
      final isQuestion = message.contains('?') || message.contains('\uFF1F');
      if (isQuestion) {
        final done = await _ask(
          guard.text,
          accounts,
          categories,
          activities,
          transactions,
          clock,
        );
        if (!done) notUnderstood.value = true;
        searched.value = true;
        return;
      }
      final QuickAddProposal proposal;
      try {
        proposal = await service.understand(guard.text, names);
      } on LlmEngineException {
        unclear.add(guard.text);
        searched.value = true;
        return;
      }
      cards.assignAll([
        for (final i in proposal.items) CardState(card: _resolver!.resolve(i)),
      ]);
      questions.assignAll(proposal.questions);
      unclear.assignAll(proposal.unclear);
      // No entries, but it may still be a clear question without a question mark.
      if (cards.isEmpty && questions.isEmpty && unclear.isEmpty) {
        await _ask(
          guard.text,
          accounts,
          categories,
          activities,
          transactions,
          clock,
        );
      }
      searched.value = true;
    } finally {
      busy.value = false;
    }
  }

  /// Answers [text] from the user's own records. False when it is not a
  /// question the rules understand.
  Future<bool> _ask(
    String text,
    List<Account> accounts,
    List<Category> categories,
    List<ActivityCategory> activities,
    List<Transaction> transactions,
    UserClock clock,
  ) async {
    final parser = askParser;
    if (parser == null) return false;
    var query = parser.parse(
      text,
      categoryNames: [
        for (final c in categories)
          if (c.name != null) c.name!,
      ],
    );
    // A question about the documents, or one the rules do not understand,
    // is looked up in the documents before giving up.
    var hits = const <DocumentHit>[];
    if (query == null || query.tool == AskTool.searchDocuments) {
      hits = await searchDocuments?.call(text) ?? const [];
      if (query == null && hits.isEmpty) return false;
      query ??= const AskQuery(
        tool: AskTool.searchDocuments,
        period: AskPeriod.allTime,
      );
    }
    const from = CalendarDay(2000, 1, 1);
    final today = clock.today();
    final entries = watchTimeEntries == null
        ? <TimeEntry>[]
        : await watchTimeEntries!(from, today).first;
    final health = watchHealth == null
        ? <HealthRecord>[]
        : await watchHealth!(
            clock.startOfDay(from),
            clock.startOfDay(today.addDays(1)),
          ).first;
    final data = AskData(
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
    );
    final result = AskExecutor(data).run(query);
    askAnswer.value = AskAnswerFormatter(
      language: currentLanguage(),
      currency: context.currency.value,
      today: today,
      dayOf: clock.dayOf,
      categories: categories,
      activities: activities,
    ).format(result);
    return true;
  }

  void _replace(int i, CardState s) => cards[i] = s;

  /// Saves one card (the user pressed Save on it).
  Future<void> save(int i) async {
    if (i < 0 || i >= cards.length) return;
    final s = cards[i];
    if (!s.canSave) return;
    _replace(i, s.copyWith(status: CardStatus.saving, clearError: true));
    try {
      final out = await saver.save(s.card);
      _replace(
        i,
        out.saved
            ? cards[i].copyWith(status: CardStatus.saved)
            : cards[i].copyWith(status: CardStatus.failed, error: out.error),
      );
    } catch (e) {
      _replace(i, cards[i].copyWith(status: CardStatus.failed, error: e));
    }
  }

  /// Saves every card that can be saved and has not been.
  Future<void> saveAll() async {
    for (var i = 0; i < cards.length; i++) {
      if (cards[i].canSave) await save(i);
    }
  }

  int get savableCount => cards.where((c) => c.canSave).length;
  int get savedCount => cards.where((c) => c.status == CardStatus.saved).length;

  /// Takes a card off the screen without saving it.
  void remove(int i) {
    if (i < 0 || i >= cards.length) return;
    if (cards[i].status == CardStatus.saving) return;
    cards.removeAt(i);
  }

  void removeQuestion(int i) {
    if (i >= 0 && i < questions.length) questions.removeAt(i);
  }

  void _choose(int i, CardChoices Function(CardChoices) change) {
    if (i < 0 || i >= cards.length || _resolver == null) return;
    final s = cards[i];
    if (s.status == CardStatus.saved || s.status == CardStatus.saving) return;
    final next = change(s.choices);
    _replace(
      i,
      s.copyWith(
        choices: next,
        card: _resolver!.resolve(s.card.source, choices: next),
        status: CardStatus.pending,
        clearError: true,
      ),
    );
  }

  void chooseAccount(int i, String accountId) => _choose(
    i,
    (c) => CardChoices(
      accountId: accountId,
      toAccountId: c.toAccountId,
      categoryId: c.categoryId,
      minutes: c.minutes,
    ),
  );
  void chooseToAccount(int i, String accountId) => _choose(
    i,
    (c) => CardChoices(
      accountId: c.accountId,
      toAccountId: accountId,
      categoryId: c.categoryId,
      minutes: c.minutes,
    ),
  );
  void chooseCategory(int i, String categoryId) => _choose(
    i,
    (c) => CardChoices(
      accountId: c.accountId,
      toAccountId: c.toAccountId,
      categoryId: categoryId,
      minutes: c.minutes,
    ),
  );
  void setMinutes(int i, int minutes) => _choose(
    i,
    (c) => CardChoices(
      accountId: c.accountId,
      toAccountId: c.toAccountId,
      categoryId: c.categoryId,
      minutes: minutes,
    ),
  );

  /// The user answered a question ("how much?"). The record becomes a card
  /// once nothing is missing.
  void answer(int i, QuickAddField field, {num? number, String? text}) {
    if (i < 0 || i >= questions.length || _resolver == null) return;
    final q = questions[i];
    if (!q.missing.contains(field)) return;
    final filled = q.item.fill(field, number: number, text: text);
    final stillMissing = filled.missing;
    questions.removeAt(i);
    if (stillMissing.isEmpty) {
      cards.add(CardState(card: _resolver!.resolve(filled)));
    } else {
      questions.insert(i, IncompleteItem(filled, stillMissing));
    }
  }

  /// The label and example for a topic button, in the language last used.
  ({String label, String example}) topic(Topic t) =>
      pipeline.topic(t, language.value);
}
