import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../profile/domain/app_language.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/round_buttons.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/duration_parser.dart';
import '../domain/learning_goal.dart';
import '../domain/time_report_math.dart';
import 'charts/stacked_bar_chart.dart';
import 'time_labels.dart';
import 'time_reports_controller.dart';

/// S14: the week in numbers. A stacked bar for each day, the split by
/// category and topic, the change from last week and the learning goal.
class TimeReportsPage extends GetView<TimeReportsController> {
  const TimeReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            const _Header(),
            SizedBox(height: 14.w),
            const _Summary(),
            SizedBox(height: 14.w),
            const _Days(),
            SizedBox(height: 14.w),
            const _GoalCard(),
            SizedBox(height: 14.w),
            const _Breakdown(),
          ],
        ),
      ),
    );
  }
}

class _Header extends GetView<TimeReportsController> {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    return Obx(() {
      final first = controller.weekFirst;
      final today = controller.clock.today();
      final range =
          '${DateText.dayMonth(first, today, language)} – '
          '${DateText.dayMonth(controller.weekLast, today, language)}';
      return PageHeader(
        title: Strings.timeReportsTitle.text,
        subtitle: range,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoundIconButton(
              icon: Icons.chevron_left,
              label: Strings.timeReportsPrevWeek.text,
              onTap: controller.previousWeek,
            ),
            RoundIconButton(
              icon: Icons.chevron_right,
              label: Strings.timeReportsNextWeek.text,
              onTap: controller.canGoNext ? controller.nextWeek : null,
            ),
          ],
        ),
      );
    });
  }
}

class _Summary extends GetView<TimeReportsController> {
  const _Summary();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final report = controller.report;
    final change = report.changePercent;

    String? delta;
    Color? deltaColor;
    if (change != null) {
      final percent = NumberText.digits('${change.abs()}', language);
      delta = change == 0
          ? Strings.timeReportsDeltaSame.text
          : (change > 0
                    ? Strings.timeReportsDeltaUp
                    : Strings.timeReportsDeltaDown)
                .withParams({'percent': percent});
      // More time logged is neither good nor bad, so no red or green.
      deltaColor = scheme.onSurfaceVariant;
    }

