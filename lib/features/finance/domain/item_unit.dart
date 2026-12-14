/// A unit a product can be bought in, as people in Bangladesh say it.
/// Saved by name.
enum ItemUnit {
  pcs('pcs', 1, 1),
  hali('pcs', 4, 1),
  dozen('pcs', 12, 1),
  tray('pcs', 30, 1),
  kg('kg', 1, 1),
  gram('kg', 1, 1000),
  pao('kg', 1, 4),
  litre('l', 1, 1),
  ml('l', 1, 1000),
  packet('packet', 1, 1),
  other('other', 1, 1);

  const ItemUnit(this.baseUnit, this._numerator, this._denominator);

  /// What this unit is counted in once converted: pieces, kilograms, litres,
  /// packets, or "other" when it cannot be compared.
  final String baseUnit;
  final int _numerator;
  final int _denominator;

  /// [quantityMilli] (thousandths of this unit) in thousandths of the base
  /// unit: 2 hali (2000) is 8 pieces (8000). Whole-number arithmetic, so it
  /// is exact; a fraction smaller than one thousandth is dropped.
  int toBaseMilli(int quantityMilli) =>
      quantityMilli * _numerator ~/ _denominator;

  static ItemUnit? fromName(String? name) {
    for (final unit in values) {
      if (unit.name == name) return unit;
    }
    return null;
  }
}
