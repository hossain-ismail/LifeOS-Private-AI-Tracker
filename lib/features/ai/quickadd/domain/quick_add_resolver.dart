import 'dart:math' as math;

import '../../../finance/domain/account.dart';
import '../../../finance/domain/account_type.dart';
import '../../../finance/domain/category.dart';
import '../../../finance/domain/transaction.dart';
import '../../../finance/domain/transaction_type.dart';
import '../../../health/domain/health_record.dart';
import '../../../health/domain/medicine.dart';
import '../../../health/domain/medicine_rules.dart';
import '../../../profile/domain/currency.dart';
import '../../../time/domain/time_entry.dart';
import '../../../../shared/format/current_language.dart';
import '../../../../shared/format/number_text.dart';
import '../../../../shared/time/user_clock.dart';
import '../../guardrails/domain/text_normalizer.dart';
import 'quick_add_card.dart';
import 'quick_add_item.dart';
import 'quick_lexicon.dart';

/// A transaction already saved, for spotting repeats and odd amounts.
class RecentMoney {
  const RecentMoney({
    required this.amountMinor,
    required this.day,
    required this.type,
    required this.categoryId,
  });

  final int amountMinor;
  final CalendarDay day;
  final TransactionType type;
  final String categoryId;
}

/// What the resolver knows about the user.
class ResolveData {
  const ResolveData({
    required this.accounts,
    required this.categories,
    required this.activities,
    required this.medicines,
    required this.currency,
    required this.clock,
    required this.lexicon,
    this.recent = const [],
  });

  final List<Account> accounts;
  final List<Category> categories;
  final List<ActivityCategory> activities;
  final List<Medicine> medicines;
  final Currency currency;
  final UserClock clock;
  final QuickLexicon lexicon;
  final List<RecentMoney> recent;
}

/// Turns a proposed record into a card: the user's own account, category and
/// medicine, a real date and time, and the draft the manual forms would make.
///
/// It never guesses. A named account the user does not have, a medicine not
/// in their list, a walk with no duration: each becomes a [CardProblem] the
/// user settles on the card.
class QuickAddResolver {
  QuickAddResolver(this.data);

  final ResolveData data;

  /// An amount this big (in whole units) gets a second-look warning.
  static const int largeAmountUnits = 50000;

  static const Map<String, String> _expenseKeys = {'other': 'other_expense'};
  static const Map<String, String> _incomeKeys = {'other': 'other_income'};
  static const Map<String, String> _activityKeys = {'other': 'other_time'};

  /// The note saved with a purchase: "Egg (4 pcs)". Without a quantity it is
  /// just the name, started with a capital letter.
  static String? noteFor(ProposedItem item) {
    final what = item.what?.trim() ?? '';
    final q = item.quantity;
    if (what.isEmpty && q == null) return null;
    final name = what.isEmpty ? '' : what[0].toUpperCase() + what.substring(1);
    if (q == null) return name;
    final language = currentLanguage();
    final number = NumberText.digits(
      q == q.truncate() ? '${q.truncate()}' : '$q',
      language,
    );
    final amount = item.quantityUnit == null
        ? number
        : '$number ${item.quantityUnit}';
    return name.isEmpty ? amount : '$name ($amount)';
  }

  QuickAddCard resolve(
    ProposedItem item, {
    CardChoices choices = const CardChoices(),
  }) {
    switch (item.kind) {
      case QuickAddKind.expense:
      case QuickAddKind.income:
        return _money(item, choices);
      case QuickAddKind.transfer:
        return _transfer(item, choices);
      case QuickAddKind.time:
        return _time(item, choices);
      case QuickAddKind.sleep:
        return _sleep(item);
      case QuickAddKind.bp:
        return _health(
          item,
          (at) => BpRecord(
            id: '',
            recordedAt: at,
            note: null,
            systolic: item.systolic!,
            diastolic: item.diastolic!,
            pulse: item.pulse,
          ),
        );
      case QuickAddKind.glucose:
        return _health(item, (at) {
          final v = item.value!;
          return GlucoseRecord(
            id: '',
            recordedAt: at,
            note: null,
            valueX100: (v * 100).round(),
            // 7.2 is mmol/L; 120 is mg/dL.
            unit: v < 40 ? GlucoseUnit.mmol : GlucoseUnit.mgdl,
            context: switch (item.context) {
              'fasting' => GlucoseContext.fasting,
              'after_meal' => GlucoseContext.postMeal,
              _ => GlucoseContext.random,
            },
          );
        });
      case QuickAddKind.weight:
        return _health(
          item,
          (at) => MetricRecord(
            id: '',
            recordedAt: at,
            note: null,
            metric: HealthKind.weight,
            valueX100: (item.value! * 100).round(),
          ),
        );
      case QuickAddKind.exercise:
        return _exercise(item, choices);
      case QuickAddKind.medicine:
        return _medicine(item);
    }
  }

