import '../../../../app/edition.dart';

import 'dart:math' as math;

import '../../../../app/translations/app_string.dart';
import '../../../../app/translations/strings.dart';
import '../../../../shared/format/date_text.dart';
import '../../../../shared/format/duration_text.dart';
import '../../../../shared/format/number_text.dart';
import '../../../../shared/time/user_clock.dart';
import '../../../documents/domain/document.dart';
import '../../../finance/domain/budget_status.dart';
import '../../../finance/domain/category.dart';
import '../../../goals/domain/goal.dart';
import '../../../finance/domain/report_math.dart';
import '../../../finance/presentation/finance_labels.dart';
import '../../../health/domain/health_record.dart';
import '../../../health/domain/medicine_rules.dart';
import '../../../health/presentation/health_labels.dart';
import '../../../profile/domain/app_language.dart';
import '../../../profile/domain/currency.dart';
import '../../../time/domain/time_entry.dart';
import '../../../time/presentation/time_labels.dart';
import '../domain/ask_period.dart';
import '../domain/ask_query.dart';
import '../../../finance/presentation/ledger_line.dart';
import '../domain/ask_result.dart';
import '../domain/purchases.dart';

/// The words of an answer: a sentence and, for lists, the lines under it.
class AskAnswer {
  const AskAnswer(this.text, [this.lines = const []]);

  final String text;
  final List<String> lines;

  @override
  String toString() => [text, ...lines].join('\n');
}

/// Writes the answer from fixed sentences. Every number comes from the
/// result (computed by Dart from the user's records); nothing is invented,
/// and an empty result says so.
class AskAnswerFormatter {
  AskAnswerFormatter({
    required this.language,
    required this.currency,
    required this.today,
    required this.dayOf,
    required this.categories,
    required this.activities,
  });

  final AppLanguage language;
  final Currency currency;
  final CalendarDay today;
  final CalendarDay Function(DateTime utc) dayOf;
  final List<Category> categories;
  final List<ActivityCategory> activities;

  String _money(int minor) =>
      NumberText.money(minor, currency, language: language);
  String _duration(int minutes) => DurationText.format(minutes, language);
  String _digits(Object n) => NumberText.digits('$n', language);
  String _number(double v) =>
      NumberText.decimal(v, language: language, group: false);
  String _day(CalendarDay d) => DateText.dayMonth(d, today, language);

  String _period(AskPeriod p, DayRange range) => switch (p.kind) {
    AskPeriodKind.today => Strings.askPeriodToday.text,
    AskPeriodKind.yesterday => Strings.askPeriodYesterday.text,
    AskPeriodKind.lastNight => Strings.askPeriodLastNight.text,
    AskPeriodKind.thisWeek => Strings.askPeriodThisWeek.text,
    AskPeriodKind.lastWeek => Strings.askPeriodLastWeek.text,
    AskPeriodKind.last7Days => Strings.askPeriodLast7.text,
    AskPeriodKind.last30Days => Strings.askPeriodLast30.text,
    AskPeriodKind.lastNDays => Strings.askPeriodLastN.withParams({
      'n': _digits(p.n ?? 1),
    }),
    AskPeriodKind.thisMonth => Strings.askPeriodThisMonth.text,
    AskPeriodKind.lastMonth => Strings.askPeriodLastMonth.text,
    AskPeriodKind.thisYear => Strings.askPeriodThisYear.text,
    AskPeriodKind.lastYear => Strings.askPeriodLastYear.text,
    AskPeriodKind.allTime => Strings.askPeriodAllTime.text,
    AskPeriodKind.weekday => Strings.askPeriodOnDay.withParams({
      'day': _day(range.first),
    }),
  };

  String _name(String name) {
    final key = name.toLowerCase();
    for (final c in categories) {
      if (c.name?.toLowerCase() == key) return c.name!;
    }
    final byKey = {
      'food': 'food',
      'groceries': 'groceries',
      'transport': 'transport',
      'rent': 'rent',
      'bills': 'bills',
      'shopping': 'shopping',
      'health': 'health',
      'education': 'education',
      'entertainment': 'entertainment',
      'salary': 'salary',
      'business': 'business',
      'gift': 'gift',
    }[key];
    for (final c in categories) {
      if (byKey != null && c.systemKey == byKey) return categoryLabel(c);
    }
    final act = {
      'learning': 'learning',
      'work': 'work',
      'reading': 'reading',
      'household': 'household',
      'hobby': 'hobby',
    }[key];
    for (final a in activities) {
      if (act != null && a.systemKey == act) return activityLabel(a);
    }
    return name;
  }

