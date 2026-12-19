import '../../../../app/edition.dart';
import '../../guardrails/domain/text_normalizer.dart';
import '../../models/domain/llm_engine.dart';
import 'clause_parser.dart';
import 'day_spread.dart';
import 'number_words.dart';
import 'quick_add_item.dart';
import 'quick_add_parser.dart';
import 'quick_add_prompt.dart';
import 'quick_lexicon.dart';
import 'segmenter.dart';

/// Understands a message and proposes records.
///
/// 1. Dart reads it first: numbers, days, accounts, clear keywords.
/// 2. Only a clause with numbers that the rules cannot place goes to the
///    model, one clause at a time.
/// 3. Whatever the model returns must use numbers that are in the user's own
///    text; anything else is dropped. Nothing is ever saved from here.
/// Kinds the Google Play edition does not record.
bool _isMedical(QuickAddKind kind) =>
    kind == QuickAddKind.bp ||
    kind == QuickAddKind.glucose ||
    kind == QuickAddKind.medicine;

class QuickAddService {
  QuickAddService({required this.lexicon, this.engine, this.ensureModel})
    : _clauses = ClauseParser(lexicon);

  final QuickLexicon lexicon;

  /// Null when no model is installed: the rules still work.
  final LlmEngine? engine;

  /// Asked once, only when a clause needs the model, so the model is never
  /// loaded for a message the rules understood.
  final Future<bool> Function()? ensureModel;
  final ClauseParser _clauses;

  /// How many clauses went to the model in the last call (for the eval).
  int modelCalls = 0;

  Future<QuickAddProposal> understand(
    String message,
    QuickAddContext context,
  ) async {
    modelCalls = 0;
    final cleaned = TextNormalizer.lower(TextNormalizer.normalize(message));
    // A question is for "Ask", never a record.
    if (cleaned.contains('?') || cleaned.contains('？')) {
      return const QuickAddProposal(
        items: [],
        questions: [],
        unclear: [],
        dropped: 0,
      );
    }

    final items = <ProposedItem>[];
    final questions = <IncompleteItem>[];
    final unclear = <String>[];
    var dropped = 0;
    var carriedDay = 0;

    void add(ProposedItem item, String clause) {
      // The Google Play edition records no blood pressure, sugar or medicine.
      if (!Edition.medical && _isMedical(item.kind)) {
        unclear.add(clause);
        return;
      }
      final missing = item.missing;
      if (missing.isEmpty) {
        items.add(item);
      } else {
        questions.add(IncompleteItem(item, missing));
      }
    }

    for (final clause in Segmenter.split(cleaned)) {
      final result = _clauses.parse(
        clause,
        accountNames: context.accounts,
        today: context.today,
      );
      final day = result.day ?? carriedDay;
      if (result.day != null) carriedDay = result.day!;

      if (result.understood) {
        final item = result.item!.copyWith(dayOffset: day);
        // "Last 2 days 20h": one record per day (a range names its own days).
        for (final part in DaySpread.apply(
          item,
          days: result.rangeDays,
          each: result.each,
        )) {
          add(part, clause);
        }
        continue;
      }
      // Nothing to record without a number.
      if (result.numbers.isEmpty) continue;

      final model = engine;
      if (model != null && !model.isLoaded && ensureModel != null) {
        await ensureModel!();
      }
      if (model == null || !model.isLoaded) {
        unclear.add(clause);
        continue;
      }
      modelCalls++;
      QuickAddProposal proposal;
      try {
        final answer = await model.complete(
          QuickAddPrompt.build(clause, context),
        );
        proposal = QuickAddParser.parse(answer);
      } on LlmEngineException {
        unclear.add(clause);
        continue;
      } on QuickAddParseException {
        unclear.add(clause);
        continue;
      }
      dropped += proposal.dropped;
      var kept = 0;
      for (final item in proposal.items) {
        if (_usesOnlyGivenNumbers(item, result.numbers)) {
          add(item.copyWith(dayOffset: day), clause);
          kept++;
        } else {
          dropped++;
        }
      }
      // A record the model found but could not finish is a question too.
      for (final q in proposal.questions) {
        if (_usesOnlyGivenNumbers(q.item, result.numbers)) {
          questions.add(
            IncompleteItem(q.item.copyWith(dayOffset: day), q.missing),
          );
          kept++;
        } else {
          dropped++;
        }
      }
      final offered = proposal.items.length + proposal.questions.length;
      if (kept == 0 && offered > 0) unclear.add(clause);
    }

    _joinPulse(items, questions);
    return QuickAddProposal(
      items: List.unmodifiable(items),
      questions: List.unmodifiable(questions),
      unclear: List.unmodifiable(unclear),
      dropped: dropped,
    );
  }

  /// "pulse 80" and "BP 140/90" are one reading: give the pulse to the
  /// pressure, and drop the lonely pulse.
  void _joinPulse(List<ProposedItem> items, List<IncompleteItem> questions) {
    final lone = questions
        .where(
          (q) =>
              q.item.kind == QuickAddKind.bp &&
              q.item.pulse != null &&
              q.item.systolic == null,
        )
        .toList();
    for (final q in lone) {
      final i = items.indexWhere(
        (e) => e.kind == QuickAddKind.bp && e.pulse == null,
      );
      if (i < 0) continue;
      final bp = items[i];
      items[i] = ProposedItem(
        kind: QuickAddKind.bp,
        systolic: bp.systolic,
        diastolic: bp.diastolic,
        pulse: q.item.pulse,
        dayOffset: bp.dayOffset,
        timeOfDay: bp.timeOfDay,
      );
      questions.remove(q);
    }
  }

  bool _near(num a, num b) => (a - b).abs() < 0.001;

  /// Every number the model gives must be one the user wrote.
  bool _usesOnlyGivenNumbers(ProposedItem i, List<double> given) {
    bool given1(num? v) => v == null || given.any((g) => _near(g, v));
    if (!given1(i.amount) ||
        !given1(i.value) ||
        !given1(i.km) ||
        !given1(i.systolic) ||
        !given1(i.diastolic) ||
        !given1(i.pulse)) {
      return false;
    }
    final m = i.minutes;
    if (m != null) {
      final direct = given.any((g) => _near(g, m) || _near(g * 60, m));
      var combined = false;
      for (final h in given) {
        for (final mm in given) {
          if (_near(h * 60 + mm, m)) combined = true;
        }
      }
      if (!direct && !combined) return false;
    }
    return true;
  }
}

/// Text ready for the rules: lower case, digits as 0-9, number words turned
/// into numbers. Exposed for tests.
String quickAddPrepare(String message) => NumberWords.convert(
  TextNormalizer.lower(TextNormalizer.normalize(message)),
);
