import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/shell/shell_controller.dart';
import '../../../app/shell/shell_tab.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/hero_card.dart';
import '../../../shared/widgets/soft_card.dart';
import '../../finance/domain/budget.dart';
import '../../finance/presentation/budgets_page.dart';
import '../../finance/presentation/budgets_controller.dart';
import '../../health/domain/health_record.dart';
import '../../goals/presentation/goals_controller.dart';
import '../../health/presentation/health_labels.dart';
import '../../health/presentation/health_tab.dart';
import '../../health/presentation/medicines_controller.dart';
import '../domain/dashboard_math.dart';
import 'dashboard_controller.dart';

/// S04: the Home screen. What matters today, one card per part of life the
/// user turned on, and quick ways to add something.
class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key, this.trailing});

  /// Shown at the top right (the settings button).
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
          const _Cards(),
          SizedBox(height: 4.w),
          const _QuickAdd(),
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
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _greetingText(controller.greeting),
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                SizedBox(height: 2.w),
                Text(
                  DateText.dayMonth(today, today, currentLanguage()),
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: scheme.onSurfaceVariant,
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

/// A tappable card: an icon, a small title, a big value and a line below.
class DashCard extends StatelessWidget {
  const DashCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.subtitle,
    this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String? subtitle;
  final VoidCallback? onTap;

  /// The value is an invitation, not a number: shown softer.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      label: '$title: $value${subtitle == null ? '' : '. $subtitle'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: onTap,
        child: SoftCard(
          padding: EdgeInsets.all(14.w),
          child: Row(
            children: [
              ToneIcon(icon: icon, color: color),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: 2.w),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        style: TextStyle(
                          fontSize: muted ? 15.sp : 22.sp,
                          fontWeight: muted ? FontWeight.w600 : FontWeight.w800,
                          color: muted
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                    if (subtitle != null) ...[
                      SizedBox(height: 2.w),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20.w,
                color: scheme.onSurfaceVariant,
              ),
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
      final language = currentLanguage();
      final children = <Widget>[];
      void add(Widget w) {
        children
          ..add(w)
          ..add(SizedBox(height: 12.w));
      }

      if (tabs.contains(ShellTab.money)) {
        final currency = controller.currency;
        final spent = controller.spentTodayMinor;
        add(
          _SpentHero(
            value: spent == 0
                ? Strings.homeNothingSpent.text
                : NumberText.money(spent, currency, language: language),
            empty: spent == 0,
            onTap: () => shell.select(ShellTab.money),
          ),
        );
        if (Get.isRegistered<BudgetsController>()) {
          final budgets = Get.find<BudgetsController>();
          final status = budgets.loaded.value ? budgets.summary : null;
          if (status != null) {
            add(
              BudgetTile(
                status: status,
                title: status.budget.period == BudgetPeriod.monthly
                    ? Strings.moneyBudgetTitle.text
                    : '${Strings.moneyBudgetTitle.text} · ${Strings.segWeekly.text}',
                icon: Icons.pie_chart_outline,
                color: AppColors.money,
                onTap: () => shell.select(ShellTab.money),
              ),
            );
          }
        }
      }

      final tiles = <Widget>[];
      if (tabs.contains(ShellTab.time)) {
        final minutes = controller.loggedTodayMinutes;
        tiles.add(
          MiniTile(
            icon: Icons.schedule_outlined,
            color: AppColors.indigo,
            label: Strings.homeLoggedToday.text,
            value: minutes == 0
                ? Strings.homeNothingLogged.text
                : DurationText.format(minutes, language),
            muted: minutes == 0,
            onTap: () => shell.select(ShellTab.time),
          ),
        );
      }

      if (tabs.contains(ShellTab.health)) {
        final night = controller.lastNight;
        tiles.add(
          MiniTile(
            icon: Icons.bedtime_outlined,
            color: kindColor(HealthKind.sleep),
            label: Strings.homeLastSleep.text,
            value: night == null
                ? Strings.homeNoSleep.text
                : DurationText.format(night.minutes, language),
            muted: night == null,
            onTap: () => night == null
                ? openHealthForm(HealthKind.sleep)
                : openHealthForm(HealthKind.sleep, record: night),
          ),
        );
        if (tiles.isNotEmpty) add(_TilePair(List.of(tiles)));
        tiles.clear();
        if (Get.isRegistered<MedicinesController>()) {
          final summary = Get.find<MedicinesController>().todaySummary;
          if (summary != null) {
            add(
              DashCard(
                icon: Icons.medication_outlined,
                color: AppColors.indigo,
                title: Strings.homeMedicinesLeft.text,
                value: Strings.medSummaryToday.withParams({
                  'done': NumberText.digits('${summary.done}', language),
                  'total': NumberText.digits('${summary.total}', language),
                }),
                onTap: () => Get.toNamed<void>(AppRoutes.medicines),
              ),
            );
          }
        }
      }
      // Time alone (no Health tab): the tile still needs showing.
      if (tiles.isNotEmpty) add(_TilePair(List.of(tiles)));
      if (Get.isRegistered<GoalsController>()) {
        final goals = Get.find<GoalsController>();
        final rows = goals.rows;
        add(
          DashCard(
            icon: Icons.flag_outlined,
            color: AppColors.indigo,
            title: Strings.goalsTitle.text,
            value: rows.isEmpty
                ? Strings.goalsLinkDesc.text
                : Strings.goalsSummary.withParams({
                    'met': NumberText.digits('${goals.metCount}', language),
                    'total': NumberText.digits('${rows.length}', language),
                  }),
            muted: rows.isEmpty,
            onTap: () => Get.toNamed<void>(AppRoutes.goals),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    });
  }
}

class _QuickAdd extends GetView<DashboardController> {
  const _QuickAdd();

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final tabs = shell.tabs.toList();
      final actions = <(IconData, String, VoidCallback)>[
        if (tabs.contains(ShellTab.money))
          (
            Icons.add_card_outlined,
            Strings.homeAddExpense.text,
            () => Get.toNamed<void>(
              AppRoutes.transactionForm,
              arguments: <String, Object?>{},
            ),
          ),
        if (tabs.contains(ShellTab.time))
          (
            Icons.more_time,
            Strings.homeLogTime.text,
            () => Get.toNamed<void>(
              AppRoutes.timeForm,
              arguments: {'day': controller.clock.today()},
            ),
          ),
        if (tabs.contains(ShellTab.health))
          (
            Icons.restaurant_outlined,
            Strings.homeAddMeal.text,
            () => Get.toNamed<void>(
              AppRoutes.mealForm,
              arguments: <String, Object?>{},
            ),
          ),
      ];
      if (actions.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(start: 4.w, bottom: 8.w),
            child: Semantics(
              header: true,
              child: Text(
                Strings.homeQuickAdd.text,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          Wrap(
            spacing: 10.w,
            runSpacing: 8.w,
            children: [
              for (final (icon, label, onTap) in actions)
                ActionChip(
                  avatar: Icon(icon, size: 18.w, color: scheme.primary),
                  label: Text(label),
                  backgroundColor: scheme.surface,
                  side: BorderSide(color: scheme.outline),
                  onPressed: onTap,
                ),
            ],
          ),
        ],
      );
    });
  }
}

/// The big green "Spent today" card (S04).
class _SpentHero extends StatelessWidget {
  const _SpentHero({
    required this.value,
    required this.empty,
    required this.onTap,
  });

  final String value;
  final bool empty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${Strings.homeSpentToday.text}: $value',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(26.w),
        onTap: onTap,
        child: HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Strings.homeSpentToday.text,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              SizedBox(height: 6.w),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: empty ? 22.sp : 42.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two small tiles side by side. When the text is very large, or the phone
/// narrow, they stack instead, so nothing is squeezed.
class _TilePair extends StatelessWidget {
  const _TilePair(this.tiles);

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final stacked =
        tiles.length == 1 ||
        scale > 1.3 ||
        MediaQuery.sizeOf(context).width < 340;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) SizedBox(height: 12.w),
            tiles[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) SizedBox(width: 12.w),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}
