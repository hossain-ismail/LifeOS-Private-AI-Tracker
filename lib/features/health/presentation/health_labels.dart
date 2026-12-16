import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/app_language.dart';
import '../domain/health_math.dart';
import '../domain/health_record.dart';
import '../domain/health_rules.dart';

AppString kindLabel(HealthKind k) => switch (k) {
  HealthKind.bp => Strings.healthKindBp,
  HealthKind.glucose => Strings.healthKindGlucose,
  HealthKind.weight => Strings.healthKindWeight,
  HealthKind.height => Strings.healthKindHeight,
  HealthKind.heartRate => Strings.healthKindHeartRate,
  HealthKind.sleep => Strings.healthKindSleep,
  HealthKind.exercise => Strings.healthKindExercise,
};

IconData kindIcon(HealthKind k) => switch (k) {
  HealthKind.bp => Icons.monitor_heart_outlined,
  HealthKind.glucose => Icons.water_drop_outlined,
  HealthKind.weight => Icons.monitor_weight_outlined,
  HealthKind.height => Icons.height,
  HealthKind.heartRate => Icons.favorite_border,
  HealthKind.sleep => Icons.bedtime_outlined,
  HealthKind.exercise => Icons.directions_run,
};

Color kindColor(HealthKind k) => switch (k) {
  HealthKind.bp => AppColors.danger,
  HealthKind.glucose => AppColors.indigo,
  HealthKind.weight => AppColors.amber,
  HealthKind.height => AppColors.amber,
  HealthKind.heartRate => const Color(0xFFC2185B),
  HealthKind.sleep => const Color(0xFF6D5DF6),
  HealthKind.exercise => AppColors.primary,
};

AppString contextLabel(GlucoseContext c) => switch (c) {
  GlucoseContext.fasting => Strings.healthCtxFasting,
  GlucoseContext.postMeal => Strings.healthCtxPostMeal,
  GlucoseContext.random => Strings.healthCtxRandom,
};

AppString exerciseLabel(Activity a) => switch (a) {
  Activity.walking => Strings.healthActWalking,
  Activity.running => Strings.healthActRunning,
  Activity.cycling => Strings.healthActCycling,
  Activity.swimming => Strings.healthActSwimming,
  Activity.gym => Strings.healthActGym,
  Activity.yoga => Strings.healthActYoga,
  Activity.other => Strings.healthActOther,
};

AppString intensityLabel(Intensity i) => switch (i) {
  Intensity.light => Strings.healthIntLight,
  Intensity.moderate => Strings.healthIntModerate,
  Intensity.vigorous => Strings.healthIntVigorous,
};

/// Unit symbols are the same in every language, so they are not translated.
String glucoseUnitText(GlucoseUnit u) =>
    u == GlucoseUnit.mgdl ? 'mg/dL' : 'mmol/L';

/// A number kept in hundredths, as text: 7250 is "72.50", 7200 is "72".
String hundredths(int x100, AppLanguage language) =>
    NumberText.plainAmount(x100, 2, language: language);

/// Minutes since midnight as "2:30 PM", with the language's digits.
/// Midnight is 12:00 AM and noon is 12:00 PM.
String clockText(int minutesOfDay, AppLanguage language) {
  final hour = minutesOfDay ~/ 60;
  final shown = hour % 12 == 0 ? 12 : hour % 12;
  final minute = (minutesOfDay % 60).toString().padLeft(2, '0');
  return '${NumberText.digits('$shown:$minute', language)} '
      '${hour < 12 ? 'AM' : 'PM'}';
}

/// The headline number of a record: "120/80", "95 mg/dL", "72.50 kg"...
String recordValue(HealthRecord r, AppLanguage language) => switch (r) {
  BpRecord() => NumberText.digits('${r.systolic}/${r.diastolic}', language),
  GlucoseRecord() =>
    '${hundredths(r.valueX100, language)} ${glucoseUnitText(r.unit)}',
  MetricRecord() => switch (r.metric) {
    HealthKind.weight => '${hundredths(r.valueX100, language)} kg',
    HealthKind.height => '${hundredths(r.valueX100, language)} cm',
    _ => '${hundredths(r.valueX100, language)} bpm',
  },
  SleepRecord() => DurationText.format(r.minutes, language),
  ExerciseRecord() =>
    '${exerciseLabel(r.activity).text} · '
        '${DurationText.format(r.minutes, language)}',
};

/// A second line for a record, or null. [weightX100] lets an exercise with no
/// typed calories show an estimate.
String? recordDetail(HealthRecord r, AppLanguage language, {int? weightX100}) {
  switch (r) {
    case BpRecord():
      final p = r.pulse;
      return p == null ? null : '${NumberText.digits('$p', language)} bpm';
    case GlucoseRecord():
      return contextLabel(r.context).text;
    case MetricRecord():
      return null;
    case SleepRecord():
      final q = r.quality;
      return q == null
          ? null
          : '${NumberText.digits('$q', language)}/${NumberText.digits('5', language)}';
    case ExerciseRecord():
      final parts = <String>[];
      final d = r.distanceX100;
      if (d != null) parts.add('${hundredths(d, language)} km');
      final given = r.caloriesGiven;
      if (given != null) {
        parts.add('${NumberText.digits('$given', language)} kcal');
      } else {
        final est = HealthMath.estimatedCalories(
          activity: r.activity,
          intensity: r.intensity,
          minutes: r.minutes,
          weightX100: weightX100,
        );
        if (est != null) {
          parts.add(
            Strings.healthEstimate.withParams({
              'kcal': NumberText.digits('$est', language),
            }),
          );
        }
      }
      return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// The words for a refused record.
String healthErrorMessage(HealthError e) => switch (e) {
  HealthError.bpOrder => Strings.healthErrBpOrder.text,
  HealthError.sleepOrder => Strings.healthErrSleepSame.text,
  HealthError.sleepTooLong => Strings.healthErrRange.text,
  HealthError.futureTime => Strings.healthErrFuture.text,
  HealthError.noteTooLong => Strings.errNoteTooLong.withParams({
    'max': '${HealthRules.maxNoteLength}',
  }),
  HealthError.notFound => Strings.errSaveFailed.text,
  _ => Strings.healthErrRange.text,
};
