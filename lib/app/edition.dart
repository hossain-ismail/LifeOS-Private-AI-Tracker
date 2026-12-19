import '../features/health/domain/health_record.dart';

/// Which edition of LifeOS this build is.
///
/// The Google Play edition leaves out the medical features (blood pressure,
/// blood sugar and heart-rate logs, and the medicine schedule) because Google
/// treats those as a "Medical" app, which needs an organization account.
/// Nothing is deleted: the code and the database tables stay, so the full app
/// on the main branch keeps working and the two can be merged.
///
/// The default here is "on" so every existing test and the full app behave as
/// before. `main()` of the Play branch turns it off unless the build says
/// `--dart-define=LIFEOS_MEDICAL=true`.
class Edition {
  const Edition._();

  /// Blood pressure, blood sugar, heart rate and medicines.
  static bool medical = true;

  static const Set<HealthKind> _medicalKinds = {
    HealthKind.bp,
    HealthKind.glucose,
    HealthKind.heartRate,
  };

  /// Whether this edition may record and show [kind].
  static bool allows(HealthKind kind) =>
      medical || !_medicalKinds.contains(kind);

  /// The first measurement to show when none is asked for.
  static HealthKind get firstKind =>
      medical ? HealthKind.bp : HealthKind.weight;
}