  AppString _perWord(AskPer per) => switch (per) {
    AskPer.day => Strings.askPerDay,
    AskPer.week => Strings.askPerWeek,
    AskPer.month => Strings.askPerMonth,
  };

  String _metricName(AskMetric m) => switch (m) {
    AskMetric.bp => Strings.askMetricBp.text,
    AskMetric.glucose => Strings.askMetricGlucose.text,
    AskMetric.weight => Strings.askMetricWeight.text,
    AskMetric.heartRate => Strings.askMetricHeart.text,
    _ => m.name,
  };

  /// What the documents say: the user's own words, copied.
  static AskAnswer documents(List<DocumentHit> hits) {
    if (hits.isEmpty) return AskAnswer(Strings.askDocsNone.text);
    return AskAnswer(Strings.askDocsFound.text, [
      for (final h in hits) '${h.title}: ${h.passage}',
    ]);
  }

  AskAnswer _stepCount(StepsResult r, String period) {
    if (!r.hasData) return AskAnswer(Strings.askStepsNone.text);
    if (r.daysCounted == 0) {
      return AskAnswer(
        Strings.askNoRecordsPeriod.withParams({'period': period}),
      );
    }
    final lines = <String>[];
    final String head;
    switch (r.query.agg) {
      case AskAgg.avg:
        head = Strings.askStepsAverage.withParams({
          'steps': _digits(_group(r.total ~/ r.daysCounted)),
          'period': period,
        });
        lines.add(
          Strings.askStepsDays.withParams({'days': _digits(r.daysCounted)}),
        );
      case AskAgg.max:
        head = Strings.askStepsBest.withParams({
          'steps': _digits(_group(r.bestSteps)),
          'day': _day(r.bestDay!),
          'period': period,
        });
      default:
        head = Strings.askSteps.withParams({
          'steps': _digits(_group(r.total)),
          'period': period,
        });
        final single = r.range.first == r.range.last;
        if (single && r.range.last == today) {
          lines.add(
            r.total >= r.goal
                ? Strings.askStepsGoalMet.withParams({
                    'goal': _digits(_group(r.goal)),
                  })
                : Strings.askStepsGoalLeft.withParams({
                    'left': _digits(_group(r.goal - r.total)),
                    'goal': _digits(_group(r.goal)),
                  }),
          );
        }
    }
    if (r.compareTotal != null) {
      final diff = r.total - r.compareTotal!;
      final p = {
        'steps': _digits(_group(diff.abs())),
        'other': _period(r.query.compareTo!, r.compareRange!),
        'was': _digits(_group(r.compareTotal!)),
      };
      lines.add(
        diff > 0
            ? Strings.askStepsMore.withParams(p)
            : diff < 0
            ? Strings.askStepsLess.withParams(p)
            : Strings.askStepsSame.withParams(p),
      );
    }
    return AskAnswer(head, lines);
  }

