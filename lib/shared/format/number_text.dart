import '../../features/profile/domain/app_language.dart';
import '../../features/profile/domain/currency.dart';

/// How the digits of a big number are grouped.
enum Grouping {
  /// 1,234,567.00
  western,

  /// 12,34,567.00 (lakh and crore, as people in Bangladesh, India and
  /// Pakistan read numbers).
  southAsian,
}

/// The one place that turns numbers into text for the screen.
///
/// Rule of the app: a number with a fraction is shown with exactly two digits
/// after the point (250.50, 72.05); a whole number has no point and no zeros
/// (250, 3). Money on screen carries the symbol of its currency. Money is kept
/// as a whole number of small units (poisha) and formatted with integer
/// arithmetic, so it is exact.
abstract class NumberText {
  static const _bengaliDigits = '০১২৩৪৫৬৭৮৯';

  /// Shown when a number cannot be shown (not a number, or infinite).
  static const unavailable = '—';

  /// Replaces 0-9 with Bengali digits when [language] is Bengali.
  static String digits(String text, AppLanguage language) {
    if (language != AppLanguage.bengali) return text;
    final out = StringBuffer();
    for (final unit in text.codeUnits) {
      if (unit >= 0x30 && unit <= 0x39) {
        out.write(_bengaliDigits[unit - 0x30]);
      } else {
        out.writeCharCode(unit);
      }
    }
    return out.toString();
  }

  /// A number with two digits after the point, or none when it is whole.
  ///
  /// 250 -> "250", 0.5 -> "0.50", 1234567.891 -> "1,234,567.89".
  /// A value that rounds to zero is plain "0", without a minus sign.
  static String decimal(
    double value, {
    AppLanguage language = AppLanguage.english,
    Grouping grouping = Grouping.western,
    bool group = true,
  }) {
    if (value.isNaN || value.isInfinite) return unavailable;
    final fixed = value.abs().toStringAsFixed(2);
    final negative = value < 0 && fixed != '0.00';
    final dot = fixed.indexOf('.');
    final whole = fixed.substring(0, dot);
    final fraction = fixed.substring(dot + 1);
    final shownWhole = group ? _group(whole, grouping) : whole;
    return digits(
      '${negative ? '-' : ''}$shownWhole${fraction == '00' ? '' : '.$fraction'}',
      language,
    );
  }

  /// An amount kept in small units (poisha), with the symbol of [currency]:
  /// 25050 taka -> "৳250.50", 25000 ringgit -> "RM 250". Negative amounts
  /// show "−৳250.50"; with [showPlus] a positive amount shows "+৳250.50".
  static String money(
    int minor,
    Currency currency, {
    AppLanguage language = AppLanguage.english,
    bool showPlus = false,
  }) {
    final negative = minor < 0;
    final text = _minorText(
      minor.abs(),
      currency.minorUnitDigits,
      southAsianCurrencies.contains(currency.code)
          ? Grouping.southAsian
          : Grouping.western,
    );
    final body = digits(text, language);
    final sign = negative ? '−' : (showPlus && minor > 0 ? '+' : '');
    // A symbol made of letters ("RM", "SAR") needs a space to be read.
    final symbol = currency.symbol;
    final gap = RegExp(r'[A-Za-z]$').hasMatch(symbol) ? ' ' : '';
    return '$sign$symbol$gap$body';
  }

  /// Like [money] but with a minus sign in the usual place and no grouping
  /// unless asked: "250.50", "250". For input fields.
  static String plainAmount(
    int minor,
    int fractionDigits, {
    AppLanguage language = AppLanguage.english,
    bool group = false,
  }) {
    final text = _minorText(
      minor.abs(),
      fractionDigits,
      Grouping.western,
      group: group,
    );
    return digits(minor < 0 ? '-$text' : text, language);
  }

  /// Currencies read with lakh and crore grouping.
  static const southAsianCurrencies = {'BDT', 'INR', 'PKR'};

  static String _minorText(
    int absMinor,
    int fractionDigits,
    Grouping grouping, {
    bool group = true,
  }) {
    if (fractionDigits == 0) {
      final whole = absMinor.toString();
      return group ? _group(whole, grouping) : whole;
    }
    var scale = 1;
    for (var i = 0; i < fractionDigits; i++) {
      scale *= 10;
    }
    final whole = (absMinor ~/ scale).toString();
    final shownWhole = group ? _group(whole, grouping) : whole;
    // A whole amount has no point and no zeros: "250", not "250.00".
    if (absMinor % scale == 0) return shownWhole;
    final fraction = (absMinor % scale).toString().padLeft(fractionDigits, '0');
    return '$shownWhole.$fraction';
  }

  static String _group(String whole, Grouping grouping) {
    if (whole.length <= 3) return whole;
    final last3 = whole.substring(whole.length - 3);
    var rest = whole.substring(0, whole.length - 3);
    final parts = <String>[];
    final size = grouping == Grouping.southAsian ? 2 : 3;
    while (rest.length > size) {
      parts.insert(0, rest.substring(rest.length - size));
      rest = rest.substring(0, rest.length - size);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${parts.join(',')},$last3';
  }
}

/// Why a typed amount was not accepted.
enum AmountError { empty, notANumber, tooManyDecimals, tooLarge }

/// The result of reading an amount the user typed.
class ParsedAmount {
  const ParsedAmount.ok(int this.minor) : error = null;
  const ParsedAmount.error(AmountError this.error) : minor = null;

  /// The amount in small units, when it was accepted.
  final int? minor;
  final AmountError? error;

  bool get isValid => minor != null;
}

/// Reads an amount the user typed ("250", "1,234.5", "১২৩.৪৫") into small
/// units. It never uses `double`, so "0.1" is exactly 10 poisha.
abstract class AmountParser {
  /// The biggest amount accepted, in small units. About 9,999,999,999.99, so
  /// sums of many amounts still fit in a 64-bit integer.
  static const int maxMinor = 999999999999;

  static ParsedAmount parse(String input, {int fractionDigits = 2}) {
    var text = input.trim();
    if (text.isEmpty) return const ParsedAmount.error(AmountError.empty);

    // Bengali digits to 0-9; drop spaces and thousands commas.
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final bn = NumberText._bengaliDigits.indexOf(String.fromCharCode(rune));
      if (bn >= 0) {
        buffer.write(bn);
      } else if (rune != 0x2C && rune != 0x20) {
        buffer.writeCharCode(rune);
      }
    }
    text = buffer.toString();

    final match = RegExp(r'^(\d*)(?:\.(\d*))?$').firstMatch(text);
    if (match == null) return const ParsedAmount.error(AmountError.notANumber);
    final whole = match.group(1)!;
    final fraction = match.group(2) ?? '';
    if (whole.isEmpty && fraction.isEmpty) {
      return const ParsedAmount.error(AmountError.notANumber);
    }
    if (fraction.length > fractionDigits) {
      return const ParsedAmount.error(AmountError.tooManyDecimals);
    }
    // Strip leading zeros so "000000000000001" is not "too long".
    final wholeDigits = whole.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (wholeDigits.length > 12) {
      return const ParsedAmount.error(AmountError.tooLarge);
    }
    final padded = fraction.padRight(fractionDigits, '0');
    final minor = int.parse(
      '${wholeDigits.isEmpty ? '0' : wholeDigits}$padded',
    );
    if (minor > maxMinor) return const ParsedAmount.error(AmountError.tooLarge);
    return ParsedAmount.ok(minor);
  }
}