  // ---------------------------------------------------------------- when

  CalendarDay _day(ProposedItem i) => data.clock.today().addDays(i.dayOffset);

  int? _minutes(String? hhmm) {
    if (hhmm == null) return null;
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// The moment for a record: the time the user said (never in the future),
  /// otherwise now for today and noon for another day.
  DateTime _moment(ProposedItem i) {
    final day = _day(i);
    final said = _minutes(i.timeOfDay);
    if (said == null) return data.clock.momentFor(day);
    final at = data.clock.momentAt(day, said);
    final now = data.clock.now();
    return at.isAfter(now) ? now : at;
  }

  // --------------------------------------------------------------- names

  static String _norm(String s) =>
      TextNormalizer.lower(TextNormalizer.normalize(s));

  Account? _account(String? name) {
    if (name == null) return null;
    final key = _norm(name);
    final open = data.accounts.where((a) => !a.archived).toList();
    // 1. The user's own name, exactly.
    for (final a in open) {
      if (_norm(a.name) == key) return a;
    }
    // 2. A known word for it (bkash, বিকাশ ...): the name holds one of them.
    final lexKey = data.lexicon.accounts.containsKey(key)
        ? key
        : data.lexicon.accounts.entries
              .where((e) => e.value.contains(key))
              .map((e) => e.key)
              .firstOrNull;
    if (lexKey != null) {
      final forms = data.lexicon.accounts[lexKey]!;
      for (final a in open) {
        final n = _norm(a.name);
        if (forms.any((f) => n == f || n.contains(f))) return a;
      }
      // 3. "cash" and "bank" can also be found by what kind of account it is,
      //    but only when there is exactly one such account.
      final type = lexKey == 'cash'
          ? AccountType.cash
          : lexKey == 'bank'
          ? AccountType.bank
          : null;
      if (type != null) {
        final same = open.where((a) => a.type == type).toList();
        if (same.length == 1) return same.single;
      }
    }
    return null;
  }

  Account? get _defaultAccount {
    final open = data.accounts.where((a) => !a.archived).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return open.isEmpty ? null : open.first;
  }

  Account? _accountById(String? id) {
    if (id == null) return null;
    for (final a in data.accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  Category? _category(ProposedItem i, CategoryType type, CardChoices choices) {
    final all = data.categories
        .where((c) => c.type == type && !c.archived)
        .toList();
    if (choices.categoryId != null) {
      for (final c in all) {
        if (c.id == choices.categoryId) return c;
      }
    }
    final said = _norm(i.category ?? '');
    final words = _norm(i.what ?? '').split(' ');
    // The user's own category named in the message beats a built-in one.
    for (final c in all.where((c) => c.name != null)) {
      final n = _norm(c.name!);
      if (n == said || words.contains(n)) return c;
    }
    final keys = type == CategoryType.expense ? _expenseKeys : _incomeKeys;
    final want = keys[said] ?? said.replaceAll(' ', '_');
    for (final c in all) {
      if (c.systemKey == want) return c;
    }
    final other = type == CategoryType.expense
        ? 'other_expense'
        : 'other_income';
    for (final c in all) {
      if (c.systemKey == other) return c;
    }
    return all.isEmpty ? null : all.first;
  }

  ActivityCategory? _activity(ProposedItem i, CardChoices choices) {
    final all = data.activities.where((c) => !c.archived).toList();
    if (choices.categoryId != null) {
      for (final c in all) {
        if (c.id == choices.categoryId) return c;
      }
    }
    final said = _norm(i.category ?? '');
    final words = _norm(i.what ?? '').split(' ');
    for (final c in all.where((c) => c.name != null)) {
      final n = _norm(c.name!);
      if (n == said || words.contains(n)) return c;
    }
    final want = _activityKeys[said] ?? said;
    for (final c in all) {
      if (c.systemKey == want) return c;
    }
    for (final c in all) {
      if (c.systemKey == 'other_time') return c;
    }
    return all.isEmpty ? null : all.first;
  }

  // --------------------------------------------------------------- money

  int _minor(double amount) =>
      (amount * math.pow(10, data.currency.minorUnitDigits)).round();

  List<CardWarning> _moneyWarnings(
    int minor,
    TransactionType type,
    String categoryId,
    CalendarDay day,
  ) {
    final warnings = <CardWarning>[];
    final unit = math.pow(10, data.currency.minorUnitDigits).toInt();
    var large = minor >= largeAmountUnits * unit;
    final same =
        data.recent
            .where((r) => r.type == type && r.categoryId == categoryId)
            .map((r) => r.amountMinor)
            .toList()
          ..sort();
    if (same.length >= 3) {
      final median = same[same.length ~/ 2];
      if (median > 0 && minor >= 10 * median && minor >= 1000 * unit) {
        large = true;
      }
    }
    if (large) warnings.add(CardWarning.largeAmount);
    if (data.recent.any(
      (r) => r.type == type && r.amountMinor == minor && r.day == day,
    )) {
      warnings.add(CardWarning.possibleDuplicate);
    }
    return warnings;
  }

  QuickAddCard _money(ProposedItem item, CardChoices choices) {
    final isIncome = item.kind == QuickAddKind.income;
    final type = isIncome ? TransactionType.income : TransactionType.expense;
    final minor = _minor(item.amount!);
    final category = _category(
      item,
      isIncome ? CategoryType.income : CategoryType.expense,
      choices,
    );

    final problems = <CardProblem>[];
    Account? account;
    if (choices.accountId != null) {
      account = _accountById(choices.accountId);
    } else if (item.account != null) {
      account = _account(item.account);
      if (account == null) problems.add(CardProblem.unknownAccount);
    } else {
      account = _defaultAccount;
    }
    if (account == null && problems.isEmpty) {
      problems.add(CardProblem.needsAccount);
    }
    if (minor <= 0) problems.add(CardProblem.badAmount);
    if (category == null) problems.add(CardProblem.noCategory);

    final day = _day(item);
    if (problems.isNotEmpty) {
      return QuickAddCard(
        source: item,
        draft: null,
        problems: problems,
        category: category,
      );
    }
    return QuickAddCard(
      source: item,
      draft: MoneyCardDraft(
        TransactionDraft(
          type: type,
          accountId: account!.id,
          categoryId: category!.id,
          amountMinor: minor,
          occurredAt: _moment(item),
          note: noteFor(item),
          source: TransactionSource.aiChat,
        ),
      ),
      warnings: _moneyWarnings(minor, type, category.id, day),
      accountName: account.name,
      category: category,
    );
  }

  QuickAddCard _transfer(ProposedItem item, CardChoices choices) {
    final problems = <CardProblem>[];
    final from = choices.accountId != null
        ? _accountById(choices.accountId)
        : _account(item.account);
    final to = choices.toAccountId != null
        ? _accountById(choices.toAccountId)
        : _account(item.toAccount);
    if (from == null || to == null) problems.add(CardProblem.unknownAccount);
    if (from != null && to != null && from.id == to.id) {
      problems.add(CardProblem.sameAccount);
    }
    final minor = _minor(item.amount!);
    if (minor <= 0) problems.add(CardProblem.badAmount);
    if (problems.isNotEmpty) {
      return QuickAddCard(
        source: item,
        draft: null,
        problems: problems,
        accountName: from?.name,
        toAccountName: to?.name,
      );
    }
    return QuickAddCard(
      source: item,
      draft: TransferCardDraft(
        TransferDraft(
          fromAccountId: from!.id,
          toAccountId: to!.id,
          amountMinor: minor,
          occurredAt: _moment(item),
          note: item.what,
          source: TransactionSource.aiChat,
        ),
      ),
      warnings: [
        if (minor >=
            largeAmountUnits * math.pow(10, data.currency.minorUnitDigits))
          CardWarning.largeAmount,
      ],
      accountName: from.name,
      toAccountName: to.name,
    );
  }

  // ---------------------------------------------------------------- time

  QuickAddCard _time(ProposedItem item, CardChoices choices) {
    final category = _activity(item, choices);
    if (category == null) {
      return QuickAddCard(
        source: item,
        draft: null,
        problems: const [CardProblem.noCategory],
      );
    }
    return QuickAddCard(
      source: item,
      draft: TimeCardDraft(
        TimeEntryDraft(
          categoryId: category.id,
          topic: item.what ?? '',
          minutes: item.minutes!,
          day: _day(item),
        ),
      ),
      activity: category,
    );
  }

  // -------------------------------------------------------------- health

  QuickAddCard _health(
    ProposedItem item,
    HealthRecord Function(DateTime at) make,
  ) => QuickAddCard(source: item, draft: HealthCardDraft(make(_moment(item))));

  QuickAddCard _sleep(ProposedItem item) {
    final day = _day(item);
    final now = data.clock.now();
    var end = data.clock.momentAt(day, 7 * 60);
    if (end.isAfter(now)) end = now;
    return QuickAddCard(
      source: item,
      draft: HealthCardDraft(
        SleepRecord(
          id: '',
          note: null,
          startAt: end.subtract(Duration(minutes: item.minutes!)),
          endAt: end,
        ),
      ),
    );
  }

  QuickAddCard _exercise(ProposedItem item, CardChoices choices) {
    final minutes = choices.minutes ?? item.minutes;
    if (minutes == null) {
      return QuickAddCard(
        source: item,
        draft: null,
        problems: const [CardProblem.needsMinutes],
      );
    }
    final said = _norm(item.what ?? '');
    final activity = RegExp(r'walk|হাঁট|হেঁট|hatl|hetec|hetes').hasMatch(said)
        ? Activity.walking
        : RegExp(r'run|jog|দৌড়|doura|dour').hasMatch(said)
        ? Activity.running
        : RegExp(r'cycl|সাইকেল').hasMatch(said)
        ? Activity.cycling
        : RegExp(r'swim|সাঁতার').hasMatch(said)
        ? Activity.swimming
        : RegExp(r'gym|workout|জিম|ব্যায়াম').hasMatch(said)
        ? Activity.gym
        : said.contains('yoga') || said.contains('যোগ')
        ? Activity.yoga
        : Activity.other;
    return QuickAddCard(
      source: item,
      draft: HealthCardDraft(
        ExerciseRecord(
          id: '',
          recordedAt: _moment(item),
          note: null,
          activity: activity,
          minutes: minutes,
          intensity: Intensity.moderate,
          distanceX100: item.km == null ? null : (item.km! * 100).round(),
        ),
      ),
    );
  }

  QuickAddCard _medicine(ProposedItem item) {
    final day = _day(item);
    final name = _norm(item.what ?? '');
    Medicine? found;
    for (final m in data.medicines) {
      if (m.startDay.compareTo(day) > 0) continue;
      if (m.endDay != null && m.endDay!.compareTo(day) < 0) continue;
      final n = _norm(m.name);
      if (n == name ||
          (name.length >= 3 && (n.contains(name) || name.contains(n)))) {
        found = m;
        break;
      }
    }
    if (found == null) {
      return QuickAddCard(
        source: item,
        draft: null,
        problems: const [CardProblem.unknownMedicine],
      );
    }
    if (found.times.isEmpty) {
      return QuickAddCard(
        source: item,
        draft: null,
        problems: const [CardProblem.noDoseSlot],
      );
    }
    final target =
        _minutes(item.timeOfDay) ??
        (day == data.clock.today()
            ? data.clock.minutesOfDay(data.clock.now())
            : found.times.first);
    final times = [...found.times]..sort();
    var slot = times.first;
    for (final t in times) {
      if ((t - target).abs() < (slot - target).abs()) slot = t;
    }
    return QuickAddCard(
      source: item,
      draft: DoseCardDraft(Dose(found, day, slot)),
    );
  }
}
