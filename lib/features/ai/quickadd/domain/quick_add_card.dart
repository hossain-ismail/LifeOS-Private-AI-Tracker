import '../../../finance/domain/category.dart';
import '../../../finance/domain/transaction.dart';
import '../../../health/domain/health_record.dart';
import '../../../health/domain/medicine_rules.dart';
import '../../../time/domain/time_entry.dart';
import 'quick_add_item.dart';

/// What a card will save, as the same drafts the manual forms use.
sealed class CardDraft {
  const CardDraft();
}

class MoneyCardDraft extends CardDraft {
  const MoneyCardDraft(this.draft);
  final TransactionDraft draft;
}

class TransferCardDraft extends CardDraft {
  const TransferCardDraft(this.draft);
  final TransferDraft draft;
}

class TimeCardDraft extends CardDraft {
  const TimeCardDraft(this.draft);
  final TimeEntryDraft draft;
}

class HealthCardDraft extends CardDraft {
  const HealthCardDraft(this.record);
  final HealthRecord record;
}

/// "I took this dose": marks one scheduled dose as taken.
class DoseCardDraft extends CardDraft {
  const DoseCardDraft(this.dose);
  final Dose dose;
}

/// Something that stops a card from being saved until the user decides.
enum CardProblem {
  /// The user has no account to put this in.
  needsAccount,

  /// The message named an account the user does not have.
  unknownAccount,

  /// A transfer from and to the same account.
  sameAccount,

  /// Exercise with a distance but no time: we never guess how long.
  needsMinutes,

  /// No category of the right kind exists (the user archived them all).
  noCategory,

  /// The amount is too small to be a real amount.
  badAmount,

  /// A medicine that is not in the user's medicine list.
  unknownMedicine,

  /// A medicine with no scheduled times, so there is no dose to mark.
  noDoseSlot,
}

/// Something worth a second look, but the user may still save.
enum CardWarning { largeAmount, possibleDuplicate }

/// One proposed record, ready to show: what it will save, or why it cannot yet.
class QuickAddCard {
  const QuickAddCard({
    required this.source,
    required this.draft,
    this.problems = const [],
    this.warnings = const [],
    this.accountName,
    this.toAccountName,
    this.category,
    this.activity,
  });

  final ProposedItem source;

  /// Null when [problems] stop it.
  final CardDraft? draft;
  final List<CardProblem> problems;
  final List<CardWarning> warnings;

  /// The user's own names, for showing on the card.
  final String? accountName;
  final String? toAccountName;
  final Category? category;
  final ActivityCategory? activity;

  bool get canSave => draft != null && problems.isEmpty;
}

/// What the user decided on a card, overriding the first reading.
class CardChoices {
  const CardChoices({
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.minutes,
  });

  final String? accountId;
  final String? toAccountId;
  final String? categoryId;
  final int? minutes;
}
