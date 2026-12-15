import 'health_record.dart';

/// Numbers worked out from records. Whole-number arithmetic, rounded half up.
abstract class HealthMath {
  /// Body mass index in hundredths, from weight in hundredths of kg and
  /// height in hundredths of cm: kg / m². Null when either is missing.
  static int? bmiX100(int? weightX100, int? heightX100) {
    if (weightX100 == null || heightX100 == null) return null;
    if (weightX100 <= 0 || heightX100 <= 0) return null;
    // kg/m² = (W/100) / ((H/10000)²) = W * 1e6 / H²; in hundredths: 1e8.
    final denominator = heightX100 * heightX100;
    return (weightX100 * 100000000 * 2 + denominator) ~/ (2 * denominator);
  }

  /// A typical effort for an activity, in tenths of a MET (3.5 is 35). These
  /// are public reference values, used only for an estimate.
  static int metTenths(Activity activity) => switch (activity) {
    Activity.walking => 35,
    Activity.running => 83,
    Activity.cycling => 75,
    Activity.swimming => 60,
    Activity.gym => 50,
    Activity.yoga => 25,
    Activity.other => 40,
  };

  /// Light effort counts for less than the typical, vigorous for more.
  static int intensityPercent(Intensity i) => switch (i) {
    Intensity.light => 80,
    Intensity.moderate => 100,
    Intensity.vigorous => 120,
  };

  /// An estimate of calories burned: MET x weight (kg) x hours. Null when no
  /// weight is known.
  static int? estimatedCalories({
    required Activity activity,
    required Intensity intensity,
    required int minutes,
    required int? weightX100,
  }) {
    if (weightX100 == null || weightX100 <= 0 || minutes <= 0) return null;
    // tenthsMET/10 * (W/100) * (minutes/60) * (percent/100)
    final numerator =
        metTenths(activity) *
        weightX100 *
        minutes *
        intensityPercent(intensity);
    const denominator = 10 * 100 * 60 * 100;
    return (numerator * 2 + denominator) ~/ (2 * denominator);
  }

  /// Glucose in hundredths of [unit], converting from the unit it was typed in.
  static int glucoseIn(GlucoseRecord r, GlucoseUnit unit) {
    if (r.unit == unit) return r.valueX100;
    final mg = glucoseMgDlX100(r);
    // mg/dL to mmol/L: divide by 18.016, rounded half up.
    return unit == GlucoseUnit.mgdl ? mg : (mg * 1000 + 9008) ~/ 18016;
  }

  /// Glucose in hundredths of mg/dL, whatever unit it was typed in (1 mmol/L
  /// is 18.016 mg/dL), so records in different units can be compared.
  static int glucoseMgDlX100(GlucoseRecord r) => r.unit == GlucoseUnit.mgdl
      ? r.valueX100
      : (r.valueX100 * 18016 + 500) ~/ 1000;
}