    return SoftCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Strings.timeReportsWeekTotal.text,
            style: TextStyle(fontSize: 12.sp, color: scheme.onSurfaceVariant),
          ),
          SizedBox(height: 4.w),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              DurationText.format(report.total, language),
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
          if (delta != null) ...[
            SizedBox(height: 4.w),
            Text(
              delta,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: deltaColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Days extends GetView<TimeReportsController> {
  const _Days();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final report = controller.report;
    final categories = controller.categories.toList();
    final colors = [for (final c in categories) Color(c.colorValue)];
    final ids = [for (final c in categories) c.id];

    // One list of minutes per day, one entry per category, in category order.
    final stacks = [
      for (final d in report.days)
        [
          for (final id in ids)
            d.segments
                .where((s) => s.categoryId == id)
                .fold<int>(0, (a, s) => a + s.minutes),
        ],
    ];

    String dayName(DayBar d) => Strings.weekdaysShort[d.day.weekday - 1].text;

    final best = report.busiestDay;
    final semantics = Strings.timeReportsChartSemantics.withParams({
      'days': [
        for (final d in report.days)
          '${dayName(d)} ${DurationText.format(d.total, language)}',
      ].join(', '),
      'best': best == null
          ? DurationText.format(0, language)
          : '${dayName(best)} ${DurationText.format(best.total, language)}',
    });

    final used = [
      for (final c in report.categories)
        if (controller.categoryById(c.categoryId) != null)
          controller.categoryById(c.categoryId)!,
    ];

    return SoftCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              Strings.timeReportsByDay.text,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          SizedBox(height: 12.w),
          if (report.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 18.w),
              child: Center(
                child: Text(
                  Strings.timeReportsEmpty.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else ...[
            StackedBarChart(
              stacks: stacks,
              colors: colors.isEmpty ? [scheme.primary] : colors,
              height: 140.w,
              track: scheme.outline,
              semanticLabel: semantics,
            ),
            SizedBox(height: 6.w),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final d in report.days)
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            dayName(d),
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: d.day == controller.clock.today()
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 12.w),
            Wrap(
              spacing: 14.w,
              runSpacing: 6.w,
              children: [
                for (final c in used)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10.w,
                        height: 10.w,
                        decoration: BoxDecoration(
                          color: Color(c.colorValue),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        activityLabel(c),
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Breakdown extends GetView<TimeReportsController> {
  const _Breakdown();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final report = controller.report;
    if (report.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 4.w, bottom: 8.w),
          child: Semantics(
            header: true,
            child: Text(
              Strings.timeReportsByCategory.text,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        for (final c in report.categories) ...[
          _CategoryCard(item: c, language: language),
          SizedBox(height: 12.w),
        ],
      ],
    );
  }
}

class _CategoryCard extends GetView<TimeReportsController> {
  const _CategoryCard({required this.item, required this.language});

  final CategoryTime item;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final category = controller.categoryById(item.categoryId);
    final color = category == null
        ? scheme.primary
        : Color(category.colorValue);
    final name = category == null ? '' : activityLabel(category);
    final time = DurationText.format(item.minutes, language);
    final percent = NumberText.digits('${item.percent}', language);

    return SoftCard(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: Strings.timeReportsCategorySemantics.withParams({
              'category': name,
              'time': time,
              'percent': percent,
            }),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ToneIcon(
                        icon: activityIcon(category?.iconKey ?? ''),
                        color: color,
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        flex: 3,
                        child: Text(
                          name,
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
                      // Fills its share so the text sits at the right edge,
                      // and shrinks rather than overflowing.
                      Flexible(
                        flex: 2,
                        fit: FlexFit.tight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            '$time · $percent%',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.w),
                  _Meter(fraction: item.percent / 100, color: color),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.w),
          for (final t in item.topics)
            Padding(
              padding: EdgeInsetsDirectional.only(start: 4.w, top: 4.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // The name wraps and the time shrinks when the text is large
                  // or the phone narrow.
                  Flexible(
                    child: Text(
                      t.topic.isEmpty
                          ? Strings.timeReportsNoTopic.text
                          : t.topic,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        DurationText.format(t.minutes, language),
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A thin bar showing a share, 0 to 1.
class _Meter extends StatelessWidget {
  const _Meter({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6.w),
      child: Stack(
        children: [
          Container(height: 8.w, color: scheme.outline.withValues(alpha: 0.5)),
          FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            child: Container(height: 8.w, color: color),
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends GetView<TimeReportsController> {
  const _GoalCard();

  Future<void> _edit(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) =>
        _GoalDialog(current: controller.goal.value, save: controller.saveGoal),
  );

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final progress = controller.goalProgress;

    return InkWell(
      borderRadius: BorderRadius.circular(18.w),
      onTap: () => _edit(context),
      child: SoftCard(
        padding: EdgeInsets.all(16.w),
        child: progress == null
            ? RowTile(
                icon: Icons.flag_outlined,
                color: AppColors.indigo,
                title: Strings.timeGoalSet.text,
                subtitle: Strings.timeGoalSetDesc.text,
                trailing: Icon(
                  Icons.chevron_right,
                  size: 20.w,
                  color: scheme.onSurfaceVariant,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      Strings.timeGoalTitle.text,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  SizedBox(height: 10.w),
                  Text(
                    Strings.timeGoalProgress.withParams({
                      'done': DurationText.format(
                        progress.doneMinutes,
                        language,
                      ),
                      'goal': DurationText.format(
                        progress.goalMinutes,
                        language,
                      ),
                      'percent': NumberText.digits(
                        '${progress.percent}',
                        language,
                      ),
                    }),
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  SizedBox(height: 8.w),
                  _Meter(
                    fraction: progress.fraction,
                    color: progress.met ? scheme.primary : AppColors.indigo,
                  ),
                  SizedBox(height: 8.w),
                  Text(
                    progress.met
                        ? Strings.timeGoalMet.text
                        : Strings.timeGoalLeft.withParams({
                            'time': DurationText.format(
                              progress.remainingMinutes,
                              language,
                            ),
                          }),
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: progress.met
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Asks for the weekly goal. It owns its text box, so the box is only thrown
/// away once the dialog is really gone.
class _GoalDialog extends StatefulWidget {
  const _GoalDialog({required this.current, required this.save});

  final int? current;
  final Future<GoalError?> Function(int? minutes) save;

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  late final TextEditingController _field = TextEditingController(
    text: widget.current == null
        ? ''
        : DurationText.format(widget.current!, currentLanguage()),
  );
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed = DurationParser.parse(
      _field.text,
      maxMinutes: LearningGoal.maxMinutes,
    );
    if (!parsed.isValid) {
      setState(
        () => _error = parsed.error == DurationError.tooLong
            ? Strings.timeGoalErrTooLong.text
            : durationErrorText(parsed.error!).text,
      );
      return;
    }
    final problem = await widget.save(parsed.minutes);
    if (!mounted) return;
    if (problem == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = Strings.timeGoalErrTooLong.text);
    }
  }

  Future<void> _remove() async {
    await widget.save(null);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(Strings.timeGoalTitle.text),
      content: TextField(
        controller: _field,
        autofocus: true,
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: Strings.timeGoalField.text,
          hintText: Strings.timeGoalHint.text,
          errorText: _error,
        ),
      ),
      actions: [
        if (widget.current != null)
          TextButton(
            onPressed: _remove,
            child: Text(Strings.timeGoalRemove.text),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(Strings.cancel.text),
        ),
        FilledButton(onPressed: _submit, child: Text(Strings.save.text)),
      ],
    );
  }
}
