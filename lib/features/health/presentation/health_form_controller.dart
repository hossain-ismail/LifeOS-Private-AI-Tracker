import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../../time/domain/duration_parser.dart';
import '../../time/presentation/time_labels.dart';
import '../domain/health_record.dart';
import '../domain/health_rules.dart';
import '../domain/health_use_cases.dart';
import 'health_labels.dart';

/// State of the add / change health record screen (S16). One screen, with the
/// fields that belong to the [kind].
class HealthFormController extends GetxController {
  HealthFormController({
    required this.kind,
    required this.addRecord,
    required this.updateRecord,
    required this.deleteRecord,
    required UserContext context,
    this.editing,
    void Function()? onDone,
  }) : _context = context,
       _onDone = onDone ?? Get.back;

  final HealthKind kind;
  final AddHealthRecord addRecord;
  final UpdateHealthRecord updateRecord;
  final DeleteHealthRecord deleteRecord;
  final UserContext _context;
  final void Function() _onDone;

  /// The record being changed, or null when adding.
  final HealthRecord? editing;
  bool get isEditing => editing != null;

  UserClock get clock => _context.clock.value;

  /// The text boxes, by name: systolic, diastolic, pulse, value, duration,
  /// distance, calories, note.
  final Map<String, TextEditingController> fields = {};

  TextEditingController field(String key) =>
      fields.putIfAbsent(key, () => TextEditingController());

  late final Rx<CalendarDay> day = clock.today().obs;
  late final RxInt timeMinutes = clock.minutesOfDay(clock.now()).obs;

  // Sleep: the day is the day of waking up.
  final RxInt bedMinutes = (23 * 60).obs;
  final RxInt wakeMinutes = (7 * 60).obs;
  final Rxn<int> quality = Rxn<int>();

  final Rx<GlucoseUnit> glucoseUnit = GlucoseUnit.mgdl.obs;
  final Rx<GlucoseContext> glucoseContext = GlucoseContext.fasting.obs;
  final Rx<Activity> activity = Activity.walking.obs;
  final Rx<Intensity> intensity = Intensity.moderate.obs;

