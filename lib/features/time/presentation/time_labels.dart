import 'package:flutter/material.dart';

import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../domain/duration_parser.dart';
import '../domain/time_entry.dart';
import '../domain/time_rules.dart';

/// The name to show for a category: the user's own, or the translated name of
/// a built-in one.
String activityLabel(ActivityCategory c) {
  final own = c.name;
  if (own != null) return own;
  return switch (c.systemKey) {
    'learning' => Strings.timeCatLearning.text,
    'work' => Strings.timeCatWork.text,
    'household' => Strings.timeCatHousehold.text,
    'hobby' => Strings.timeCatHobby.text,
    // Older built-in categories (an earlier version seeded them).
    'coding' => Strings.timeCatCoding.text,
    'office_work' => Strings.timeCatOfficeWork.text,
    'reading' => Strings.timeCatReading.text,
    'side_project' => Strings.timeCatSideProject.text,
    _ => Strings.timeCatOther.text,
  };
}

const _icons = <String, IconData>{
  'school': Icons.school_outlined,
  'code': Icons.code,
  'business_center': Icons.business_center_outlined,
  'menu_book': Icons.menu_book_outlined,
  'rocket_launch': Icons.rocket_launch_outlined,
  'home': Icons.home_outlined,
  'palette': Icons.palette_outlined,
  'more_horiz': Icons.more_horiz,
  'fitness_center': Icons.fitness_center,
};

IconData activityIcon(String key) => _icons[key] ?? Icons.timelapse;

/// The icon a user's own category gets.
const String ownCategoryIcon = 'more_horiz';

AppString durationErrorText(DurationError e) => switch (e) {
  DurationError.empty => Strings.timeErrDurationEmpty,
  DurationError.unclear => Strings.timeErrDurationUnclear,
  DurationError.tooShort => Strings.timeErrDurationShort,
  DurationError.tooLong => Strings.timeErrDurationLong,
};

String timeErrorMessage(TimeError e) => switch (e) {
  TimeError.durationInvalid => Strings.timeErrDurationShort.text,
  TimeError.durationTooLong => Strings.timeErrDurationLong.text,
  TimeError.topicTooLong => Strings.timeErrTopicLong.withParams({
    'max': '${TimeRules.maxTopicLength}',
  }),
  TimeError.noteTooLong => Strings.timeErrNoteLong.withParams({
    'max': '${TimeRules.maxNoteLength}',
  }),
  TimeError.futureDate => Strings.timeErrFuture.text,
  TimeError.categoryUnavailable => Strings.timeErrCategory.text,
  TimeError.nameEmpty => Strings.timeErrNameEmpty.text,
  TimeError.nameTooLong => Strings.timeErrNameLong.withParams({
    'max': '${TimeRules.maxNameLength}',
  }),
  TimeError.nameTaken => Strings.timeErrNameTaken.text,
  TimeError.notFound => Strings.errSaveFailed.text,
};
