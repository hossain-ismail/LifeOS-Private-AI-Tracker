import '../../app/translations/strings.dart';
import '../../features/profile/domain/app_language.dart';
import 'number_text.dart';

/// A length of time as words: "5h", "1h 30m", "45m" (English); "৫ ঘণ্টা",
/// "১ ঘণ্টা ৩০ মিনিট" (Bengali). Whole minutes in, text out.
abstract class DurationText {
  static String format(int minutes, AppLanguage language) {
    final total = minutes < 0 ? 0 : minutes;
    final h = total ~/ 60;
    final m = total % 60;
    // English is compact ("5h"); Bengali puts a space before the word.
    final gap = language == AppLanguage.bengali ? ' ' : '';
    String part(int v, String unit) =>
        '${NumberText.digits('$v', language)}$gap$unit';
    final parts = <String>[
      if (h > 0) part(h, Strings.durUnitHour.text),
      if (m > 0 || h == 0) part(m, Strings.durUnitMinute.text),
    ];
    return parts.join(' ');
  }
}
