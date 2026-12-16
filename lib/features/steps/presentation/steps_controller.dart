import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/presentation/user_context.dart';
import '../../health/domain/health_record.dart';
import '../../health/domain/health_use_cases.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/step_log.dart';
import '../domain/step_source.dart';

enum StepProblem { denied, noSensor }

/// Step counting: automatic when switched on, and during a walk the user
/// starts. Shared by Health and Home.
class StepsController extends GetxController with WidgetsBindingObserver {
  StepsController({
    required StepSource source,
    required SettingsRepository settings,
    required UserContext context,
    AddHealthRecord? addRecord,
  }) : _source = source,
       _settings = settings,
       _context = context,
       _addRecord = addRecord;

  static const String key = 'steps.log';

  /// The sensor speaks at every step; the database need not.
  static const Duration saveAfter = Duration(seconds: 5);

  final StepSource _source;
  final SettingsRepository _settings;
  final UserContext _context;
  final AddHealthRecord? _addRecord;

  final Rx<StepLog> log = const StepLog().obs;
  final Rxn<StepProblem> problem = Rxn<StepProblem>();

  StreamSubscription<int>? _sensor;
  Timer? _save;
  late final Future<void> _loaded;

  UserClock get clock => _context.clock.value;

  int get today => log.value.on(clock.today());

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _loaded = _load();
  }

  Future<void> _load() async {
    log.value = StepLog.fromJson(await _settings.get(key));
    if (!log.value.counting) return;
    if (await _source.granted()) {
      _listen();
    } else {
      problem.value = StepProblem.denied;
    }
  }

  void _listen() {
    _sensor ??= _source.counts().listen(
      (counter) {
        log.value = log.value.reading(counter, clock.now(), clock);
        _save ??= Timer(saveAfter, _flush);
      },
      onError: (Object _) {
        problem.value = StepProblem.noSensor;
        _stopListening();
        // Nothing can be counted, so nothing stays switched on.
        log.value = log.value.stopWalk().withAutomatic(false);
        _flush();
      },
    );
  }

  void _stopListening() {
    _sensor?.cancel();
    _sensor = null;
  }

  Future<void> _flush() async {
    _save?.cancel();
    _save = null;
    await _settings.set(key, log.value.toJson());
  }

  Future<bool> _allowed() async {
    problem.value = null;
    if (await _source.request()) return true;
    problem.value = StepProblem.denied;
    return false;
  }

  Future<void> setAutomatic(bool value) async {
    await _loaded;
    if (value && !await _allowed()) return;
    log.value = log.value.withAutomatic(value);
    log.value.counting ? _listen() : _stopListening();
    await _flush();
  }

  Future<void> startWalk() async {
    await _loaded;
    if (log.value.walking || !await _allowed()) return;
    log.value = log.value.startWalk(clock.now());
    _listen();
    await _flush();
  }

  /// Ends the walk and records it as exercise.
  Future<void> stopWalk() async {
    await _loaded;
    final walk = log.value;
    final started = walk.walkStartedAt;
    if (started == null) return;
    log.value = walk.stopWalk();
    if (!log.value.counting) _stopListening();
    await _flush();
    if (walk.walkSteps == 0) return;
    final seconds = clock.now().difference(started).inSeconds;
    await _addRecord?.call(
      ExerciseRecord(
        id: '',
        recordedAt: clock.now(),
        note: Strings.stepsCount.withParams({
          'n': NumberText.decimal(
            walk.walkSteps.toDouble(),
            language: currentLanguage(),
          ),
        }),
        activity: Activity.walking,
        minutes: (seconds / 60).ceil().clamp(1, 1440),
        intensity: Intensity.light,
      ),
    );
  }

  Future<void> setGoal(int goal) async {
    await _loaded;
    if (goal < StepLog.minGoal || goal > StepLog.maxGoal) return;
    log.value = log.value.copyWith(goal: goal);
    await _flush();
  }

  /// Stops counting and saving, so that nothing is written over records that
  /// are about to be replaced.
  Future<void> suspend() async {
    await _loaded;
    _save?.cancel();
    _save = null;
    _stopListening();
  }

  /// Reads the saved log again.
  Future<void> reload() async {
    problem.value = null;
    log.value = const StepLog();
    await _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Keep what was counted if the phone closes the app.
    if (state == AppLifecycleState.paused && _save != null) _flush();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopListening();
    if (_save != null) _flush();
    super.onClose();
  }
}
