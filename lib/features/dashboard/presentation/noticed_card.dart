import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/shell/shell_controller.dart';
import '../../../app/shell/shell_tab.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../finance/presentation/finance_labels.dart';
import '../../goals/domain/goal.dart';
import '../../goals/presentation/goals_controller.dart';
import '../../steps/presentation/steps_controller.dart';
import '../../time/presentation/time_labels.dart';
import 'dashboard_controller.dart';

/// "AI noticed": at most one line each about a category, sleep and a weekly
/// goal. The figures are worked out by code from the user's own records.
class NoticedCard extends GetView<DashboardController> {
  const NoticedCard({super.key});

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    return Obx(() {
      final tabs = shell.tabs.toList();
      final lines = <_Line>[
        if (tabs.contains(ShellTab.money)) ?_category(shell),
        if (tabs.contains(ShellTab.money) && tabs.contains(ShellTab.health))
          ?_sleep(shell),
        if (tabs.contains(ShellTab.time)) ?_goal(),
      ];
      final steps =
          tabs.contains(ShellTab.health) && Get.isRegistered<StepsController>()
          ? Get.find<StepsController>().today
          : 0;
      // Someone who has recorded nothing is told where to start above.
      if (lines.isEmpty && !controller.anyRecords && steps == 0) {
        return const SizedBox.shrink();
      }
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: EdgeInsets.only(bottom: 12.w),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.outline),
            borderRadius: BorderRadius.circular(20.w),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  Strings.homeNoticedTitle.text,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              SizedBox(height: 4.w),
              if (lines.isEmpty)
                Text(
                  Strings.homeNoticedNone.text,
                  style: TextStyle(
                    fontSize: 12.sp,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else
                for (final line in lines) _Row(line),
            ],
          ),
        ),
      );
    });
  }

  String _amount(int minor) =>
      NumberText.money(minor, controller.currency, language: currentLanguage());

  _Line? _category(ShellController shell) {
    final change = controller.categoryChange;
    if (change == null) return null;
    final category = controller.categories
        .where((c) => c.id == change.categoryId)
        .firstOrNull;
    if (category == null) return null;
    final text = change.up ? Strings.homeNoticedUp : Strings.homeNoticedDown;
    return _Line(
      icon: change.up ? Icons.trending_up : Icons.trending_down,
      color: AppColors.money,
      text: text.withParams({
        'category': categoryLabel(category),
        'now': _amount(change.nowMinor),
        'before': _amount(change.beforeMinor),
      }),
      onTap: () => shell.select(ShellTab.money),
    );
  }

  _Line? _sleep(ShellController shell) {
    final found = controller.sleepSpending;
    if (found == null) return null;
    // An average is only "about": whole units, no small change.
    var unit = 1;
    for (var i = 0; i < controller.currency.minorUnitDigits; i++) {
      unit *= 10;
    }
    String about(int minor) => _amount((minor / unit).round() * unit);
    return _Line(
      icon: Icons.bedtime_outlined,
      color: AppColors.health,
      text: Strings.homeNoticedSleep.withParams({
        'short': about(found.afterShortMinor),
        'other': about(found.otherMinor),
        'n': NumberText.digits('${found.shortDays}', currentLanguage()),
      }),
      onTap: () => shell.select(ShellTab.health),
    );
  }

  /// The weekly time goal nearest to being reached, or one already reached.
  _Line? _goal() {
    if (!Get.isRegistered<GoalsController>()) return null;
    final goals = Get.find<GoalsController>();
    GoalRow? best;
    for (final row in goals.rows) {
      if (row.goal.metric != GoalMetric.timeLogged ||
          row.goal.period != GoalPeriod.weekly) {
        continue;
      }
      if (best == null ||
          (best.status.met && !row.status.met) ||
          (best.status.met == row.status.met &&
              row.status.fraction > best.status.fraction)) {
        best = row;
      }
    }
    if (best == null) return null;
    final language = currentLanguage();
    final category = goals.categoryById(best.goal.categoryId);
    final status = best.status;
    final text = status.met
        ? Strings.homeNoticedGoalMet
        : Strings.homeNoticedGoalLeft;
    return _Line(
      icon: Icons.flag_outlined,
      color: AppColors.time,
      text: text.withParams({
        'name': category == null
            ? Strings.homeNoticedAllTime.text
            : activityLabel(category),
        'done': DurationText.format(status.done, language),
        'target': DurationText.format(status.target, language),
        'left': DurationText.format(status.remaining, language),
      }),
      onTap: () => Get.toNamed<void>(AppRoutes.goals),
    );
  }
}

class _Line {
  const _Line({
    required this.icon,
    required this.color,
    required this.text,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String text;
  final VoidCallback onTap;
}

class _Row extends StatelessWidget {
  const _Row(this.line);

  final _Line line;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: line.text,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12.w),
        onTap: line.onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tapSize()),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 8.w),
            child: Row(
              children: [
                Icon(line.icon, size: 18.w, color: line.color),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    line.text,
                    style: TextStyle(
                      fontSize: 12.sp,
                      height: 1.4,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
