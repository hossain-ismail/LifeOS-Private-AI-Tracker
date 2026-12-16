import '../../../../app/translations/app_string.dart';
import '../../../../app/translations/strings.dart';
import '../../../../shared/format/current_language.dart';
import '../../../../shared/format/date_text.dart';
import '../../../../shared/format/duration_text.dart';
import '../../../../shared/format/number_text.dart';
import '../../../../shared/time/user_clock.dart';
import '../../../finance/presentation/finance_labels.dart';
import '../../../health/domain/health_record.dart';
import '../../../health/presentation/health_labels.dart';
import '../../../profile/domain/app_language.dart';
import '../../../profile/domain/currency.dart';
import '../../../time/presentation/time_labels.dart';
import '../domain/quick_add_card.dart';
import '../domain/quick_add_item.dart';

/// Texts for the Quick add screen.
class QuickAddLabels {
  const QuickAddLabels._();

  static String kind(QuickAddKind k) => switch (k) {
    QuickAddKind.expense => Strings.quickKindExpense.text,
    QuickAddKind.income => Strings.quickKindIncome.text,
    QuickAddKind.transfer => Strings.quickKindTransfer.text,
    QuickAddKind.time => Strings.quickKindTime.text,
    QuickAddKind.medicine => Strings.quickKindMedicine.text,
    QuickAddKind.sleep => kindLabel(HealthKind.sleep).text,
    QuickAddKind.bp => kindLabel(HealthKind.bp).text,
    QuickAddKind.glucose => kindLabel(HealthKind.glucose).text,
    QuickAddKind.weight => kindLabel(HealthKind.weight).text,
    QuickAddKind.exercise => kindLabel(HealthKind.exercise).text,
  };

  /// "Today" or "3 days ago"; further back than a week, the date itself, so a
  /// written date can be checked before saving.
  static String day(int offset, CalendarDay today) {
    if (offset < -7) {
      return DateText.dayMonth(today.addDays(offset), today, currentLanguage());
    }
    if (offset == 0) return Strings.moneyToday.text;
    if (offset == -1) return Strings.moneyYesterday.text;
    return Strings.quickDaysAgo.withParams({
      'n': NumberText.digits('${-offset}', currentLanguage()),
    });
  }

  static AppString problem(CardProblem p) => switch (p) {
    CardProblem.needsAccount => Strings.quickProbNeedsAccount,
    CardProblem.unknownAccount => Strings.quickProbUnknownAccount,
    CardProblem.sameAccount => Strings.quickProbSameAccount,
    CardProblem.needsMinutes => Strings.quickProbNeedsMinutes,
    CardProblem.badAmount => Strings.quickProbBadAmount,
    CardProblem.unknownMedicine => Strings.quickProbUnknownMedicine,
    CardProblem.noDoseSlot => Strings.quickProbNoSlot,
    CardProblem.noCategory => Strings.quickProbNoCategory,
  };

  static AppString warning(CardWarning w) => switch (w) {
    CardWarning.largeAmount => Strings.quickWarnLarge,
    CardWarning.possibleDuplicate => Strings.quickWarnRepeat,
  };

  static AppString question(QuickAddField f) => switch (f) {
    QuickAddField.amount => Strings.quickAskAmount,
    QuickAddField.minutes => Strings.quickAskMinutes,
    QuickAddField.value => Strings.quickAskValue,
    QuickAddField.systolic => Strings.quickAskSystolic,
    QuickAddField.diastolic => Strings.quickAskDiastolic,
    QuickAddField.what => Strings.quickAskWhat,
    QuickAddField.account || QuickAddField.toAccount => Strings.quickAskAccount,
  };

  /// The big line of a card: the amount, the duration, the reading.
  static String headline(
    QuickAddCard card,
    Currency currency,
    AppLanguage language,
  ) {
    final d = card.draft;
    String digits(Object n) => NumberText.digits('$n', language);
    String hundredths(int x) =>
        NumberText.decimal(x / 100, language: language, group: false);
    final src = card.source;
    switch (d) {
      case MoneyCardDraft():
        return NumberText.money(
          d.draft.amountMinor,
          currency,
          language: language,
        );
      case TransferCardDraft():
        return NumberText.money(
          d.draft.amountMinor,
          currency,
          language: language,
        );
      case TimeCardDraft():
        return DurationText.format(d.draft.minutes, language);
      case DoseCardDraft():
        return d.dose.medicine.name;
      case HealthCardDraft():
        return switch (d.record) {
          final BpRecord r =>
            '${digits(r.systolic)}/${digits(r.diastolic)}${r.pulse == null ? '' : ' · ${Strings.quickPulse.text} ${digits(r.pulse!)}'}',
          final GlucoseRecord r =>
            '${hundredths(r.valueX100)} ${glucoseUnitText(r.unit)}',
          final MetricRecord r =>
            '${hundredths(r.valueX100)} ${Strings.unitKg.text}',
          final SleepRecord r => DurationText.format(r.minutes, language),
          final ExerciseRecord r =>
            '${DurationText.format(r.minutes, language)}${r.distanceX100 == null ? '' : ' · ${hundredths(r.distanceX100!)} ${Strings.quickUnitKm.text}'}',
        };
      case null:
        // Not ready: show what was understood.
        final bits = <String>[
          if (src.amount != null)
            NumberText.decimal(src.amount!, language: language),
          if (src.minutes != null) DurationText.format(src.minutes!, language),
          if (src.km != null)
            '${NumberText.decimal(src.km!, language: language)} ${Strings.quickUnitKm.text}',
        ];
        return bits.join(' · ');
    }
  }

  /// Smaller lines under the headline.
  static List<String> details(
    QuickAddCard card,
    AppLanguage language,
    CalendarDay today,
  ) {
    final d = card.draft;
    final out = <String>[];
    final src = card.source;
    switch (d) {
      case MoneyCardDraft():
        if (d.draft.note != null) out.add(d.draft.note!);
        if (card.category != null) out.add(categoryLabel(card.category!));
        if (card.accountName != null) out.add(card.accountName!);
      case TransferCardDraft():
        out.add('${card.accountName} → ${card.toAccountName}');
      case TimeCardDraft():
        if (d.draft.topic.isNotEmpty) out.add(d.draft.topic);
        if (card.activity != null) out.add(activityLabel(card.activity!));
      case DoseCardDraft():
        out.add(clockText(d.dose.slot, language));
      case HealthCardDraft():
        final r = d.record;
        if (r is ExerciseRecord) out.add(exerciseLabel(r.activity).text);
        if (r is GlucoseRecord) out.add(contextLabel(r.context).text);
      case null:
        if (src.what != null) out.add(src.what!);
    }
    out.add(day(src.dayOffset, today));
    return out;
  }
}
