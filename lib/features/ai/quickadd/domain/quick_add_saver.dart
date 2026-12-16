import '../../../finance/domain/finance_rules.dart';
import '../../../finance/domain/transaction_use_cases.dart';
import '../../../health/domain/health_rules.dart';
import '../../../health/domain/health_use_cases.dart';
import '../../../health/domain/medicine.dart';
import '../../../health/domain/medicine_use_cases.dart';
import '../../../time/domain/time_rules.dart';
import '../../../time/domain/time_use_cases.dart';
import 'quick_add_card.dart';

/// The result of saving one card.
class SaveOutcome {
  const SaveOutcome.saved() : saved = true, error = null;
  const SaveOutcome.failed(this.error) : saved = false;

  final bool saved;

  /// The domain exception that refused it (a FinanceException,
  /// TimeException or HealthException), for the screen to explain.
  final Object? error;
}

/// Saves a confirmed card through the same use cases the manual forms use,
/// so every rule that protects a manual entry protects this one too.
///
/// It only saves a card that [QuickAddCard.canSave]; the user pressed Save.
class QuickAddSaver {
  const QuickAddSaver({
    required this.addTransaction,
    required this.addTransfer,
    required this.addTimeEntry,
    required this.addHealthRecord,
    required this.answerDose,
  });

  final AddTransaction addTransaction;
  final AddTransfer addTransfer;
  final AddTimeEntry addTimeEntry;
  final AddHealthRecord addHealthRecord;
  final AnswerDose answerDose;

  Future<SaveOutcome> save(QuickAddCard card) async {
    final draft = card.draft;
    if (!card.canSave || draft == null) {
      throw StateError('Only a card that can be saved may be saved.');
    }
    try {
      switch (draft) {
        case MoneyCardDraft():
          await addTransaction(draft.draft);
        case TransferCardDraft():
          await addTransfer(draft.draft);
        case TimeCardDraft():
          await addTimeEntry(draft.draft);
        case HealthCardDraft():
          await addHealthRecord(draft.record);
        case DoseCardDraft():
          await answerDose(draft.dose, DoseStatus.taken);
      }
      return const SaveOutcome.saved();
    } on FinanceException catch (e) {
      return SaveOutcome.failed(e);
    } on TimeException catch (e) {
      return SaveOutcome.failed(e);
    } on HealthException catch (e) {
      return SaveOutcome.failed(e);
    }
  }
}
