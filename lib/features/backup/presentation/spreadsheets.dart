import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/time/user_clock.dart';
import '../../finance/domain/finance_use_cases.dart';
import '../../finance/domain/transaction.dart';
import '../../finance/domain/transaction_type.dart';
import '../../finance/domain/transaction_use_cases.dart';
import '../../finance/presentation/finance_labels.dart';
import '../../finance/presentation/ledger_line.dart';
import '../../finance/presentation/user_context.dart';
import '../../health/domain/health_use_cases.dart';
import '../../health/domain/meal_use_cases.dart';
import '../../health/domain/medicine.dart';
import '../../health/domain/medicine_use_cases.dart';
import '../../health/presentation/health_labels.dart';
import '../../health/presentation/meal_labels.dart';
import '../../profile/domain/app_language.dart';
import '../../time/domain/time_use_cases.dart';
import '../../time/presentation/time_labels.dart';

enum SheetKind { money, time, health }

/// The records as tables a person can read. Words follow the app language;
/// numbers stay plain so a spreadsheet can add them up.
class Spreadsheets {
  const Spreadsheets();

  static const _from = CalendarDay(2000, 1, 1);
  static const _to = CalendarDay(2200, 1, 1);
  static const _numbers = AppLanguage.english;

  UserClock get _clock => Get.find<UserContext>().clock.value;

  String _time(DateTime utc) => clockText(_clock.minutesOfDay(utc), _numbers);

  /// The heading row, then one row per record, oldest first. Only the heading
  /// when there is nothing.
  Future<List<List<String>>> rows(SheetKind kind, AppLanguage language) =>
      switch (kind) {
        SheetKind.money => _money(language),
        SheetKind.time => _timeLog(),
        SheetKind.health => _health(language),
      };

  Future<List<List<String>>> _money(AppLanguage language) async {
    final accounts = {
      for (final a in await Get.find<WatchAccounts>()(
        includeArchived: true,
      ).first)
        a.id: a,
    };
    final categories = {
      for (final c in await Get.find<WatchCategories>()().first) c.id: c,
    };
    final all = [...await Get.find<WatchTransactions>()().first]
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));

    String type(Transaction t) => switch (t.type) {
      TransactionType.expense => Strings.segExpense.text,
      TransactionType.income => Strings.segIncome.text,
      TransactionType.transfer =>
        t.direction == TransferDirection.incoming
            ? Strings.exportTransferIn.text
            : Strings.exportTransferOut.text,
    };

    int digitsOf(Transaction t) =>
        accounts[t.accountId]?.currency.minorUnitDigits ?? 2;

    String item(TransactionItem i, int digits) => [
      i.name,
      if (i.quantityMilli != null)
        NumberText.decimal(i.quantityMilli! / 1000, group: false),
      if (i.unit != null) itemUnitLabel(i.unit!).text,
      if (i.amountMinor != null) '= ${_amount(i.amountMinor!, digits)}',
    ].join(' ');

    return [
      [
        Strings.exportDate.text,
        Strings.exportTime.text,
        Strings.exportType.text,
        Strings.exportAccount.text,
        Strings.exportCategory.text,
        Strings.exportAmount.text,
        Strings.exportCurrency.text,
        Strings.exportNote.text,
        Strings.exportItems.text,
      ],
      for (final t in all)
        [
          '${_clock.dayOf(t.occurredAt)}',
          _time(t.occurredAt),
          type(t),
          accounts[t.accountId]?.name ?? '',
          if (categories[t.categoryId] case final c?) categoryLabel(c) else '',
          _amount(t.amountMinor, digitsOf(t)),
          accounts[t.accountId]?.currency.code ?? '',
          t.note ?? '',
          t.items.map((i) => item(i, digitsOf(t))).join('; '),
        ],
    ];
  }

  String _amount(int minor, int digits) =>
      NumberText.plainAmount(minor, digits);

  Future<List<List<String>>> _timeLog() async {
    final activities = {
      for (final c in await Get.find<WatchActivityCategories>()().first)
        c.id: c,
    };
    final all = [...await Get.find<WatchTimeEntries>()(_from, _to).first]
      ..sort((a, b) => a.day.compareTo(b.day));
    return [
      [
        Strings.exportDate.text,
        Strings.exportActivity.text,
        Strings.exportTopic.text,
        Strings.exportMinutes.text,
        Strings.exportNote.text,
      ],
      for (final e in all)
        [
          '${e.day}',
          if (activities[e.categoryId] case final c?) activityLabel(c) else '',
          e.topic,
          '${e.minutes}',
          e.note ?? '',
        ],
    ];
  }

  Future<List<List<String>>> _health(AppLanguage language) async {
    final from = DateTime.utc(_from.year);
    final to = DateTime.utc(_to.year);
    final records = await Get.find<WatchHealthRecords>()(from, to).first;
    final meals = await Get.find<WatchMeals>()(from, to).first;
    final medicines = {
      for (final m in await Get.find<WatchMedicines>()().first) m.id: m,
    };
    final doses = await Get.find<WatchDoseLogs>()(_from, _to).first;

    // Each row with a sortable moment: day, then minutes since midnight.
    final rows = <(CalendarDay, int, List<String>)>[];
    void add(
      CalendarDay day,
      int minutes,
      String type,
      String value,
      String detail,
      String note,
    ) => rows.add((
      day,
      minutes,
      ['$day', clockText(minutes, _numbers), type, value, detail, note],
    ));

    for (final r in records) {
      add(
        _clock.dayOf(r.recordedAt),
        _clock.minutesOfDay(r.recordedAt),
        kindLabel(r.kind).text,
        recordValue(r, _numbers),
        recordDetail(r, _numbers) ?? '',
        r.note ?? '',
      );
    }
    for (final m in meals) {
      add(
        _clock.dayOf(m.eatenAt),
        _clock.minutesOfDay(m.eatenAt),
        mealTypeLabel(m.type).text,
        mealSummary(m, language),
        mealAmountLabel(m.amount).text,
        m.note ?? '',
      );
    }
    for (final d in doses) {
      final medicine = medicines[d.medicineId];
      add(
        d.day,
        d.slot,
        Strings.exportMedicine.text,
        medicine == null ? '' : '${medicine.name} ${medicine.dose}'.trim(),
        d.status == DoseStatus.taken
            ? Strings.exportTaken.text
            : Strings.exportSkipped.text,
        '',
      );
    }
    rows.sort((a, b) {
      final byDay = a.$1.compareTo(b.$1);
      return byDay != 0 ? byDay : a.$2.compareTo(b.$2);
    });
    return [
      [
        Strings.exportDate.text,
        Strings.exportTime.text,
        Strings.exportType.text,
        Strings.exportValue.text,
        Strings.exportDetail.text,
        Strings.exportNote.text,
      ],
      for (final r in rows) r.$3,
    ];
  }
}
