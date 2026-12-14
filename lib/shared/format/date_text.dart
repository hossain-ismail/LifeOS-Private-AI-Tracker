import '../../app/translations/strings.dart';
import '../../features/profile/domain/app_language.dart';
import '../time/user_clock.dart';
import 'number_text.dart';

/// Dates as words, in the language the app is showing. Month names come from
/// the translations; digits become Bengali in Bengali.
abstract class DateText {
  static String monthName(int month) => Strings.months[month - 1].text;

  /// "December 2026".
  static String monthYear(CalendarMonth month, AppLanguage language) =>
      NumberText.digits('${monthName(month.month)} ${month.year}', language);

  /// "13 December" in this year, "13 December 2025" in another.
  static String dayMonth(
    CalendarDay day,
    CalendarDay today,
    AppLanguage language,
  ) {
    final text = day.year == today.year
        ? '${day.day} ${monthName(day.month)}'
        : '${day.day} ${monthName(day.month)} ${day.year}';
    return NumberText.digits(text, language);
  }

  /// A heading in the list: Today, Yesterday, or the date.
  static String heading(
    CalendarDay day,
    CalendarDay today,
    AppLanguage language,
  ) {
    if (day == today) return Strings.moneyToday.text;
    if (day == today.addDays(-1)) return Strings.moneyYesterday.text;
    return dayMonth(day, today, language);
  }

  /// The date in a form field: "Today, 13 December" or "10 December".
  static String field(
    CalendarDay day,
    CalendarDay today,
    AppLanguage language,
  ) {
    final date = dayMonth(day, today, language);
    return day == today ? '${Strings.txTodayShort.text}, $date' : date;
  }
}
