import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/health/domain/health_math.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/health_rules.dart';

final now = DateTime.utc(2026, 12, 13, 10);

BpRecord bp(int s, int d, {int? pulse, DateTime? at, String? note}) => BpRecord(
  id: '',
  recordedAt: at ?? now,
  note: note,
  systolic: s,
  diastolic: d,
  pulse: pulse,
);

GlucoseRecord glucose(int x100, GlucoseUnit u) => GlucoseRecord(
  id: '',
  recordedAt: now,
  note: null,
  valueX100: x100,
  unit: u,
  context: GlucoseContext.fasting,
);

MetricRecord metric(HealthKind k, int x100) => MetricRecord(
  id: '',
  recordedAt: now,
  note: null,
  metric: k,
  valueX100: x100,
);

SleepRecord sleep(DateTime start, DateTime end, {int? q}) =>
    SleepRecord(id: '', note: null, startAt: start, endAt: end, quality: q);

ExerciseRecord exercise({int minutes = 30, int? distance, int? calories}) =>
    ExerciseRecord(
      id: '',
      recordedAt: now,
      note: null,
      activity: Activity.walking,
      minutes: minutes,
      intensity: Intensity.moderate,
      distanceX100: distance,
      caloriesGiven: calories,
    );

HealthError? problem(HealthRecord r) => HealthRules.problem(r, now);