  /// 12345 as "12,345" (the digits follow the language afterwards).
  String _group(int n) {
    final s = n.abs().toString();
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
      out.write(s[i]);
    }
    return n < 0 ? '-$out' : '$out';
  }

  String _stateText(DoseState s) => switch (s) {
    DoseState.upcoming => Strings.medStateUpcoming.text,
    DoseState.due => Strings.medStateDue.text,
    DoseState.taken => Strings.medStateTaken.text,
    DoseState.skipped => Strings.medStateSkipped.text,
    DoseState.missed => Strings.medStateMissed.text,
  };

  String _doseText(DoseLine d) {
    final what = d.dose.isEmpty ? d.name : '${d.name} (${d.dose})';
    return '$what · ${clockText(d.slot, language)} — ${_stateText(d.state)}';
  }

  AskAnswer _doses(MedicineDosesResult r) {
    if (r.doses.isEmpty) {
      return AskAnswer(
        r.query.context == 'next'
            ? Strings.askMedNoNext.text
            : Strings.medNothingToday.text,
      );
    }
    if (r.next) {
      final d = r.doses.single;
      final tomorrow = d.day.compareTo(today) > 0;
      return AskAnswer(
        (tomorrow ? Strings.askMedNextTomorrow : Strings.askMedNext).text,
        [_doseText(d)],
      );
    }
    final taken = r.doses.where((d) => d.state == DoseState.taken).length;
    return AskAnswer(
      Strings.askMedToday.withParams({
        'done': _digits(taken),
        'total': _digits(r.doses.length),
      }),
      [for (final d in r.doses) _doseText(d)],
    );
  }

  AskAnswer _adherence(MedicineAdherenceResult r, String period) {
    String detail(Adherence a) => Strings.medAdherenceDetail.withParams({
      'taken': _digits(a.taken),
      'skipped': _digits(a.skipped),
      'missed': _digits(a.missed),
    });
    return AskAnswer(
      Strings.askMedAdherence.withParams({
        'period': period,
        'percent': _digits(r.total.percent ?? 0),
      }),
      [
        detail(r.total),
        if (r.rows.length > 1)
          for (final m in r.rows) '${m.name} — ${detail(m.adherence)}',
      ],
    );
  }

  AskAnswer _goals(GoalsResult r) {
    if (r.lines.isEmpty) return AskAnswer(Strings.goalsEmpty.text);
    String amount(GoalLine l, int v) =>
        l.metric.isDuration ? _duration(v) : _money(v);
    String what(GoalLine l) {
      final base = switch (l.metric) {
        GoalMetric.saving => Strings.goalMetricSaving.text,
        GoalMetric.timeLogged => Strings.goalMetricTime.text,
        GoalMetric.sleep => Strings.goalMetricSleep.text,
        GoalMetric.exercise => Strings.goalMetricExercise.text,
      };
      return l.activity == null
          ? base
          : '$base (${activityLabel(l.activity!)})';
    }

    String every(GoalPeriod p) => switch (p) {
      GoalPeriod.daily => Strings.goalPeriodDaily.text,
      GoalPeriod.weekly => Strings.goalPeriodWeekly.text,
      GoalPeriod.monthly => Strings.goalPeriodMonthly.text,
    };
    String row(GoalLine l) {
      final tail = l.met
          ? Strings.askGoalMet.text
          : l.done < 0 && l.metric == GoalMetric.saving
          ? Strings.goalSavedNegative.text
          : Strings.askGoalToGo.withParams({'amount': amount(l, l.remaining)});
      return '${what(l)} · ${every(l.period)} — '
          '${amount(l, l.done)} / ${amount(l, l.target)} '
          '(${_digits(l.percent)}%) · $tail';
    }

    final met = r.lines.where((l) => l.met).length;
    return AskAnswer(
      Strings.goalsSummary.withParams({
        'met': _digits(met),
        'total': _digits(r.lines.length),
      }),
      [for (final l in r.lines) row(l)],
    );
  }

  AskAnswer _budgets(BudgetResult r, String period) {
    if (r.lines.isEmpty) return AskAnswer(Strings.budgetsEmpty.text);
    String row(BudgetLine l) {
      final name = l.category == null
          ? Strings.budgetAllSpending.text
          : categoryLabel(l.category!);
      final rest = l.remainingMinor >= 0
          ? Strings.budgetLeft.withParams({'amount': _money(l.remainingMinor)})
          : Strings.budgetOver.withParams({
              'amount': _money(-l.remainingMinor),
            });
      return '$name — ${_money(l.spentMinor)} / ${_money(l.limitMinor)} · '
          '${Strings.budgetPercentUsed.withParams({'percent': _digits(l.percent)})} · $rest';
    }

    final anyOver = r.lines.any((l) => l.level == BudgetLevel.over);
    final anyNear = r.lines.any((l) => l.level == BudgetLevel.warning);
    final head = anyOver
        ? Strings.askBudgetOver
        : anyNear
        ? Strings.askBudgetNear
        : Strings.askBudgetWithin;
    return AskAnswer(head.withParams({'period': period}), [
      for (final l in r.lines) row(l),
    ]);
  }

  AskAnswer _forecast(ForecastResult r) {
    final f = r.forecast;
    if (f == null) return AskAnswer(Strings.askForecastTooSoon.text);
    final left = r.leftMinor;
    final budget = r.budgetMinor;
    return AskAnswer(
      Strings.askForecast.withParams({'amount': _money(f.projectedMinor)}),
      [
        Strings.askForecastSpent.withParams({'amount': _money(f.spentMinor)}),
        Strings.askForecastPace.withParams({
          'amount': _money(f.perDayMinor),
          'days': _digits(f.daysLeft),
        }),
        if (f.oneOffs > 0)
          Strings.askForecastOneOffs.withParams({'n': _digits(f.oneOffs)}),
        if (left == null)
          Strings.askForecastNoBalance.text
        else if (left >= 0)
          Strings.askForecastLeft.withParams({'amount': _money(left)})
        else
          Strings.askForecastShort.withParams({'amount': _money(-left)}),
        if (budget != null && f.projectedMinor > budget)
          Strings.askForecastOverBudget.withParams({
            'budget': _money(budget),
            'amount': _money(f.projectedMinor - budget),
          }),
        if (budget != null && f.projectedMinor <= budget)
          Strings.askForecastUnderBudget.withParams({
            'budget': _money(budget),
            'amount': _money(budget - f.projectedMinor),
          }),
      ],
    );
  }

  AskAnswer _afford(AffordResult r) {
    final price = r.priceMinor;
    if (price == null) return AskAnswer(Strings.askAffordNoPrice.text);
    final have = r.balanceMinor;
    if (have <= 0) return AskAnswer(Strings.askAffordNoBalance.text);
    final toCome = r.stillToSpendMinor;
    final left = have - price - (toCome ?? 0);
    final String verdict;
    if (price > have) {
      verdict = Strings.askAffordNo.withParams({'have': _money(have)});
    } else if (left < 0) {
      verdict = Strings.askAffordTight.withParams({'amount': _money(-left)});
    } else if (toCome == null) {
      verdict = Strings.askAffordNow.withParams({
        'amount': _money(have - price),
      });
    } else {
      verdict = Strings.askAffordYes.withParams({'amount': _money(left)});
    }
    final room = r.budgetRoomMinor;
    return AskAnswer(verdict, [
      if (price <= have)
        Strings.askAffordHave.withParams({'amount': _money(have)}),
      if (price <= have && toCome != null)
        Strings.askAffordToCome.withParams({'amount': _money(toCome)}),
      if (toCome == null) Strings.askAffordNoPace.text,
      if (room != null && price > room)
        Strings.askAffordOverBudget.withParams({
          'amount': _money(price - room),
        }),
      if (room != null && price <= room) Strings.askAffordInBudget.text,
      ..._affordUsual(r, price, have),
    ]);
  }

  /// "2.5", or "3" when it is whole: one decimal at most.
  String _tenths(double v) {
    final t = (v * 10).round();
    return _digits(t % 10 == 0 ? '${t ~/ 10}' : '${t ~/ 10}.${t % 10}');
  }

  /// How the price compares with the usual income, and what the usual
  /// saving would do about a shortfall. All numbers come from the records.
  List<String> _affordUsual(AffordResult r, int price, int have) {
    final u = r.usual;
    if (u == null || u.incomeMinor <= 0) return const [];
    final ratio = price / u.incomeMinor;
    final share = ratio < 1
        ? Strings.askAffordIncomePart.withParams({
            'percent': _digits(math.max(1, (ratio * 100).round())),
            'income': _money(u.incomeMinor),
          })
        : Strings.askAffordIncomeMonths.withParams({
            'months': _tenths(ratio),
            'income': _money(u.incomeMinor),
          });
    final String saving;
    if (u.savingMinor <= 0) {
      saving = Strings.askAffordNoSaving.text;
    } else if (price > have) {
      final missing = price - have;
      final months = (missing / u.savingMinor).ceil();
      saving =
          (months == 1
                  ? Strings.askAffordSavesOneMonth
                  : Strings.askAffordSavesMonths)
              .withParams({
                'amount': _money(u.savingMinor),
                'missing': _money(missing),
                'months': _digits(months),
              });
    } else {
      saving = Strings.askAffordSaves.withParams({
        'amount': _money(u.savingMinor),
      });
    }
    return [share, saving];
  }

  /// How many price lines an answer shows.
  static const int _priceLines = 5;

  /// "4", or "2.5" when it is not whole.
  String _quantity(double q) => NumberText.digits(
    q == q.roundToDouble() ? '${q.toInt()}' : '$q',
    language,
  );

  AskAnswer _item(ItemResult r, String period) {
    final item = r.query.item;
    if (item == null || r.bought.isEmpty) {
      return AskAnswer(Strings.askItemNone.withParams({'period': period}));
    }
    String line(({CalendarDay day, Purchase purchase}) b) {
      final p = b.purchase;
      final q = p.quantity;
      final amount = p.amountMinor!;
      final unit = p.itemUnit == null
          ? p.unit
          : itemUnitLabel(p.itemUnit!).text;
      return [
        _day(b.day),
        _money(amount),
        if (q != null) '${_quantity(q)}${unit == null ? '' : ' $unit'}',
        if (q != null && q > 1 && p.counted)
          Strings.askItemEach.withParams({
            'amount': _money((amount / q).round()),
          }),
      ].join(' · ');
    }

    final lines = [for (final b in r.bought.take(_priceLines)) line(b)];
    if (r.query.tool == AskTool.itemPrice) {
      return AskAnswer(Strings.askItemPrices.withParams({'item': item}), lines);
    }
    return AskAnswer(
      Strings.askItemSpent.withParams({
        'amount': _money(r.totalMinor),
        'item': item,
        'period': period,
        'n': _digits(r.bought.length),
      }),
      lines,
    );
  }

  AskAnswer _change(ChangeResult r, String period) {
    if (r.beforeMinor == 0) {
      return AskAnswer(
        Strings.askChangeNothingBefore.withParams({
          'period': period,
          'amount': _money(r.nowMinor),
        }),
      );
    }
    final difference = r.nowMinor - r.beforeMinor;
    final params = {
      'period': period,
      'now': _money(r.nowMinor),
      'before': _money(r.beforeMinor),
      'amount': _money(difference.abs()),
    };
    final head = difference > 0
        ? Strings.askChangeMore
        : difference < 0
        ? Strings.askChangeLess
        : Strings.askChangeSame;
    final biggest = r.biggest;
    return AskAnswer(head.withParams(params), [
      if (r.partial) Strings.askChangeSameDays.text,
      for (final row in r.rows)
        Strings.askChangeRow.withParams({
          'name': row.category == null ? '—' : categoryLabel(row.category!),
          'sign': row.nowMinor > row.beforeMinor ? '+' : '−',
          'amount': _money((row.nowMinor - row.beforeMinor).abs()),
          'now': _money(row.nowMinor),
          'before': _money(row.beforeMinor),
        }),
      if (biggest != null && difference > 0)
        Strings.askChangeBiggest.withParams({
          'what': [
            _money(biggest.amountMinor),
            if (biggest.note != null && biggest.note!.isNotEmpty) biggest.note!,
            _day(dayOf(biggest.occurredAt)),
          ].join(' · '),
        }),
    ]);
  }

  AskAnswer format(AskResult r) {
    final period = _period(r.query.period, r.range);
    switch (r) {
      case DocumentsResult():
        return documents(r.hits);
      case UnsupportedResult():
        return AskAnswer(
          (Edition.medical
                  ? Strings.askUnsupported
                  : Strings.askUnsupportedPlay)
              .text,
        );
      case ForecastResult():
        return _forecast(r);
      case BudgetResult():
        return _budgets(r, period);
      case GoalsResult():
        return _goals(r);
      case StepsResult():
        return _stepCount(r, period);
      case MedicineDosesResult():
        return _doses(r);
      case MedicineAdherenceResult():
        return _adherence(r, period);
      case AffordResult():
        return _afford(r);
      case ChangeResult():
        return _change(r, period);
      case ItemResult():
        return _item(r, period);
      case UnknownName():
        return AskAnswer(Strings.askUnknownName.withParams({'name': r.name}));
      case NoRecords():
        return AskAnswer(
          Strings.askNoRecordsPeriod.withParams({'period': period}),
        );
      case MoneyTotal():
        return _moneyTotal(r, period);
      case MoneyAverage():
        return AskAnswer(
          Strings.askAverageMoney.withParams({
            'amount': _money(r.averageMinor),
            'rate': _perWord(r.per).text,
            'period': period,
          }),
        );
      case CashflowResult():
        final lines = [
          if (r.spentPercent != null)
            Strings.askSpentPercent.withParams({
              'percent': _digits(r.spentPercent!),
            }),
        ];
        return AskAnswer(
          Strings.askCashflow.withParams({
            'period': period,
            'income': _money(r.incomeMinor),
            'expense': _money(r.expenseMinor),
            'net': _money(r.netMinor),
          }),
          lines,
        );
      case BreakdownResult():
        return _breakdown(r, period);
      case TransactionsResult():
        return AskAnswer(
          Strings.askLatestExpenses.withParams({'period': period}),
          [
            for (final t in r.items)
              [
                _day(dayOf(t.occurredAt)),
                if (r.categories[t.categoryId] != null)
                  categoryLabel(r.categories[t.categoryId]!),
                _money(t.amountMinor),
                if (t.note != null && t.note!.isNotEmpty) t.note!,
              ].join(' · '),
          ],
        );
      case BalanceResult():
        return AskAnswer(Strings.askBalances.text, [
          for (final e in r.rows)
            '${e.account.name} — ${_money(e.balanceMinor)}',
        ]);
      case TimeTotal():
        return _timeTotal(r, period);
      case TimeAverage():
        return AskAnswer(
          Strings.askAverageTime.withParams({
            'duration': _duration(r.averageMinutes),
            'rate': _perWord(r.per).text,
            'period': period,
          }),
        );
      case TimeEntriesResult():
        final header = r.query.sort == AskSort.longest
            ? Strings.askLongestEntries.withParams({'period': period})
            : Strings.askLatestEntries.text;
        return AskAnswer(header, [
          for (final e in r.entries)
            [
              _day(e.day),
              if (r.activities[e.categoryId] != null)
                activityLabel(r.activities[e.categoryId]!),
              if (e.topic.isNotEmpty) e.topic,
              _duration(e.minutes),
            ].join(' · '),
        ]);
      case SleepResult():
        return switch (r.query.agg) {
          AskAgg.avg => AskAnswer(
            Strings.askSleepAverage.withParams({
              'duration': _duration(r.minutes),
              'period': period,
            }),
          ),
          AskAgg.min => AskAnswer(
            Strings.askSleepShortest.withParams({
              'period': period,
              'duration': _duration(r.minutes),
              'day': _day(r.night!),
            }),
          ),
          _ => AskAnswer(
            Strings.askSleepTotal.withParams({
              'duration': _duration(r.minutes),
              'period': period,
            }),
          ),
        };
      case StatResult():
        return _stat(r, period);
      case ExerciseResult():
        return AskAnswer(
          Strings.askExercise.withParams({
            'duration': _duration(r.minutes),
            'days': _digits(r.activeDays),
            'period': period,
            'distance': r.distanceKm > 0
                ? Strings.askExerciseDistance.withParams({
                    'km': _number(r.distanceKm),
                  })
                : '',
          }),
        );
      case HealthRecordsResult():
        final metric = _metricName(r.query.metric ?? AskMetric.bp);
        return AskAnswer(
          Strings.askReadings.withParams({'metric': metric, 'period': period}),
          [for (final x in r.records) _record(x)],
        );
    }
  }

  String _record(HealthRecord x) {
    final when = _day(dayOf(x.recordedAt));
    return switch (x) {
      final BpRecord b =>
        '${_digits(b.systolic)}/${_digits(b.diastolic)} ($when)',
      final GlucoseRecord g =>
        '${_number(g.valueX100 / 100)} ${glucoseUnitText(g.unit)} ($when)',
      final MetricRecord m => '${_number(m.valueX100 / 100)} ($when)',
      _ => when,
    };
  }

  AskAnswer _moneyTotal(MoneyTotal r, String period) {
    final isIncome = r.query.tool == AskTool.incomeTotal;
    final isTransfer = r.query.tool == AskTool.transferTotal;
    if (r.count == 0 && r.compareMinor == null) {
      return AskAnswer(
        Strings.askNoRecordsPeriod.withParams({'period': period}),
      );
    }
    final params = {'amount': _money(r.amountMinor), 'period': period};
    final String text;
    if (isTransfer) {
      text = Strings.askTransferred.withParams(params);
    } else if (isIncome) {
      text = Strings.askEarned.withParams(params);
    } else if (r.query.category != null) {
      text = Strings.askSpentOn.withParams({
        ...params,
        'name': _name(r.query.category!),
      });
    } else {
      text = Strings.askSpent.withParams(params);
    }
    final lines = <String>[];
    if (r.compareMinor != null) {
      final diff = r.amountMinor - r.compareMinor!;
      final other = _period(r.query.compareTo!, r.compareRange!);
      final p = {
        'amount': _money(diff.abs()),
        'other': other,
        'was': _money(r.compareMinor!),
      };
      lines.add(
        diff > 0
            ? Strings.askMore.withParams(p)
            : diff < 0
            ? Strings.askLess.withParams(p)
            : Strings.askSame.withParams(p),
      );
    }
    return AskAnswer(text, lines);
  }

  AskAnswer _timeTotal(TimeTotal r, String period) {
    if (r.count == 0 && r.compareMinutes == null) {
      return AskAnswer(
        Strings.askNoRecordsPeriod.withParams({'period': period}),
      );
    }
    final params = {'duration': _duration(r.minutes), 'period': period};
    final text = r.query.category != null
        ? Strings.askTrackedOn.withParams({
            ...params,
            'name': _name(r.query.category!),
          })
        : Strings.askTracked.withParams(params);
    final lines = <String>[];
    if (r.compareMinutes != null) {
      final diff = r.minutes - r.compareMinutes!;
      final other = _period(r.query.compareTo!, r.compareRange!);
      final p = {
        'duration': _duration(diff.abs()),
        'other': other,
        'was': _duration(r.compareMinutes!),
      };
      lines.add(
        diff > 0
            ? Strings.askTrackedMore.withParams(p)
            : diff < 0
            ? Strings.askTrackedLess.withParams(p)
            : Strings.askSame.withParams({
                'other': other,
                'was': _duration(r.compareMinutes!),
              }),
      );
    }
    return AskAnswer(text, lines);
  }

  AskAnswer _breakdown(BreakdownResult r, String period) {
    final title = (r.isTime ? Strings.askWhereTime : Strings.askWhereMoney)
        .withParams({'period': period});
    final shares = Percentages.split([for (final row in r.rows) row.value]);
    String label(BreakdownRow row) {
      if (row.category != null) return categoryLabel(row.category!);
      if (row.activity != null) return activityLabel(row.activity!);
      if (row.day != null) return _day(row.day!);
      return row.label.isEmpty ? '—' : row.label;
    }

    return AskAnswer(title, [
      for (var i = 0; i < r.rows.length; i++) ...[
        '${label(r.rows[i])} — ${r.isTime ? _duration(r.rows[i].value) : _money(r.rows[i].value)} (${_digits(shares[i])}%)',
        for (final part in r.rows[i].parts)
          '   • ${part.label.isEmpty ? Strings.askNoTopic.text : part.label} — '
              '${_duration(part.value)}',
      ],
    ]);
  }

  AskAnswer _stat(StatResult r, String period) {
    final metric = _metricName(r.metric);
    String value() {
      if (r.metric == AskMetric.bp) {
        if (r.agg == AskAgg.count) return _digits(r.count);
        return '${_number(r.value)}/${_number(r.second ?? 0)}';
      }
      return '${_number(r.value)}${r.unit == null ? '' : ' ${r.unit}'}';
    }

    final date = r.latestAt == null ? '' : _day(dayOf(r.latestAt!));
    switch (r.agg) {
      case AskAgg.avg:
        return AskAnswer(
          Strings.askStatAverage.withParams({
            'metric': metric,
            'period': period,
            'value': value(),
          }),
        );
      case AskAgg.max:
        return AskAnswer(
          Strings.askStatHighest.withParams({
            'metric': metric,
            'period': period,
            'value': value(),
            'date': date,
          }),
        );
      case AskAgg.min:
        return AskAnswer(
          Strings.askStatLowest.withParams({
            'metric': metric,
            'period': period,
            'value': value(),
            'date': date,
          }),
        );
      case AskAgg.count:
        return AskAnswer(
          Strings.askStatCount.withParams({
            'metric': metric,
            'n': _digits(r.count),
            'period': period,
          }),
        );
      case AskAgg.trend:
        final c = r.change ?? 0;
        final p = {
          'metric': metric,
          'change': _number(c.abs()),
          'period': period,
          'value': value(),
        };
        return AskAnswer(
          c > 0
              ? Strings.askStatChangeUp.withParams(p)
              : c < 0
              ? Strings.askStatChangeDown.withParams(p)
              : Strings.askStatChangeNone.withParams(p),
        );
      default:
        return AskAnswer(
          Strings.askStatLatest.withParams({
            'metric': metric,
            'value': value(),
            'date': date,
          }),
        );
    }
  }
}
