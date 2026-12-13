import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/profile/domain/timezone_service.dart';

void main() {
  final service = TimezoneServiceImpl();

  final january = DateTime.utc(2026, 1, 15, 12);
  final july = DateTime.utc(2026, 7, 15, 12);

  test('Dhaka is the default zone and is in the list', () {
    expect(defaultTimezoneId, 'Asia/Dhaka');
    expect(service.ids, contains('Asia/Dhaka'));
    expect(service.isValid('Asia/Dhaka'), isTrue);
  });

  test('Dhaka is GMT+6 all year', () {
    expect(service.offsetAt('Asia/Dhaka', january), const Duration(hours: 6));
    expect(service.offsetAt('Asia/Dhaka', july), const Duration(hours: 6));
    expect(formatGmtOffset(service.offsetAt('Asia/Dhaka', july)), 'GMT+6');
  });

  test('India is GMT+5:30 and Nepal GMT+5:45', () {
    expect(
      formatGmtOffset(service.offsetAt('Asia/Kolkata', january)),
      'GMT+5:30',
    );
    expect(
      formatGmtOffset(service.offsetAt('Asia/Kathmandu', january)),
      'GMT+5:45',
    );
  });

  test('daylight saving: the same zone has a different offset in summer', () {
    expect(
      service.offsetAt('America/New_York', january),
      const Duration(hours: -5),
    );
    expect(
      service.offsetAt('America/New_York', july),
      const Duration(hours: -4),
    );
    expect(service.offsetAt('Europe/London', january), Duration.zero);
    expect(service.offsetAt('Europe/London', july), const Duration(hours: 1));
  });

  test('old and far-future dates work (data covers 1970 to 2037)', () {
    expect(
      service.offsetAt('Asia/Dhaka', DateTime.utc(1975, 1, 1)),
      const Duration(hours: 6),
    );
    expect(
      service.offsetAt('Asia/Dhaka', DateTime.utc(2036, 1, 1)),
      const Duration(hours: 6),
    );
  });

  test('the picker list has only Area/City names, plus UTC', () {
    expect(service.ids.length, greaterThan(250));
    for (final id in service.ids) {
      final ok = id == 'Etc/UTC' || RegExp(r'^[A-Za-z]+/').hasMatch(id);
      expect(ok, isTrue, reason: id);
    }
    // Technical entries from the raw database are hidden.
    for (final junk in ['Factory', 'EST5EDT', 'PST8PDT', 'Etc/GMT+5']) {
      expect(service.ids, isNot(contains(junk)), reason: junk);
    }
  });

  test('the list is sorted and cannot be changed by callers', () {
    final sorted = [...service.ids]..sort();
    expect(service.ids, sorted);
    expect(() => service.ids.add('Mars/Base'), throwsUnsupportedError);
  });

  test('unknown names and fixed offsets are not valid zones', () {
    expect(service.isValid('Mars/Olympus'), isFalse);
    expect(service.isValid('+06:00'), isFalse);
    expect(service.isValid(''), isFalse);
    expect(service.isValid('asia/dhaka'), isFalse, reason: 'case matters');
  });

  test('asking the offset of an unknown zone throws', () {
    expect(
      () => service.offsetAt('Mars/Olympus', january),
      throwsArgumentError,
    );
  });
}
