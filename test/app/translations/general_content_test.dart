import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/translations/strings.dart';
import 'package:lifeos/features/time/domain/default_activities.dart';

/// LifeOS is for everyone, not only people in one profession: nothing a new
/// user sees by default may assume a job or a skill.
void main() {
  const specific = [
    'kotlin',
    'flutter',
    'dart',
    'java',
    'python',
    'programming',
    'developer',
    'code review',
    'side project',
    'কোটলিন',
    'কোডিং',
  ];

  test('no text in the app names a skill or a profession', () {
    for (final s in Strings.all) {
      // The few older built-in category names kept only so that existing
      // data still has a name.
      if (const {
        'time.cat.coding',
        'time.cat.officeWork',
        'time.cat.sideProject',
      }.contains(s.key)) {
        continue;
      }
      for (final word in specific) {
        expect(
          s.en.toLowerCase().contains(word) ||
              s.bn.toLowerCase().contains(word),
          isFalse,
          reason: '${s.key} mentions "$word"',
        );
      }
    }
  });

  test('new users get categories anyone can use', () {
    expect(DefaultActivities.all.map((a) => a.key), [
      'learning',
      'work',
      'reading',
      'household',
      'hobby',
      'other_time',
    ]);
    for (final a in DefaultActivities.all) {
      expect(a.key, isNot(anyOf('coding', 'office_work', 'side_project')));
    }
  });

  test('every default category has a name in both languages', () {
    final all = {for (final s in Strings.all) s.key};
    for (final a in DefaultActivities.all) {
      final key = switch (a.key) {
        'other_time' => 'time.cat.other',
        'household' => 'time.cat.household',
        final k => 'time.cat.$k',
      };
      expect(all, contains(key), reason: a.key);
    }
  });
}
