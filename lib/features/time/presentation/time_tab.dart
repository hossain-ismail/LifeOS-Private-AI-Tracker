import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/round_buttons.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/time_entry.dart';
import 'time_controller.dart';
import 'time_labels.dart';

/// S12: the Time tab. The day's total, what was logged on it grouped by
/// category, and a button to log more. There is no timer anywhere: time is
/// written down after the work, like an expense.
class TimeTab extends GetView<TimeController> {
  const TimeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(side, 16.w, side, 96.w),
            children: [
              const _Header(),
              SizedBox(height: 14.w),
              const _SummaryCard(),
              SizedBox(height: 14.w),
              const _ReportsLink(),
              const _Sections(),
            ],
          ),
          PositionedDirectional(
            end: side,
            bottom: 16.w,
            child: AddFab(
              color: AppColors.time,
              label: Strings.timeAddLabel.text,
              onTap: () => Get.toNamed<void>(
                AppRoutes.timeForm,
                arguments: {'day': controller.day.value},
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends GetView<TimeController> {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final language = currentLanguage();
      final day = controller.day.value;
      final today = controller.clock.today();
      return PageHeader(
        showBack: false,
        title: Strings.moduleTime.text,
        subtitle: DateText.heading(day, today, language),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoundIconButton(
              icon: Icons.chevron_left,
              label: Strings.timePrevDay.text,
              onTap: controller.previousDay,
            ),
            RoundIconButton(
              icon: Icons.chevron_right,
              label: Strings.timeNextDay.text,
              onTap: controller.canGoNext ? controller.nextDay : null,
            ),
          ],
        ),
      );
    });
  }
}

class _SummaryCard extends GetView<TimeController> {
  const _SummaryCard();

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    return Obx(() {
      final day = DurationText.format(controller.dayMinutes, language);
      final week = DurationText.format(controller.weekMinutes, language);
      return Semantics(
        container: true,
        label:
            '${Strings.timeDayTotal.text}: $day. ${Strings.timeWeekTotal.text}: $week',
        child: ExcludeSemantics(
          child: Container(
            padding: EdgeInsets.all(22.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26.w),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.indigo, Color(0xFF2E3796)],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.indigo.withValues(alpha: 0.3),
                  blurRadius: 34.w,
                  offset: Offset(0, 18.w),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Strings.timeDayTotal.text,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                SizedBox(height: 4.w),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(height: 8.w),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '${Strings.timeWeekTotal.text} · $week',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// A card that opens the weekly reports.
class _ReportsLink extends StatelessWidget {
  const _ReportsLink();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: 14.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () => Get.toNamed<void>(AppRoutes.timeReports),
        child: SoftCard(
          child: RowTile(
            icon: Icons.bar_chart_rounded,
            color: AppColors.indigo,
            title: Strings.timeReportsTitle.text,
            subtitle: Strings.timeReportsLinkDesc.text,
            trailing: Icon(
              Icons.chevron_right,
              size: 20.w,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _Sections extends GetView<TimeController> {
  const _Sections();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Obx(() {
      if (!controller.loaded.value) return const SizedBox.shrink();
      final sections = controller.sections;
      if (sections.isEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 32.w),
          child: Center(
            child: Text(
              Strings.timeEmptyDay.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final section in sections) ...[
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: 4.w,
                end: 4.w,
                bottom: 8.w,
                top: 4.w,
              ),
              child: Semantics(
                header: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Both parts give way when the text is large or the phone
                    // narrow: the name wraps, the total shrinks.
                    Flexible(
                      child: Text(
                        activityLabel(section.category),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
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
                          DurationText.format(section.minutes, language),
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SoftCard(
              child: Column(
                children: [
                  for (var i = 0; i < section.entries.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: scheme.outline),
                    _Line(
                      entry: section.entries[i],
                      category: section.category,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 14.w),
          ],
        ],
      );
    });
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.entry, required this.category});

  final TimeEntry entry;
  final ActivityCategory category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = activityLabel(category);
    return RowTile(
      icon: activityIcon(category.iconKey),
      color: Color(category.colorValue),
      title: entry.topic.isEmpty ? name : entry.topic,
      subtitle: entry.note,
      trailing: Text(
        DurationText.format(entry.minutes, currentLanguage()),
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      onTap: () =>
          Get.toNamed<void>(AppRoutes.timeForm, arguments: {'entry': entry}),
    );
  }
}
