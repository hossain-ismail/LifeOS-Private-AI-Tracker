import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/round_buttons.dart';
import '../../../shared/widgets/hero_card.dart';
import '../../../shared/widgets/soft_card.dart';
import '../../time/presentation/time_labels.dart';
import '../domain/goal.dart';
import 'goal_labels.dart';
import 'goals_controller.dart';

void openGoalForm({Goal? goal}) =>
    Get.toNamed<void>(AppRoutes.goalForm, arguments: {'goal': goal});

/// S20: every goal with how far it is this day, week or month.
class GoalsPage extends GetView<GoalsController> {
  const GoalsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(side, 16.w, side, 96.w),
              children: [
                PageHeader(title: Strings.goalsTitle.text),
                SizedBox(height: 14.w),
                const _Summary(),
                const _List(),
              ],
            ),
            PositionedDirectional(
              end: side,
              bottom: 16.w,
              child: AddFab(
                label: Strings.goalsAddLabel.text,
                onTap: openGoalForm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends GetView<GoalsController> {
  const _Summary();

  @override
  Widget build(BuildContext context) => Obx(() {
    final rows = controller.rows;
    if (rows.isEmpty) return const SizedBox.shrink();
    final language = currentLanguage();
    return Padding(
      padding: EdgeInsets.only(bottom: 14.w),
      child: Text(
        Strings.goalsSummary.withParams({
          'met': NumberText.digits('${controller.metCount}', language),
          'total': NumberText.digits('${rows.length}', language),
        }),
        style: TextStyle(
          fontSize: 15.sp,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  });
}

class _List extends GetView<GoalsController> {
  const _List();

  @override
  Widget build(BuildContext context) => Obx(() {
    final scheme = Theme.of(context).colorScheme;
    if (!controller.loaded.value) return const SizedBox.shrink();
    final rows = controller.rows;
    if (rows.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32.w),
        child: Center(
          child: Text(
            Strings.goalsEmpty.text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in rows) ...[
          GoalTile(row: r, categoryName: _categoryName(r.goal)),
          SizedBox(height: 12.w),
        ],
      ],
    );
  });

  String? _categoryName(Goal g) {
    final c = controller.categoryById(g.categoryId);
    return c == null ? null : activityLabel(c);
  }
}

/// One goal: its name, how far it is and what is left. Tap to change it.
class GoalTile extends StatelessWidget {
  const GoalTile({super.key, required this.row, this.categoryName});

  final GoalRow row;
  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final g = row.goal;
    final s = row.status;
    final color = s.met ? scheme.primary : _metricColor(g.metric);
    final title = categoryName == null
        ? metricLabel(g.metric).text
        : '${metricLabel(g.metric).text} · $categoryName';
    return Semantics(
      button: true,
      label:
          '$title, ${periodLabel(g.period).text}: ${NumberText.digits('${s.percent}', language)}%',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () => openGoalForm(goal: g),
        child: SoftCard(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ToneIcon(
                    icon: _metricIcon(g.metric),
                    color: _metricColor(g.metric),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    flex: 3,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Flexible(
                    flex: 2,
                    fit: FlexFit.tight,
                    child: Text(
                      periodLabel(g.period).text,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.w),
              Text(
                Strings.timeGoalProgress.withParams({
                  'done': goalValue(g, s.done < 0 ? 0 : s.done, language),
                  'goal': goalValue(g, g.target, language),
                  'percent': NumberText.digits('${s.percent}', language),
                }),
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 8.w),
              ThinBar(fraction: s.fraction, color: color),
              SizedBox(height: 8.w),
              Text(
                s.met
                    ? Strings.timeGoalMet.text
                    : (s.done < 0
                          ? Strings.goalSavedNegative.text
                          : Strings.timeGoalLeft.withParams({
                              'time': goalValue(g, s.remaining, language),
                            })),
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: s.met ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _metricIcon(GoalMetric m) => switch (m) {
  GoalMetric.saving => Icons.account_balance_wallet_outlined,
  GoalMetric.timeLogged => Icons.schedule_outlined,
  GoalMetric.sleep => Icons.bedtime_outlined,
  GoalMetric.exercise => Icons.directions_walk,
};

Color _metricColor(GoalMetric m) => switch (m) {
  GoalMetric.saving => AppColors.money,
  GoalMetric.timeLogged => AppColors.time,
  GoalMetric.sleep => AppColors.health,
  GoalMetric.exercise => AppColors.primary,
};
