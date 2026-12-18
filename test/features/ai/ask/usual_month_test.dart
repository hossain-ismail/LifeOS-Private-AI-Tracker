import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/usual_month.dart';
import 'package:lifeos/shared/time/user_clock.dart';

typedef R = ({CalendarDay day, int incomeMinor, int expenseMinor});

R inc(int y, int m, int d, int minor) =>
    (day: CalendarDay(y, m, d), incomeMinor: minor, expenseMinor: 0);
R out(int y, int m, int d, int minor) =>
    (day: CalendarDay(y, m, d), incomeMinor: 0, expenseMinor: minor);

void main() {
  const today = CalendarDay(2026, 12, 10);

  test('no income on record: nothing to say', () {
    expect(UsualMonth.of([], today), isNull);
    expect(UsualMonth.of([out(2026, 11, 5, 5000)], today), isNull);
  });

  test('the average of the last complete months that have income', () {
    final u = UsualMonth.of([
      inc(2026, 11, 1, 100000), out(2026, 11, 9, 40000), // saved 60,000
      inc(2026, 10, 1, 100000), out(2026, 10, 9, 60000), // saved 40,000
      inc(2026, 9, 1, 100000), out(2026, 9, 9, 80000), // saved 20,000
    ], today)!;
    expect(u.incomeMinor, 100000);
    expect(u.savingMinor, 40000);
    expect(u.months, 3);
  });

  test('only the last three complete months count', () {
    final u = UsualMonth.of([
      inc(2026, 11, 1, 90000),
      inc(2026, 10, 1, 90000),
      inc(2026, 9, 1, 90000),
      inc(2026, 8, 1, 900000), // too old
    ], today)!;
    expect(u.incomeMinor, 90000);
    expect(u.months, 3);
  });

  test('a month with spending but no income does not lower the average', () {
    final u = UsualMonth.of([
      inc(2026, 11, 1, 100000),
      out(2026, 10, 9, 70000), // no income logged in October
    ], today)!;
    expect(u.incomeMinor, 100000);
    expect(u.months, 1);
  });

  test('this month is used only when no complete month has income', () {
    final u = UsualMonth.of([
      inc(2026, 12, 1, 80000),
      out(2026, 12, 5, 30000),
    ], today)!;
    expect(u.incomeMinor, 80000);
    expect(u.savingMinor, 50000);
    final both = UsualMonth.of([
      inc(2026, 12, 1, 999999),
      inc(2026, 11, 1, 80000),
    ], today)!;
    expect(both.incomeMinor, 80000);
  });

  test('spending all the income gives a saving of zero or less', () {
    final u = UsualMonth.of([
      inc(2026, 11, 1, 50000),
      out(2026, 11, 8, 60000),
    ], today)!;
    expect(u.savingMinor, -10000);
  });

  test('a later day than today is ignored', () {
    expect(UsualMonth.of([inc(2026, 12, 20, 50000)], today), isNull);
  });
}
