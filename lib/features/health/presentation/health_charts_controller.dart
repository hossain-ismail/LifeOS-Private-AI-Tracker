import 'dart:async';

import 'package:get/get.dart';

import '../../../app/edition.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../domain/health_record.dart';
import '../domain/health_trends.dart';
import '../domain/health_use_cases.dart';

/// What a chart can show.
const List<HealthKind> _allChartKinds = [
  HealthKind.bp,
  HealthKind.glucose,
  HealthKind.weight,
  HealthKind.heartRate,
];

/// The kinds this edition can chart.
List<HealthKind> get chartKinds => [
  for (final k in _allChartKinds)
    if (Edition.allows(k)) k,
];

/// One line of a chart and the words for it.
class ChartLine {
  const ChartLine(this.points, {this.legend});

  final List<TrendPoint> points;

  /// Null when the chart has a single line.
  final String? legend;
}

/// State of the health charts screen (S19): which measurement, how far back,
/// and the series worked out from the records.
class HealthChartsController extends GetxController {
  HealthChartsController({
    required WatchHealthRecords watchRecords,
    required UserContext context,
    HealthKind? initialKind,
  }) : _watchRecords = watchRecords,
       _context = context,
       kind =
           (initialKind != null && Edition.allows(initialKind)
                   ? initialKind
                   : Edition.firstKind)
               .obs;

  final WatchHealthRecords _watchRecords;
  final UserContext _context;
  StreamSubscription<List<HealthRecord>>? _subscription;

  final Rx<HealthKind> kind;
  final Rx<TrendRange> range = TrendRange.month.obs;

  /// The unit blood sugar is shown in. Readings in the other unit are
  /// converted so they share one line.
  final Rx<GlucoseUnit> glucoseUnit = GlucoseUnit.mgdl.obs;

  final RxList<HealthRecord> records = <HealthRecord>[].obs;
  final RxBool loaded = false.obs;
  bool _unitChosen = false;

  @override
  void onInit() {
    super.onInit();
    _listen();
    ever(range, (_) => _listen());
    ever(_context.clock, (_) => _listen());
  }

  UserClock get clock => _context.clock.value;

  CalendarDay get today => clock.today();

  DateTime get from {
    final clock = _context.clock.value;
    return clock.startOfDay(clock.today().addDays(-(range.value.days - 1)));
  }

  DateTime get to {
    final clock = _context.clock.value;
    return clock.startOfDay(clock.today().addDays(1));
  }

  void _listen() {
    _subscription?.cancel();
    _subscription = _watchRecords(from, to).listen((list) {
      records.assignAll(list);
      loaded.value = true;
      // Start in the unit the user last typed blood sugar in.
      if (!_unitChosen) {
        for (final r in list) {
          if (r is GlucoseRecord) {
            glucoseUnit.value = r.unit;
            break;
          }
        }
      }
    });
  }

  void setKind(HealthKind value) => kind.value = value;
  void setRange(TrendRange value) => range.value = value;

  void setGlucoseUnit(GlucoseUnit value) {
    _unitChosen = true;
    glucoseUnit.value = value;
  }

  /// The numbers under the chart for one line. Blood pressure and heart rate
  /// are whole numbers, so their average is rounded to whole.
  TrendStats? statsOf(List<TrendPoint> points) {
    final stats = TrendStats.of(points);
    if (stats == null) return null;
    return (kind.value == HealthKind.bp || kind.value == HealthKind.heartRate)
        ? stats.wholeAverage()
        : stats;
  }

  /// The lines of the chosen measurement, with the period's records.
  List<ChartLine> get lines {
    final list = records.toList();
    switch (kind.value) {
      case HealthKind.bp:
        final bp = HealthTrends.bp(list, from, to);
        return [
          ChartLine(bp.systolic, legend: 'top'),
          ChartLine(bp.diastolic, legend: 'bottom'),
        ];
      case HealthKind.glucose:
        return [
          ChartLine(HealthTrends.glucose(list, from, to, glucoseUnit.value)),
        ];
      default:
        return [ChartLine(HealthTrends.metric(list, kind.value, from, to))];
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
