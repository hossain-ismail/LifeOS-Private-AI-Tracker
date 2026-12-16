import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/shell/shell_controller.dart';
import '../../../app/shell/shell_tab.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/hero_card.dart';
import '../../finance/domain/budget.dart';
import '../../finance/domain/budget_status.dart';
import '../../finance/presentation/budgets_controller.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goals_controller.dart';
import '../../health/domain/health_record.dart';
import '../../health/domain/medicine_rules.dart';
import '../../health/presentation/health_labels.dart';
import '../../health/presentation/health_tab.dart';
import '../../health/presentation/medicines_controller.dart';
import '../../steps/presentation/steps_controller.dart';
import '../../steps/presentation/walking_card.dart';
import '../../time/presentation/time_labels.dart';
import '../domain/dashboard_math.dart';
import '../domain/home_brief.dart';
import 'dashboard_controller.dart';
import 'forecast_card.dart';
import 'noticed_card.dart';

/// S04: the Home screen. One sentence about the day, a card per part of life
/// the user turned on, and a box to write what happened.
class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key, this.trailing});

  /// Opens Settings; shown at the top right.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(side, 16.w, side, 96.w),
        children: [
          _Header(trailing: trailing),
          SizedBox(height: 16.w),
          const _Brief(),
          SizedBox(height: 12.w),
          const _Cards(),
          const _Forecast(),
          const NoticedCard(),
          const _QuickBox(),
        ],
      ),
    );
  }
}

String _greetingText(Greeting g) => switch (g) {
  Greeting.morning => Strings.homeGoodMorning.text,
  Greeting.afternoon => Strings.homeGoodAfternoon.text,
  Greeting.evening => Strings.homeGoodEvening.text,
  Greeting.night => Strings.homeGoodNight.text,
};

