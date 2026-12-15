import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../../../shared/format/number_text.dart';
import '../domain/medicine.dart';
import '../domain/medicine_rules.dart';
import '../domain/medicine_use_cases.dart';
import '../domain/reminder_sync.dart';
import '../domain/reminders.dart';
import 'medicine_labels.dart';

/// The usual times for the 1+0+1 style of writing a prescription.
const int morningTime = 8 * 60;
const int noonTime = 14 * 60;
const int nightTime = 21 * 60;

/// State of the add / change medicine screen (S18).
class MedicineFormController extends GetxController {
  MedicineFormController({
    required this.addMedicine,
    required this.changeMedicine,
    required this.stopMedicine,
    required UserContext context,
    this.scheduler,
    this.reminders,
    this.editing,
    void Function()? onDone,
  }) : _context = context,
       _onDone = onDone ?? Get.back;

  final AddMedicine addMedicine;
  final ChangeMedicine changeMedicine;
  final StopMedicine stopMedicine;
  final UserContext _context;
  final ReminderScheduler? scheduler;
  final ReminderSync? reminders;
  final void Function() _onDone;

  final Medicine? editing;
  bool get isEditing => editing != null;

  UserClock get clock => _context.clock.value;

  late final TextEditingController nameField;
  late final TextEditingController doseField;
  late final TextEditingController daysField;

  final RxList<int> times = <int>[].obs;
  final Rx<FoodRelation> food = FoodRelation.any.obs;
  late final Rx<CalendarDay> start = clock.today().obs;
  final RxBool remind = true.obs;

  final RxMap<String, String> errors = <String, String>{}.obs;
  final RxBool isSaving = false.obs;

  /// True after saving when reminders were asked for but the phone does not
  /// allow notifications.
  final RxBool notificationsOff = false.obs;

  @override
  void onInit() {
    super.onInit();
    final m = editing;
    nameField = TextEditingController(text: m?.name ?? '');
    doseField = TextEditingController(text: m?.dose ?? '');
    daysField = TextEditingController();
    if (m != null) {
      times.assignAll(m.times);
      food.value = m.food;
      start.value = m.startDay;
      remind.value = m.remind;
      final end = m.endDay;
      if (end != null) {
        daysField.text =
            '${end.wallStart.difference(m.startDay.wallStart).inDays + 1}';
      }
    }
  }

  // ---- times ---------------------------------------------------------------

  bool has(int minutes) => times.contains(minutes);

  void toggleTime(int minutes) {
    if (times.contains(minutes)) {
      times.remove(minutes);
    } else {
      times
        ..add(minutes)
        ..sort();
    }
    errors.remove('times');
  }

  void addTime(int minutes) {
    if (!times.contains(minutes)) {
      times
        ..add(minutes)
        ..sort();
    }
    errors.remove('times');
  }

  void clearError(String key) => errors.remove(key);

  // ---- saving --------------------------------------------------------------

  /// The number of days typed, or null when empty; sets the error when it is
  /// not a whole number of 1 or more.
  int? _days() {
    final text = daysField.text.trim();
    if (text.isEmpty) return null;
    final parsed = AmountParser.parse(text, fractionDigits: 0);
    final n = parsed.minor;
    if (!parsed.isValid || n == null || n < 1 || n > 3650) {
      errors['days'] = Strings.medErrDays.text;
      return null;
    }
    return n;
  }

  String _fieldFor(MedicineError e) => switch (e) {
    MedicineError.nameEmpty || MedicineError.nameTooLong => 'name',
    MedicineError.doseTooLong => 'dose',
    MedicineError.noTimes ||
    MedicineError.tooManyTimes ||
    MedicineError.timeInvalid => 'times',
    MedicineError.endBeforeStart => 'days',
    _ => 'general',
  };

  Future<void> save() async {
    if (isSaving.value) return;
    errors.clear();
    notificationsOff.value = false;
    final days = _days();
    if (errors.isNotEmpty) return;
    final draft = MedicineDraft(
      name: nameField.text,
      dose: doseField.text,
      times: times.toList(),
      food: food.value,
      startDay: start.value,
      endDay: days == null ? null : start.value.addDays(days - 1),
      remind: remind.value,
    );
    isSaving.value = true;
    try {
      // Ask for permission when a reminder is wanted: at the moment the
      // user asks for it, never at launch.
      var granted = true;
      if (draft.remind && scheduler != null) {
        granted =
            await scheduler!.isAllowed() ||
            await scheduler!.requestPermission();
      }
      if (isEditing) {
        await changeMedicine(editing!.id, draft, today: clock.today());
      } else {
        await addMedicine(draft);
      }
      if (draft.remind && granted) await reminders?.resync(force: true);
      if (draft.remind && !granted) {
        // Saved, but say why no reminder will come.
        notificationsOff.value = true;
        return;
      }
      _onDone();
    } on MedicineException catch (e) {
      errors[_fieldFor(e.error)] = medicineErrorMessage(e.error);
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  /// Leaves the screen after the "notifications are off" note.
  void finish() => _onDone();

  Future<void> stop() async {
    final m = editing;
    if (m == null || isSaving.value) return;
    isSaving.value = true;
    try {
      await stopMedicine(m.id, today: clock.today());
      _onDone();
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    nameField.dispose();
    doseField.dispose();
    daysField.dispose();
    super.onClose();
  }
}
