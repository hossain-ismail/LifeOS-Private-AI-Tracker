/// What kind of record a line of the user's message describes.
enum QuickAddKind {
  expense,
  income,
  transfer,
  time,
  sleep,
  bp,
  glucose,
  weight,
  exercise,
  medicine,
}

/// The fields a kind needs before it can become a card. A missing one turns
/// into a question for the user, never a guess.
enum QuickAddField {
  amount,
  account,
  toAccount,
  what,
  minutes,
  systolic,
  diastolic,
  value,
}

/// One record the model proposes. Nothing here is saved or trusted yet.
class ProposedItem {
  const ProposedItem({
    required this.kind,
    this.amount,
    this.what,
    this.category,
    this.account,
    this.toAccount,
    this.minutes,
    this.systolic,
    this.diastolic,
    this.pulse,
    this.value,
    this.km,
    this.context,
    this.dayOffset = 0,
    this.timeOfDay,
    this.quantity,
    this.quantityUnit,
  });

  final QuickAddKind kind;

  /// Money: the amount in the user's currency (not minor units).
  final double? amount;

  /// A short name: what was bought, the activity, the medicine, the exercise.
  final String? what;

  /// One of the user's own category names, when the model could pick one.
  final String? category;
  final String? account;
  final String? toAccount;
  final int? minutes;
  final int? systolic;
  final int? diastolic;
  final int? pulse;

  /// A measurement: glucose or weight.
  final double? value;
  final double? km;

  /// For glucose: "fasting" or "after_meal".
  final String? context;

  /// 0 = today, -1 = yesterday, and so on. Dart works out the real date.
  final int dayOffset;

  /// "HH:MM", when the user said a time.
  final String? timeOfDay;

  /// How many were bought ("4" of "4 pcs egg"), and the unit as written.
  /// Only for money records; the amount stays the price.
  final double? quantity;
  final String? quantityUnit;

  ProposedItem copyWith({
    int? dayOffset,
    String? category,
    String? account,
    String? what,
    int? minutes,
  }) => ProposedItem(
    kind: kind,
    amount: amount,
    what: what ?? this.what,
    category: category ?? this.category,
    account: account ?? this.account,
    toAccount: toAccount,
    minutes: minutes ?? this.minutes,
    systolic: systolic,
    diastolic: diastolic,
    pulse: pulse,
    value: value,
    km: km,
    context: context,
    dayOffset: dayOffset ?? this.dayOffset,
    timeOfDay: timeOfDay,
    quantity: quantity,
    quantityUnit: quantityUnit,
  );

  /// This record with one missing field filled in by the user.
  ProposedItem fill(QuickAddField field, {num? number, String? text}) =>
      ProposedItem(
        kind: kind,
        amount: field == QuickAddField.amount ? number?.toDouble() : amount,
        what: field == QuickAddField.what ? text : what,
        category: category,
        account: field == QuickAddField.account ? text : account,
        toAccount: field == QuickAddField.toAccount ? text : toAccount,
        minutes: field == QuickAddField.minutes ? number?.toInt() : minutes,
        systolic: field == QuickAddField.systolic ? number?.toInt() : systolic,
        diastolic: field == QuickAddField.diastolic
            ? number?.toInt()
            : diastolic,
        pulse: pulse,
        value: field == QuickAddField.value ? number?.toDouble() : value,
        km: km,
        context: context,
        dayOffset: dayOffset,
        timeOfDay: timeOfDay,
        quantity: quantity,
        quantityUnit: quantityUnit,
      );

  /// Fields this kind needs that the model did not give.
  List<QuickAddField> get missing {
    bool none(Object? v) => v == null || (v is String && v.trim().isEmpty);
    switch (kind) {
      case QuickAddKind.expense:
      case QuickAddKind.income:
        return [if (none(amount)) QuickAddField.amount];
      case QuickAddKind.transfer:
        return [
          if (none(amount)) QuickAddField.amount,
          if (none(account)) QuickAddField.account,
          if (none(toAccount)) QuickAddField.toAccount,
        ];
      case QuickAddKind.time:
        return [
          if (none(what)) QuickAddField.what,
          if (none(minutes)) QuickAddField.minutes,
        ];
      case QuickAddKind.sleep:
        return [if (none(minutes)) QuickAddField.minutes];
      case QuickAddKind.bp:
        return [
          if (none(systolic)) QuickAddField.systolic,
          if (none(diastolic)) QuickAddField.diastolic,
        ];
      case QuickAddKind.glucose:
      case QuickAddKind.weight:
        return [if (none(value)) QuickAddField.value];
      case QuickAddKind.exercise:
        return [if (none(minutes) && none(km)) QuickAddField.minutes];
      case QuickAddKind.medicine:
        return [if (none(what)) QuickAddField.what];
    }
  }
}
