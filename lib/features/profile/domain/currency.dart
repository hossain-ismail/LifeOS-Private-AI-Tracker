/// A currency the user can choose. Only the [code] is saved; the symbol is
/// for display and may be shown differently per language later.
class Currency {
  const Currency({
    required this.code,
    required this.symbol,
    required this.name,
    required this.minorUnitDigits,
  });

  /// ISO 4217 code, for example "BDT".
  final String code;
  final String symbol;
  final String name;

  /// Decimal places of the smallest unit: 2 for taka (poisha), 0 for yen.
  /// Money is always stored as a whole number of these small units.
  final int minorUnitDigits;

  /// What to show: "BDT ৳", or just "SAR" when the symbol is the code
  /// itself (so it never reads "SAR SAR").
  String get label => symbol == code ? code : '$code $symbol';

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'Currency($code)';
}

/// The currencies offered in the profile.
abstract class Currencies {
  static const bdt = Currency(
    code: 'BDT',
    symbol: '৳',
    name: 'Bangladeshi taka',
    minorUnitDigits: 2,
  );

  static const List<Currency> all = [
    bdt,
    Currency(code: 'USD', symbol: r'$', name: 'US dollar', minorUnitDigits: 2),
    Currency(code: 'EUR', symbol: '€', name: 'Euro', minorUnitDigits: 2),
    Currency(
      code: 'GBP',
      symbol: '£',
      name: 'British pound',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'INR',
      symbol: '₹',
      name: 'Indian rupee',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'PKR',
      symbol: 'Rs',
      name: 'Pakistani rupee',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'SAR',
      symbol: 'SAR',
      name: 'Saudi riyal',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'AED',
      symbol: 'AED',
      name: 'UAE dirham',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'MYR',
      symbol: 'RM',
      name: 'Malaysian ringgit',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'SGD',
      symbol: r'S$',
      name: 'Singapore dollar',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'AUD',
      symbol: r'A$',
      name: 'Australian dollar',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'CAD',
      symbol: r'C$',
      name: 'Canadian dollar',
      minorUnitDigits: 2,
    ),
    Currency(
      code: 'JPY',
      symbol: '¥',
      name: 'Japanese yen',
      minorUnitDigits: 0,
    ),
  ];

  static const Currency defaultCurrency = bdt;

  static Currency? byCode(String code) {
    for (final currency in all) {
      if (currency.code == code) return currency;
    }
    return null;
  }
}