  /// Messages under the fields, by name (plus `time` and `general`).
  final RxMap<String, String> errors = <String, String>{}.obs;
  final RxBool isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    final r = editing;
    if (r == null) return;
    final language = currentLanguage();
    field('note').text = r.note ?? '';
    day.value = clock.dayOf(r.recordedAt);
    timeMinutes.value = clock.minutesOfDay(r.recordedAt);
    switch (r) {
      case BpRecord():
        field('systolic').text = '${r.systolic}';
        field('diastolic').text = '${r.diastolic}';
        field('pulse').text = r.pulse == null ? '' : '${r.pulse}';
      case GlucoseRecord():
        field('value').text = hundredths(r.valueX100, language);
        glucoseUnit.value = r.unit;
        glucoseContext.value = r.context;
      case MetricRecord():
        field('value').text = hundredths(r.valueX100, language);
      case SleepRecord():
        bedMinutes.value = clock.minutesOfDay(r.startAt);
        wakeMinutes.value = clock.minutesOfDay(r.endAt);
        quality.value = r.quality;
      case ExerciseRecord():
        field('duration').text = DurationText.format(r.minutes, language);
        field('distance').text = r.distanceX100 == null
            ? ''
            : hundredths(r.distanceX100!, language);
        field('calories').text = r.caloriesGiven == null
            ? ''
            : '${r.caloriesGiven}';
        activity.value = r.activity;
        intensity.value = r.intensity;
    }
  }

  void clearError(String key) {
    if (errors.containsKey(key)) errors.remove(key);
  }

  // ---- reading what was typed ---------------------------------------------

  /// A whole number, or null; sets [key]'s error when it is not one. Empty is
  /// an error unless [optional].
  int? _whole(String key, {bool optional = false}) {
    final text = field(key).text.trim();
    if (text.isEmpty) {
      if (!optional) errors[key] = Strings.healthErrNumber.text;
      return null;
    }
    final parsed = AmountParser.parse(text, fractionDigits: 0);
    if (!parsed.isValid) {
      errors[key] = Strings.healthErrNumber.text;
      return null;
    }
    return parsed.minor;
  }

  /// A number with up to two decimals, in hundredths.
  int? _hundredths(String key, {bool optional = false}) {
    final text = field(key).text.trim();
    if (text.isEmpty) {
      if (!optional) errors[key] = Strings.healthErrNumber.text;
      return null;
    }
    final parsed = AmountParser.parse(text);
    if (!parsed.isValid) {
      errors[key] = Strings.healthErrNumber.text;
      return null;
    }
    return parsed.minor;
  }

  String? get _note {
    final t = field('note').text.trim();
    return t.isEmpty ? null : t;
  }

  /// Builds the record from the form, or null (with errors set) when
  /// something typed cannot be read.
  HealthRecord? _build() {
    final id = editing?.id ?? '';
    final recordedAt = clock.momentAt(day.value, timeMinutes.value);
    switch (kind) {
      case HealthKind.bp:
        final s = _whole('systolic');
        final d = _whole('diastolic');
        final p = _whole('pulse', optional: true);
        if (errors.isNotEmpty) return null;
        return BpRecord(
          id: id,
          recordedAt: recordedAt,
          note: _note,
          systolic: s!,
          diastolic: d!,
          pulse: p,
        );
      case HealthKind.glucose:
        final v = _hundredths('value');
        if (v == null) return null;
        return GlucoseRecord(
          id: id,
          recordedAt: recordedAt,
          note: _note,
          valueX100: v,
          unit: glucoseUnit.value,
          context: glucoseContext.value,
        );
      case HealthKind.weight:
      case HealthKind.height:
        final v = _hundredths('value');
        if (v == null) return null;
        return MetricRecord(
          id: id,
          recordedAt: recordedAt,
          note: _note,
          metric: kind,
          valueX100: v,
        );
      case HealthKind.heartRate:
        final v = _whole('value');
        if (v == null) return null;
        return MetricRecord(
          id: id,
          recordedAt: recordedAt,
          note: _note,
          metric: kind,
          valueX100: v * 100,
        );
      case HealthKind.sleep:
        // The day is the day of waking. Going to bed at or after the wake
        // time means the evening before.
        if (bedMinutes.value == wakeMinutes.value) {
          errors['bed'] = Strings.healthErrSleepSame.text;
          return null;
        }
        final wake = clock.momentAt(day.value, wakeMinutes.value);
        final bedDay = bedMinutes.value >= wakeMinutes.value
            ? day.value.addDays(-1)
            : day.value;
        return SleepRecord(
          id: id,
          note: _note,
          startAt: clock.momentAt(bedDay, bedMinutes.value),
          endAt: wake,
          quality: quality.value,
        );
      case HealthKind.exercise:
        final parsed = DurationParser.parse(field('duration').text);
        if (!parsed.isValid) {
          errors['duration'] = durationErrorText(parsed.error!).text;
        }
        final distance = _hundredths('distance', optional: true);
        final calories = _whole('calories', optional: true);
        if (errors.isNotEmpty) return null;
        return ExerciseRecord(
          id: id,
          recordedAt: recordedAt,
          note: _note,
          activity: activity.value,
          minutes: parsed.minutes!,
          intensity: intensity.value,
          distanceX100: distance,
          caloriesGiven: calories,
        );
    }
  }

  String _fieldFor(HealthError e) => switch (e) {
    HealthError.systolicRange || HealthError.bpOrder => 'systolic',
    HealthError.diastolicRange => 'diastolic',
    HealthError.pulseRange => 'pulse',
    HealthError.glucoseRange ||
    HealthError.weightRange ||
    HealthError.heightRange ||
    HealthError.heartRateRange => 'value',
    HealthError.sleepOrder || HealthError.sleepTooLong => 'bed',
    HealthError.durationRange => 'duration',
    HealthError.distanceRange => 'distance',
    HealthError.caloriesRange => 'calories',
    HealthError.noteTooLong => 'note',
    HealthError.futureTime => 'time',
    _ => 'general',
  };

  Future<void> save() async {
    if (isSaving.value) return;
    errors.clear();
    final record = _build();
    if (record == null) return;
    isSaving.value = true;
    try {
      if (isEditing) {
        await updateRecord(record);
      } else {
        await addRecord(record);
      }
      _onDone();
    } on HealthException catch (e) {
      errors[_fieldFor(e.error)] = healthErrorMessage(e.error);
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> delete() async {
    final r = editing;
    if (r == null || isSaving.value) return;
    isSaving.value = true;
    try {
      await deleteRecord(r.kind, r.id);
      _onDone();
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.onClose();
  }
}
