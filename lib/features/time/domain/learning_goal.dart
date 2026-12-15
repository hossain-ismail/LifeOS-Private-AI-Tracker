import '../../settings/domain/settings_repository.dart';
import 'duration_parser.dart';

/// Why a goal was refused.
enum GoalError { tooShort, tooLong }

class GoalException implements Exception {
  const GoalException(this.error);
  final GoalError error;
}

/// The weekly goal for learning time, in minutes. No goal until the user sets
/// one.
abstract class LearningGoal {
  static const String settingKey = 'time_learning_goal_minutes';

  /// A week has 168 hours; no goal can be more.
  static const int maxMinutes = 7 * 24 * 60;

  /// Reads the saved text. Missing, damaged, zero or out of range is "no
  /// goal", so a bad setting never breaks the report.
  static int? parse(String? saved) {
    final minutes = int.tryParse(saved ?? '');
    return (minutes != null &&
            minutes >= DurationParser.minMinutes &&
            minutes <= maxMinutes)
        ? minutes
        : null;
  }

  static GoalError? problem(int minutes) {
    if (minutes < DurationParser.minMinutes) return GoalError.tooShort;
    if (minutes > maxMinutes) return GoalError.tooLong;
    return null;
  }
}

/// How far along the week is towards its goal.
class GoalProgress {
  const GoalProgress({required this.goalMinutes, required this.doneMinutes});

  final int goalMinutes;
  final int doneMinutes;

  /// Whole percent, rounded down; can be above 100 when the goal is passed.
  int get percent => doneMinutes <= 0 ? 0 : doneMinutes * 100 ~/ goalMinutes;

  /// What the bar shows: never more than full.
  double get fraction =>
      goalMinutes <= 0 ? 0 : (doneMinutes / goalMinutes).clamp(0.0, 1.0);

  int get remainingMinutes =>
      doneMinutes >= goalMinutes ? 0 : goalMinutes - doneMinutes;

  bool get met => doneMinutes >= goalMinutes;
}

class WatchLearningGoal {
  const WatchLearningGoal(this._settings);
  final SettingsRepository _settings;

  Stream<int?> call() =>
      _settings.watch(LearningGoal.settingKey).map(LearningGoal.parse);
}

class SetLearningGoal {
  const SetLearningGoal(this._settings);
  final SettingsRepository _settings;

  /// Saves [minutes], or removes the goal when it is null. Throws
  /// [GoalException] for a length that cannot be a weekly goal.
  Future<void> call(int? minutes) async {
    if (minutes == null) {
      await _settings.set(LearningGoal.settingKey, '0');
      return;
    }
    final problem = LearningGoal.problem(minutes);
    if (problem != null) throw GoalException(problem);
    await _settings.set(LearningGoal.settingKey, '$minutes');
  }
}
