import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../domain/medicine.dart';
import '../domain/medicine_rules.dart';

AppString foodRelationLabel(FoodRelation f) => switch (f) {
  FoodRelation.any => Strings.medFoodAny,
  FoodRelation.before => Strings.medFoodBefore,
  FoodRelation.after => Strings.medFoodAfter,
};

AppString doseStateLabel(DoseState s) => switch (s) {
  DoseState.upcoming => Strings.medStateUpcoming,
  DoseState.due => Strings.medStateDue,
  DoseState.taken => Strings.medStateTaken,
  DoseState.skipped => Strings.medStateSkipped,
  DoseState.missed => Strings.medStateMissed,
};

/// "Napa · 1 tablet", or just the name when there is no dose.
String medicineLine(Medicine m) =>
    m.dose.isEmpty ? m.name : '${m.name} · ${m.dose}';

String medicineErrorMessage(MedicineError e) => switch (e) {
  MedicineError.nameEmpty => Strings.medErrName.text,
  MedicineError.nameTooLong => Strings.medErrNameLong.withParams({
    'max': '${MedicineRules.maxNameLength}',
  }),
  MedicineError.doseTooLong => Strings.medErrDoseLong.withParams({
    'max': '${MedicineRules.maxDoseLength}',
  }),
  MedicineError.noTimes => Strings.medErrNoTimes.text,
  MedicineError.tooManyTimes => Strings.medErrTooMany.text,
  MedicineError.timeInvalid => Strings.medErrNoTimes.text,
  MedicineError.endBeforeStart => Strings.medErrDays.text,
  MedicineError.notFound => Strings.errSaveFailed.text,
};