class _Header extends GetView<DashboardController> {
  const _Header({this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Obx(() {
            final today = controller.clock.today();
            final greeting = _greetingText(controller.greeting);
            final name = controller.name.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Strings.weekdays[today.weekday - 1].text}, '
                  '${DateText.dayMonth(today, today, currentLanguage())}',
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 2.w),
                Semantics(
                  header: true,
                  child: Text(
                    name.isEmpty ? greeting : '$greeting, $name',
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
        ?trailing,
      ],
    );
  }
}

/// The gradient card: what the day looks like, and questions to ask about it.
class _Brief extends GetView<DashboardController> {
  const _Brief();

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    return Obx(() {
      final tabs = shell.tabs.toList();
      final language = currentLanguage();
      final money = tabs.contains(ShellTab.money);
      final steps =
          tabs.contains(ShellTab.health) && Get.isRegistered<StepsController>()
          ? Get.find<StepsController>().today
          : 0;
      // Counted steps are a record too.
      final anyRecords = controller.anyRecords || steps > 0;
      final status = money && Get.isRegistered<BudgetsController>()
          ? _budget()
          : null;
      final forecast = money ? controller.forecast : null;
      String amount(int minor) =>
          NumberText.money(minor, controller.currency, language: language);
      final headline = switch (HomeBrief.headline(
        money: money,
        anyRecords: anyRecords,
        spentTodayMinor: controller.spentTodayMinor,
        budgetMinor: status?.budget.amountMinor,
        budgetSpentMinor: status?.spentMinor ?? 0,
        projectedMinor: status?.budget.period == BudgetPeriod.monthly
            ? forecast?.projectedMinor
            : null,
      )) {
        HomeHeadline.empty => Strings.homeHeadlineEmpty.text,
        HomeHeadline.overBudget => Strings.homeHeadlineOver.text,
        HomeHeadline.mayGoOver => Strings.homeHeadlineMayOver.text,
        HomeHeadline.withinBudget => Strings.homeHeadlineWithin.text,
        HomeHeadline.nothingSpent => Strings.homeHeadlineNothing.text,
        HomeHeadline.yourDay => Strings.homeHeadlineDay.text,
      };
      final minutes = controller.loggedTodayMinutes;
      final exercise = controller.exerciseTodayMinutes;
      final facts = [
        if (money)
          Strings.homeBriefSpent.withParams({
            'amount': amount(controller.spentTodayMinor),
          }),
        if (tabs.contains(ShellTab.time) && minutes > 0)
          Strings.homeBriefLogged.withParams({
            'duration': DurationText.format(minutes, language),
          }),
        if (steps > 0) Strings.stepsCount.withParams({'n': stepsText(steps)}),
        if (tabs.contains(ShellTab.health) && exercise > 0)
          Strings.homeBriefExercise.withParams({
            'duration': DurationText.format(exercise, language),
          }),
      ];
      final soft = TextStyle(
        fontSize: 12.5.sp,
        height: 1.4,
        color: Colors.white.withValues(alpha: 0.9),
      );
      return HeroCard(
        colors: const [Color(0xFF176B3B), Color(0xFF5E47B8)],
        padding: EdgeInsets.all(18.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Strings.homeBriefTitle.text,
              style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6.w),
            Text(
              headline,
              style: TextStyle(
                fontSize: 17.sp,
                height: 1.35,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (anyRecords && facts.isNotEmpty) ...[
              SizedBox(height: 8.w),
              Text(facts.join(' · '), style: soft),
            ],
            if (money && anyRecords) ...[
              if (forecast != null) ...[
                SizedBox(height: 4.w),
                Text(
                  Strings.homeBriefForecast.withParams({
                    'amount': amount(forecast.projectedMinor),
                  }),
                  style: soft,
                ),
              ],
              SizedBox(height: 8.w),
              Wrap(
                spacing: 8.w,
                runSpacing: 4.w,
                children: [
                  if (forecast != null)
                    _AskChip(Strings.homeChipWhy, Strings.homeAskWhy),
                  _AskChip(Strings.homeChipWhere, Strings.homeAskWhere),
                  _AskChip(Strings.homeChipWeek, Strings.homeAskWeek),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _Forecast extends GetView<DashboardController> {
  const _Forecast();

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    return Obx(() {
      if (!shell.tabs.contains(ShellTab.money) || !controller.hasExpenses) {
        return const SizedBox.shrink();
      }
      final status = Get.isRegistered<BudgetsController>() ? _budget() : null;
      return Padding(
        padding: EdgeInsets.only(bottom: 12.w),
        child: ForecastCard(
          currency: controller.currency,
          forecast: controller.forecast,
          chart: controller.forecastBars,
          budgetMinor: status?.budget.period == BudgetPeriod.monthly
              ? status?.budget.amountMinor
              : null,
        ),
      );
    });
  }
}

/// The budget Home shows (the monthly one for everything, else the weekly).
BudgetStatus? _budget() {
  final budgets = Get.find<BudgetsController>();
  return budgets.loaded.value ? budgets.summary : null;
}

/// Opens the assistant and asks [question] there.
class _AskChip extends StatelessWidget {
  const _AskChip(this.label, this.question);

  final AppString label;
  final AppString question;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label.text,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () => Get.toNamed<void>(
          AppRoutes.assistant,
          arguments: {'ask': question.text},
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tapSize()),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.w),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                label.text,
                style: TextStyle(fontSize: 12.sp, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the four small cards: a title with a badge, a big value, two lines
/// and a bar.
class GlanceCard extends StatelessWidget {
  const GlanceCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.value,
    this.lines = const [],
    this.fraction,
    this.onTap,
    this.muted = false,
  });

  final String title;
  final IconData icon;
  final Color color;
  final String value;
  final List<String> lines;

  /// When set, a bar is drawn at the bottom.
  final double? fraction;
  final VoidCallback? onTap;

  /// The value is words rather than a number: shown smaller.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      label: '$title: $value${lines.isEmpty ? '' : '. ${lines.join('. ')}'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.w),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: tapSize()),
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.outline),
            borderRadius: BorderRadius.circular(20.w),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Container(
                    width: 28.w,
                    height: 28.w,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9.w),
                    ),
                    child: Icon(icon, size: 17.w, color: color),
                  ),
                ],
              ),
              SizedBox(height: 4.w),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: muted ? 14.sp : 22.sp,
                    fontWeight: muted ? FontWeight.w600 : FontWeight.w800,
                    color: muted ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
              ),
              for (final line in lines)
                Padding(
                  padding: EdgeInsets.only(top: 3.w),
                  child: Text(
                    line,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (fraction != null) ...[
                SizedBox(height: 9.w),
                ThinBar(fraction: fraction!, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Cards extends GetView<DashboardController> {
  const _Cards();

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    return Obx(() {
      final tabs = shell.tabs.toList();
      final cards = <Widget>[
        if (tabs.contains(ShellTab.money)) _money(shell),
        if (tabs.contains(ShellTab.time)) _time(shell),
        if (tabs.contains(ShellTab.health)) ...[
          _health(),
          Get.isRegistered<StepsController>() ? _walking(shell) : _exercise(),
        ],
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i += 2) ...[
            _Pair(cards.sublist(i, i + 2 > cards.length ? i + 1 : i + 2)),
            SizedBox(height: 12.w),
          ],
        ],
      );
    });
  }

  Widget _money(ShellController shell) {
    final language = currentLanguage();
    String amount(int minor) =>
        NumberText.money(minor, controller.currency, language: language);
    final spent = controller.spentTodayMinor;
    final status = Get.isRegistered<BudgetsController>() ? _budget() : null;
    return GlanceCard(
      title: Strings.homeCardMoney.text,
      icon: Icons.payments_outlined,
      color: AppColors.money,
      value: spent == 0 ? Strings.homeNothingSpent.text : amount(spent),
      muted: spent == 0,
      lines: [
        if (status == null)
          Strings.homeMonthSpent.withParams({
            'amount': amount(controller.spentThisMonthMinor),
          })
        else ...[
          Strings.homeBudgetUsed.withParams({
            'percent': NumberText.digits('${status.percent}', language),
          }),
          status.spentMinor > status.budget.amountMinor
              ? Strings.homeBudgetOver.withParams({
                  'amount': amount(
                    status.spentMinor - status.budget.amountMinor,
                  ),
                })
              : Strings.homeBudgetLeft.withParams({
                  'amount': amount(
                    status.budget.amountMinor - status.spentMinor,
                  ),
                }),
        ],
      ],
      fraction: status == null ? null : status.percent / 100,
      onTap: () => shell.select(ShellTab.money),
    );
  }

  /// The daily goal for [metric], with how far it is today.
  GoalRow? _dailyGoal(GoalMetric metric) {
    if (!Get.isRegistered<GoalsController>()) return null;
    for (final row in Get.find<GoalsController>().rows) {
      if (row.goal.metric == metric &&
          row.goal.period == GoalPeriod.daily &&
          row.goal.categoryId == null) {
        return row;
      }
    }
    return null;
  }

  Widget _time(ShellController shell) {
    final language = currentLanguage();
    final minutes = controller.loggedTodayMinutes;
    final names = {for (final c in controller.activities) c.id: c};
    final goal = _dailyGoal(GoalMetric.timeLogged);
    return GlanceCard(
      title: Strings.homeCardTime.text,
      icon: Icons.schedule_outlined,
      color: AppColors.time,
      value: minutes == 0
          ? Strings.homeNothingLogged.text
          : DurationText.format(minutes, language),
      muted: minutes == 0,
      lines: [
        for (final a in HomeBrief.topActivities(controller.todayEntries))
          if (names[a.categoryId] != null)
            '${activityLabel(names[a.categoryId]!)} '
                '${DurationText.format(a.minutes, language)}',
      ],
      fraction: goal?.status.fraction,
      onTap: () => shell.select(ShellTab.time),
    );
  }

  /// Medicines when any are planned today, else last night's sleep.
  Widget _health() {
    final language = currentLanguage();
    final medicines = Get.isRegistered<MedicinesController>()
        ? Get.find<MedicinesController>()
        : null;
    final summary = medicines?.todaySummary;
    if (medicines != null && summary != null) {
      final next = medicines.today
          .where(
            (r) => r.state == DoseState.upcoming || r.state == DoseState.due,
          )
          .firstOrNull;
      return GlanceCard(
        title: Strings.homeCardHealth.text,
        icon: Icons.medication_outlined,
        color: AppColors.health,
        value:
            '${NumberText.digits('${summary.done}', language)}/'
            '${NumberText.digits('${summary.total}', language)}',
        lines: [
          Strings.homeDosesTaken.text,
          if (summary.done == summary.total)
            Strings.homeAllTaken.text
          else if (next != null)
            Strings.homeNextDose.withParams({
              'time': clockText(next.dose.slot, language),
            })
          else
            Strings.homeNothingPending.text,
        ],
        fraction: summary.done / summary.total,
        onTap: () => Get.toNamed<void>(AppRoutes.medicines),
      );
    }
    final night = controller.lastNight;
    return GlanceCard(
      title: Strings.homeLastSleep.text,
      icon: Icons.bedtime_outlined,
      color: kindColor(HealthKind.sleep),
      value: night == null
          ? Strings.homeNoSleep.text
          : DurationText.format(night.minutes, language),
      muted: night == null,
      onTap: () => night == null
          ? openHealthForm(HealthKind.sleep)
          : openHealthForm(HealthKind.sleep, record: night),
    );
  }

  Widget _walking(ShellController shell) {
    final steps = Get.find<StepsController>();
    final log = steps.log.value;
    final today = steps.today;
    final off = !log.counting && today == 0;
    final left = log.goal - today;
    return GlanceCard(
      title: Strings.stepsTitle.text,
      icon: Icons.directions_walk,
      color: AppColors.primary,
      value: off ? Strings.stepsOff.text : stepsText(today),
      muted: off,
      lines: off
          ? [Strings.stepsTurnOn.text]
          : [
              Strings.stepsGoal.withParams({'n': stepsText(log.goal)}),
              left > 0
                  ? Strings.stepsToGo.withParams({'n': stepsText(left)})
                  : Strings.stepsGoalDone.text,
            ],
      fraction: off ? null : today / log.goal,
      onTap: () => shell.select(ShellTab.health),
    );
  }

  Widget _exercise() {
    final language = currentLanguage();
    final minutes = controller.exerciseTodayMinutes;
    final km = controller.exerciseTodayDistanceX100;
    final goal = _dailyGoal(GoalMetric.exercise);
    return GlanceCard(
      title: Strings.homeCardExercise.text,
      icon: Icons.directions_walk,
      color: AppColors.primary,
      value: minutes == 0
          ? Strings.homeNoExercise.text
          : DurationText.format(minutes, language),
      muted: minutes == 0,
      lines: [
        if (km > 0)
          '${NumberText.decimal(km / 100, language: language)} '
              '${Strings.quickUnitKm.text}',
        if (goal != null)
          goal.status.met
              ? Strings.homeGoalMet.text
              : Strings.homeGoalLeft.withParams({
                  'duration': DurationText.format(
                    goal.status.remaining,
                    language,
                  ),
                }),
      ],
      fraction: goal?.status.fraction,
      onTap: () => openHealthForm(HealthKind.exercise),
    );
  }
}

/// Two cards side by side; one above the other when the text is very large or
/// the screen narrow, so nothing is squeezed.
class _Pair extends StatelessWidget {
  const _Pair(this.cards);

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final stacked =
        cards.length == 1 ||
        scale > 1.3 ||
        MediaQuery.sizeOf(context).width < 340;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) SizedBox(height: 12.w),
            cards[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) SizedBox(width: 12.w),
            Expanded(child: cards[i]),
          ],
        ],
      ),
    );
  }
}

/// Looks like a text box: tapping it (or the mic) opens the Add tab.
class _QuickBox extends StatelessWidget {
  const _QuickBox();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: Strings.homeQuickHint.text,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.w),
        onTap: () =>
            Get.toNamed<void>(AppRoutes.assistant, arguments: {'tab': 'add'}),
        child: Container(
          constraints: BoxConstraints(minHeight: tapSize()),
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(
              color: scheme.primary.withValues(alpha: 0.35),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(20.w),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  Strings.homeQuickHint.text,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.mic, size: 20.w, color: scheme.onPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
