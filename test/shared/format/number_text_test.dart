import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/format/number_text.dart';

void main() {
  group('NumberText.decimal: two digits after the point, none when whole', () {
    final cases = <double, String>{
      0: '0',
      0.5: '0.50',
      3: '3',
      72.5: '72.50',
      250: '250',
      999.999: '1,000',
      1234567.891: '1,234,567.89',
      -0.001: '0',
      -12.3: '-12.30',
      -1234.5: '-1,234.50',
      -7: '-7',
      100000: '100,000',
      0.05: '0.05',
      1.005: '1',
      12.999: '13',
    };
    cases.forEach((value, text) {
      test('$value -> $text', () => expect(NumberText.decimal(value), text));
    });

    test('a fraction always has exactly two digits, a whole number none', () {
      for (final v in [
        0,
        1,
        1.5,
        2.25,
        10.999,
        12345.6789,
        -0.5,
        1e9,
        0.005,
        0.1,
      ]) {
        final text = NumberText.decimal(v.toDouble());
        expect(
          text,
          anyOf(
            matches(RegExp(r'^-?[\d,]+$')),
            matches(RegExp(r'^-?[\d,]+\.\d{2}$')),
          ),
          reason: '$v -> $text',
        );
        expect(text, isNot(endsWith('.00')), reason: '$v -> $text');
        expect(
          text,
          isNot(matches(RegExp(r'\.\d$'))),
          reason: 'one digit: $text',
        );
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
      expect(NumberText.decimal(-7, language: AppLanguage.bengali), '-৭');
      expect(NumberText.decimal(250, language: AppLanguage.bengali), '২৫০');
    });

    test('lakh and crore grouping', () {
      expect(
        NumberText.decimal(1234567, grouping: Grouping.southAsian),
        '12,34,567',
      );
      expect(
        NumberText.decimal(123456789.5, grouping: Grouping.southAsian),
        '12,34,56,789.50',
      );
      expect(NumberText.decimal(1234, grouping: Grouping.southAsian), '1,234');
      expect(
        NumberText.decimal(99999, grouping: Grouping.southAsian),
        '99,999',
      );
    });

    test('grouping can be switched off', () {
      expect(NumberText.decimal(1234567.5, group: false), '1234567.50');
      expect(NumberText.decimal(1234567, group: false), '1234567');
    });
  });

  group('NumberText.money: the symbol, and no .00', () {
    const bdt = Currencies.bdt;
    test('a whole amount has no point; a fraction has two digits', () {
      expect(NumberText.money(25050, bdt), '৳250.50');
      expect(NumberText.money(25000, bdt), '৳250');
      expect(NumberText.money(0, bdt), '৳0');
      expect(NumberText.money(5, bdt), '৳0.05');
      expect(NumberText.money(100, bdt), '৳1');
      expect(NumberText.money(10, bdt), '৳0.10');
      expect(NumberText.money(99, bdt), '৳0.99');
      expect(NumberText.money(101, bdt), '৳1.01');
    });

    test('every currency puts its own symbol in front', () {
      for (final c in Currencies.all) {
        final text = NumberText.money(123456, c);
        expect(text, startsWith(c.symbol), reason: c.code);
      }
    });

    test('taka groups like lakh and crore', () {
      expect(NumberText.money(123456700, bdt), '৳12,34,567');
      expect(NumberText.money(4268000, bdt), '৳42,680');
      expect(NumberText.money(123456789, bdt), '৳12,34,567.89');
    });

    test('negative uses a real minus sign', () {
      expect(NumberText.money(-25000, bdt), '−৳250');
      expect(NumberText.money(-25050, bdt), '−৳250.50');
    });

    test('showPlus adds a plus only for positive amounts', () {
      expect(NumberText.money(5000000, bdt, showPlus: true), '+৳50,000');
      expect(NumberText.money(0, bdt, showPlus: true), '৳0');
      expect(NumberText.money(-1, bdt, showPlus: true), '−৳0.01');
    });

    test('Bengali digits', () {
      expect(
        NumberText.money(25050, bdt, language: AppLanguage.bengali),
        '৳২৫০.৫০',
      );
      expect(
        NumberText.money(25000, bdt, language: AppLanguage.bengali),
        '৳২৫০',
      );
    });

    test('a symbol made of letters is set apart by a space', () {
      final sar = Currencies.byCode('SAR')!;
      expect(NumberText.money(25000, sar), 'SAR 250');
      expect(NumberText.money(-25000, Currencies.byCode('MYR')!), '−RM 250');
      expect(NumberText.money(25000, Currencies.byCode('PKR')!), 'Rs 250');
      expect(NumberText.money(25000, Currencies.byCode('AUD')!), r'A$250');
    });

    test('dollars group the western way', () {
      final usd = Currencies.byCode('USD')!;
      expect(NumberText.money(123456700, usd), r'$1,234,567');
      expect(NumberText.money(123456789, usd), r'$1,234,567.89');
    });

    test('yen has no decimals at all', () {
      final jpy = Currencies.byCode('JPY')!;
      expect(NumberText.money(1500, jpy), '¥1,500');
    });

    test('the biggest amount does not overflow or lose digits', () {
      expect(
        NumberText.money(AmountParser.maxMinor, bdt),
        '৳9,99,99,99,999.99',
      );
      expect(
        NumberText.money(AmountParser.maxMinor - 99, bdt),
        '৳9,99,99,99,999',
      );
    });
  });

  group('NumberText.plainAmount (for input fields)', () {
    test('no grouping, whole amounts without a point', () {
      expect(NumberText.plainAmount(25050, 2), '250.50');
      expect(NumberText.plainAmount(25000, 2), '250');
      expect(NumberText.plainAmount(123456700, 2), '1234567');
      expect(NumberText.plainAmount(7, 2), '0.07');
      expect(NumberText.plainAmount(1500, 0), '1500');
      expect(NumberText.plainAmount(0, 2), '0');
    });

    test('negative keeps a plain minus', () {
      expect(NumberText.plainAmount(-25050, 2), '-250.50');
      expect(NumberText.plainAmount(-25000, 2), '-250');
    });

    test('three digits (quantities) are not cut', () {
      expect(NumberText.plainAmount(2500, 3), '2.500');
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
      for (final s in [
        '0.05',
        '250.50',
        '1234567.89',
        '9999999999.99',
        '250',
        '0',
      ]) {
        final minor = AmountParser.parse(s).minor!;
        expect(NumberText.plainAmount(minor, 2), s);
      }
    });

    test('"250.00" typed in is read as 250 and shown as 250', () {
      final minor = AmountParser.parse('250.00').minor!;
      expect(minor, 25000);
      expect(NumberText.plainAmount(minor, 2), '250');
    });
  });

  test('digits() leaves English text alone and converts only 0-9', () {
    expect(NumberText.digits('a1b2', AppLanguage.english), 'a1b2');
    expect(NumberText.digits('a1b2', AppLanguage.bengali), 'a১b২');
  });
}
