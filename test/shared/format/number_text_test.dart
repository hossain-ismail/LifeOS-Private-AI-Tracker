import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/format/number_text.dart';

void main() {
  group('NumberText.decimal: always two digits after the point', () {
    final cases = <double, String>{
      0: '0.00',
      0.5: '0.50',
      3: '3.00',
      72.5: '72.50',
      250: '250.00',
      999.999: '1,000.00',
      1234567.891: '1,234,567.89',
      -0.001: '0.00',
      -12.3: '-12.30',
      -1234.5: '-1,234.50',
      100000: '100,000.00',
    };
    cases.forEach((value, text) {
      test('$value -> $text', () => expect(NumberText.decimal(value), text));
    });

    test('every result has exactly two digits after the point', () {
      for (final v in [0, 1, 1.5, 2.25, 10.999, 12345.6789, -0.5, 1e9, 0.005]) {
        final text = NumberText.decimal(v.toDouble());
        expect(text, matches(RegExp(r'^-?[\d,]+\.\d{2}$')), reason: '$v');
      }
    });

    test('not a number and infinity show a dash, never "NaN"', () {
      expect(NumberText.decimal(double.nan), '—');
      expect(NumberText.decimal(double.infinity), '—');
      expect(NumberText.decimal(double.negativeInfinity), '—');
    });

    test('Bengali digits, same shape', () {
      expect(
        NumberText.decimal(1234.5, language: AppLanguage.bengali),
        '১,২৩৪.৫০',
      );
      expect(NumberText.decimal(-7, language: AppLanguage.bengali), '-৭.০০');
    });

    test('lakh and crore grouping', () {
      expect(
        NumberText.decimal(1234567, grouping: Grouping.southAsian),
        '12,34,567.00',
      );
      expect(
        NumberText.decimal(123456789, grouping: Grouping.southAsian),
        '12,34,56,789.00',
      );
      expect(
        NumberText.decimal(1234, grouping: Grouping.southAsian),
        '1,234.00',
      );
      expect(
        NumberText.decimal(99999, grouping: Grouping.southAsian),
        '99,999.00',
      );
    });

    test('grouping can be switched off', () {
      expect(NumberText.decimal(1234567.5, group: false), '1234567.50');
    });
  });

  group('NumberText.money', () {
    const bdt = Currencies.bdt;
    test('exact from small units, with symbol and two decimals', () {
      expect(NumberText.money(25050, bdt), '৳250.50');
      expect(NumberText.money(0, bdt), '৳0.00');
      expect(NumberText.money(5, bdt), '৳0.05');
      expect(NumberText.money(100, bdt), '৳1.00');
    });

    test('taka groups like lakh and crore', () {
      expect(NumberText.money(123456700, bdt), '৳12,34,567.00');
      expect(NumberText.money(4268000, bdt), '৳42,680.00');
    });

    test('negative uses a real minus sign before the symbol', () {
      expect(NumberText.money(-25000, bdt), '−৳250.00');
    });

    test('showPlus adds a plus only for positive amounts', () {
      expect(NumberText.money(5000000, bdt, showPlus: true), '+৳50,000.00');
      expect(NumberText.money(0, bdt, showPlus: true), '৳0.00');
      expect(NumberText.money(-1, bdt, showPlus: true), '−৳0.01');
    });

    test('Bengali digits', () {
      expect(
        NumberText.money(25050, bdt, language: AppLanguage.bengali),
        '৳২৫০.৫০',
      );
    });

    test('a currency whose symbol is its code gets a space', () {
      final sar = Currencies.byCode('SAR')!;
      expect(NumberText.money(25000, sar), 'SAR 250.00');
    });

    test('dollars group the western way', () {
      final usd = Currencies.byCode('USD')!;
      expect(NumberText.money(123456700, usd), r'$1,234,567.00');
    });

    test('yen has no decimals (a whole amount, not a decimal number)', () {
      final jpy = Currencies.byCode('JPY')!;
      expect(NumberText.money(1500, jpy), '¥1,500');
    });

    test('the biggest amount does not overflow or lose digits', () {
      expect(
        NumberText.money(AmountParser.maxMinor, bdt),
        '৳9,99,99,99,999.99',
      );
    });
  });

  group('NumberText.plainAmount (for input fields)', () {
    test('no symbol, no grouping', () {
      expect(NumberText.plainAmount(25050, 2), '250.50');
      expect(NumberText.plainAmount(123456700, 2), '1234567.00');
      expect(NumberText.plainAmount(7, 2), '0.07');
      expect(NumberText.plainAmount(1500, 0), '1500');
    });
  });

  group('AmountParser', () {
    int? ok(String s) => AmountParser.parse(s).minor;
    AmountError? err(String s) => AmountParser.parse(s).error;

    test('whole and decimal amounts become exact small units', () {
      expect(ok('250'), 25000);
      expect(ok('250.5'), 25050);
      expect(ok('250.50'), 25050);
      expect(ok('0.1'), 10);
      expect(ok('0.01'), 1);
      expect(ok('.5'), 50);
      expect(ok('5.'), 500);
      expect(ok('0'), 0);
      expect(ok('007'), 700);
    });

    test('0.1 + 0.2 style sums are exact (no double involved)', () {
      expect(ok('0.1')! + ok('0.2')!, ok('0.3'));
    });

    test('commas, spaces and Bengali digits', () {
      expect(ok('1,234.50'), 123450);
      expect(ok(' 12 34 '), 123400);
      expect(ok('১২৩.৪৫'), 12345);
      expect(ok('১,২৩৪'), 123400);
    });

    test('rejects what is not an amount', () {
      expect(err(''), AmountError.empty);
      expect(err('   '), AmountError.empty);
      expect(err('abc'), AmountError.notANumber);
      expect(err('12a'), AmountError.notANumber);
      expect(err('.'), AmountError.notANumber);
      expect(err('1.2.3'), AmountError.notANumber);
      expect(err('-5'), AmountError.notANumber, reason: 'sign is chosen apart');
      expect(err('1e5'), AmountError.notANumber);
    });

    test('three decimals are refused, not silently rounded', () {
      expect(err('1.234'), AmountError.tooManyDecimals);
      expect(ok('1.230'), isNull, reason: 'still three digits typed');
    });

    test('too large is refused at the limit', () {
      expect(ok('9999999999.99'), AmountParser.maxMinor);
      expect(err('10000000000'), AmountError.tooLarge);
      expect(err('99999999999999999999'), AmountError.tooLarge);
      expect(ok('0000000000000001'), 100, reason: 'leading zeros are fine');
    });

    test('a currency without decimals', () {
      expect(AmountParser.parse('1500', fractionDigits: 0).minor, 1500);
      expect(
        AmountParser.parse('1.5', fractionDigits: 0).error,
        AmountError.tooManyDecimals,
      );
    });

    test('parse then format gives back the same text', () {
      for (final s in ['0.05', '250.50', '1234567.89', '9999999999.99']) {
        final minor = AmountParser.parse(s).minor!;
        expect(NumberText.plainAmount(minor, 2), s);
      }
    });
  });

  test('digits() leaves English text alone and converts only 0-9', () {
    expect(NumberText.digits('a1b2', AppLanguage.english), 'a1b2');
    expect(NumberText.digits('a1b2', AppLanguage.bengali), 'a১b২');
  });
}