void main() {
  group('blood pressure', () {
    test('usual values are fine, the edges too', () {
      expect(problem(bp(120, 80)), isNull);
      expect(problem(bp(50, 30, pulse: 20)), isNull);
      expect(problem(bp(300, 200, pulse: 250)), isNull);
    });

    test('a slip of the finger is caught', () {
      expect(problem(bp(49, 30)), HealthError.systolicRange);
      expect(problem(bp(301, 80)), HealthError.systolicRange);
      expect(problem(bp(120, 29)), HealthError.diastolicRange);
      expect(problem(bp(250, 201)), HealthError.diastolicRange);
      expect(problem(bp(120, 80, pulse: 19)), HealthError.pulseRange);
      expect(problem(bp(120, 80, pulse: 251)), HealthError.pulseRange);
    });

    test('the top number must be bigger than the bottom', () {
      expect(problem(bp(80, 80)), HealthError.bpOrder);
      expect(problem(bp(70, 90)), HealthError.bpOrder);
      expect(problem(bp(81, 80)), isNull);
    });
  });

  group('glucose, in either unit', () {
    test('mg/dL: 10 to 1000', () {
      expect(problem(glucose(9900, GlucoseUnit.mgdl)), isNull);
      expect(problem(glucose(1000, GlucoseUnit.mgdl)), isNull);
      expect(problem(glucose(100000, GlucoseUnit.mgdl)), isNull);
      expect(problem(glucose(999, GlucoseUnit.mgdl)), HealthError.glucoseRange);
      expect(
        problem(glucose(100001, GlucoseUnit.mgdl)),
        HealthError.glucoseRange,
      );
    });

    test('mmol/L: 0.5 to 55, so "95" typed in mmol is refused', () {
      expect(problem(glucose(550, GlucoseUnit.mmol)), isNull);
      expect(problem(glucose(50, GlucoseUnit.mmol)), isNull);
      expect(problem(glucose(5500, GlucoseUnit.mmol)), isNull);
      expect(problem(glucose(49, GlucoseUnit.mmol)), HealthError.glucoseRange);
      expect(
        problem(glucose(9500, GlucoseUnit.mmol)),
        HealthError.glucoseRange,
      );
    });

    test('the two units compare: 5.5 mmol/L is about 99.09 mg/dL', () {
      expect(HealthMath.glucoseMgDlX100(glucose(550, GlucoseUnit.mmol)), 9909);
      expect(HealthMath.glucoseMgDlX100(glucose(9500, GlucoseUnit.mgdl)), 9500);
    });
  });

  group('weight, height, heart rate', () {
    test('weight 1 to 500 kg', () {
      expect(problem(metric(HealthKind.weight, 7250)), isNull);
      expect(problem(metric(HealthKind.weight, 100)), isNull);
      expect(problem(metric(HealthKind.weight, 50000)), isNull);
      expect(problem(metric(HealthKind.weight, 99)), HealthError.weightRange);
      expect(
        problem(metric(HealthKind.weight, 50001)),
        HealthError.weightRange,
      );
    });

    test('height 30 to 272 cm', () {
      expect(problem(metric(HealthKind.height, 17500)), isNull);
      expect(problem(metric(HealthKind.height, 3000)), isNull);
      expect(problem(metric(HealthKind.height, 27200)), isNull);
      expect(problem(metric(HealthKind.height, 2999)), HealthError.heightRange);
      expect(
        problem(metric(HealthKind.height, 27201)),
        HealthError.heightRange,
      );
    });

    test('heart rate 20 to 250', () {
      expect(problem(metric(HealthKind.heartRate, 7200)), isNull);
      expect(
        problem(metric(HealthKind.heartRate, 1999)),
        HealthError.heartRateRange,
      );
      expect(
        problem(metric(HealthKind.heartRate, 25001)),
        HealthError.heartRateRange,
      );
    });
  });

  group('sleep', () {
    final start = DateTime.utc(2026, 12, 12, 17); // 23:00 in Dhaka
    final end = DateTime.utc(2026, 12, 13, 1);

    test('a night is fine', () {
      expect(problem(sleep(start, end, q: 4)), isNull);
      expect(problem(sleep(start, end)), isNull);
    });

    test('waking before falling asleep, or at the same moment', () {
      expect(problem(sleep(end, start)), HealthError.sleepOrder);
      expect(problem(sleep(start, start)), HealthError.sleepOrder);
    });

    test('more than 24 hours', () {
      final long = DateTime.utc(2026, 12, 13, 8);
      expect(
        problem(sleep(long.subtract(const Duration(hours: 24)), long)),
        isNull,
      );
      expect(
        problem(
          sleep(long.subtract(const Duration(hours: 24, minutes: 1)), long),
        ),
        HealthError.sleepTooLong,
      );
    });

    test('quality 1 to 5', () {
      expect(problem(sleep(start, end, q: 0)), HealthError.qualityRange);
      expect(problem(sleep(start, end, q: 6)), HealthError.qualityRange);
      expect(problem(sleep(start, end, q: 1)), isNull);
      expect(problem(sleep(start, end, q: 5)), isNull);
    });
  });

  group('exercise', () {
    test('duration 1 to 1440 minutes', () {
      expect(problem(exercise(minutes: 1)), isNull);
      expect(problem(exercise(minutes: 1440)), isNull);
      expect(problem(exercise(minutes: 0)), HealthError.durationRange);
      expect(problem(exercise(minutes: 1441)), HealthError.durationRange);
    });

    test('distance and calories are optional but must be believable', () {
      expect(problem(exercise(distance: 500, calories: 250)), isNull);
      expect(problem(exercise(distance: 0)), HealthError.distanceRange);
      expect(problem(exercise(distance: 100001)), HealthError.distanceRange);
      expect(problem(exercise(calories: 0)), HealthError.caloriesRange);
      expect(problem(exercise(calories: 20001)), HealthError.caloriesRange);
    });
  });

  group('time and note, for any record', () {
    test('not in the future (a couple of minutes of clock slack is fine)', () {
      expect(
        problem(bp(120, 80, at: now.add(const Duration(minutes: 5)))),
        isNull,
      );
      expect(
        problem(bp(120, 80, at: now.add(const Duration(minutes: 6)))),
        HealthError.futureTime,
      );
      expect(
        problem(bp(120, 80, at: now.subtract(const Duration(days: 400)))),
        isNull,
      );
    });

    test('a note up to 200 characters', () {
      expect(problem(bp(120, 80, note: 'a' * 200)), isNull);
      expect(problem(bp(120, 80, note: 'a' * 201)), HealthError.noteTooLong);
      expect(problem(bp(120, 80, note: 'ক্ষ' * 200)), isNull);
    });
  });

  group('BMI', () {
    test('70 kg at 175 cm is 22.86', () {
      expect(HealthMath.bmiX100(7000, 17500), 2286);
    });

    test('whole and half-way cases', () {
      expect(HealthMath.bmiX100(10000, 10000), 10000); // 100 kg, 100 cm
      expect(HealthMath.bmiX100(6400, 16000), 2500); // 64 / 2.56
    });

    test('nothing without both numbers, or with a zero', () {
      expect(HealthMath.bmiX100(null, 17500), isNull);
      expect(HealthMath.bmiX100(7000, null), isNull);
      expect(HealthMath.bmiX100(0, 17500), isNull);
      expect(HealthMath.bmiX100(7000, 0), isNull);
    });
  });

  group('estimated calories', () {
    int? kcal(Activity a, Intensity i, int minutes, int? w) =>
        HealthMath.estimatedCalories(
          activity: a,
          intensity: i,
          minutes: minutes,
          weightX100: w,
        );

    test('walking 1 h at 70 kg is 245 (MET 3.5)', () {
      expect(kcal(Activity.walking, Intensity.moderate, 60, 7000), 245);
    });

    test('light counts for less and vigorous for more', () {
      expect(kcal(Activity.walking, Intensity.light, 60, 7000), 196);
      expect(kcal(Activity.walking, Intensity.vigorous, 60, 7000), 294);
    });

    test('other activities and lengths', () {
      expect(kcal(Activity.running, Intensity.moderate, 30, 7000), 291);
      expect(kcal(Activity.yoga, Intensity.moderate, 60, 6000), 150);
    });

    test('no weight, or no time, no estimate', () {
      expect(kcal(Activity.walking, Intensity.moderate, 60, null), isNull);
      expect(kcal(Activity.walking, Intensity.moderate, 0, 7000), isNull);
    });

    test('every activity has a value and each is above zero', () {
      for (final a in Activity.values) {
        expect(HealthMath.metTenths(a), greaterThan(0));
      }
    });
  });
}
