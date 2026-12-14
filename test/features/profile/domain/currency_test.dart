import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/domain/currency.dart';

void main() {
  test('every currency code is unique and looks like an ISO code', () {
    final codes = Currencies.all.map((c) => c.code).toList();
    expect(codes.toSet().length, codes.length);
    for (final code in codes) {
      expect(RegExp(r'^[A-Z]{3}$').hasMatch(code), isTrue, reason: code);
    }
  });

  test('every currency has a symbol, a name and sensible decimals', () {
    for (final c in Currencies.all) {
      expect(c.symbol, isNotEmpty, reason: c.code);
      expect(c.name, isNotEmpty, reason: c.code);
      expect(c.minorUnitDigits, inInclusiveRange(0, 3), reason: c.code);
    }
  });

  test('taka has 2 decimals (poisha) and yen has none', () {
    expect(Currencies.bdt.minorUnitDigits, 2);
    expect(Currencies.byCode('JPY')!.minorUnitDigits, 0);
  });

  test('the default is taka and is in the list', () {
    expect(Currencies.defaultCurrency.code, 'BDT');
    expect(Currencies.all, contains(Currencies.defaultCurrency));
  });

  test('byCode finds a currency and returns null for an unknown code', () {
    expect(Currencies.byCode('USD')!.symbol, r'$');
    expect(Currencies.byCode('XXX'), isNull);
    expect(Currencies.byCode('usd'), isNull, reason: 'codes are upper case');
  });

  test('the label shows code and symbol, or the code once', () {
    expect(Currencies.bdt.label, 'BDT ৳');
    expect(Currencies.byCode('USD')!.label, r'USD $');
    // These two have no separate symbol, so the code is not repeated.
    expect(Currencies.byCode('SAR')!.label, 'SAR');
    expect(Currencies.byCode('AED')!.label, 'AED');
    for (final c in Currencies.all) {
      expect(c.label, isNot('${c.code} ${c.code}'));
    }
  });

  test('currencies are equal when their codes are equal', () {
    expect(Currencies.byCode('BDT'), Currencies.bdt);
    expect(Currencies.bdt == Currencies.byCode('USD'), isFalse);
  });
}
