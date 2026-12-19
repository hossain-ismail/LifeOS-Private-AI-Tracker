import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../steps/presentation/steps_controller.dart';
import '../../steps/presentation/walking_card.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/round_buttons.dart';
import '../../../shared/widgets/soft_card.dart';
import '../../profile/domain/app_language.dart';
import '../../../shared/time/user_clock.dart';
import '../../../app/edition.dart';
import '../domain/health_record.dart';
import 'health_controller.dart';
import 'medicines_controller.dart';
import 'health_labels.dart';

/// The order the kinds are offered and shown in.
const List<HealthKind> _allHealthKinds = [
  HealthKind.bp,
  HealthKind.glucose,
  HealthKind.weight,
  HealthKind.heartRate,
  HealthKind.sleep,
  HealthKind.exercise,
  HealthKind.height,
];

/// The kinds this edition offers (no blood pressure, sugar or heart rate in
/// the Google Play edition).
List<HealthKind> get healthKinds => [
  for (final k in _allHealthKinds)
    if (Edition.allows(k)) k,
];

void openHealthForm(HealthKind kind, {HealthRecord? record}) =>
    Get.toNamed<void>(
      AppRoutes.healthForm,
      arguments: {'kind': kind, 'record': record},
    );

/// S15: the Health tab. The newest of each measurement, then the last month's
/// records by day, and a button to add one. It records and shows; it does not
/// give medical advice.
class HealthTab extends GetView<HealthController> {
  const HealthTab({super.key});

  Future<void> _add(BuildContext context) async {
    final picked = await showOptionSheet<HealthKind>(
      context,
      title: Strings.healthPickKind.text,
      selected: null,
      options: [
        for (final k in healthKinds)
          OptionItem(
            value: k,
            title: kindLabel(k).text,
            icon: kindIcon(k),
            color: kindColor(k),
          ),
      ],
    );
    if (picked != null) openHealthForm(picked);
  }

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(side, 16.w, side, 96.w),
            children: [
              PageHeader(
                showBack: false,
                title: Strings.moduleHealth.text,
                subtitle: Strings.healthLatest.text,
              ),
              SizedBox(height: 14.w),
              if (Get.isRegistered<StepsController>()) ...[
                const WalkingCard(),
                SizedBox(height: 14.w),
              ],
              const _LatestGrid(),
              SizedBox(height: 14.w),
              const _ChartsLink(),
              const _FoodLink(),
              if (Edition.medical) const _MedicinesLink(),
              const _Recent(),
              SizedBox(height: 8.w),
              Text(
                Strings.healthNotice.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          PositionedDirectional(
            end: side,
            bottom: 16.w,
            child: AddFab(
              color: AppColors.health,
              label: Strings.healthAddLabel.text,
              onTap: () => _add(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// A card that opens the charts.
class _ChartsLink extends StatelessWidget {
  const _ChartsLink();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: 14.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () => Get.toNamed<void>(AppRoutes.healthCharts),
        child: SoftCard(
          child: RowTile(
            icon: Icons.show_chart,
            color: AppColors.indigo,
            title: Strings.healthChartsTitle.text,
            subtitle: Strings.healthChartsLinkDesc.text,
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

/// A card that opens the food log.
class _FoodLink extends StatelessWidget {
  const _FoodLink();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: 14.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () => Get.toNamed<void>(AppRoutes.meals),
        child: SoftCard(
          child: RowTile(
            icon: Icons.restaurant_outlined,
            color: AppColors.amber,
            title: Strings.foodTitle.text,
            subtitle: Strings.foodLinkDesc.text,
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

/// A card that opens the medicines: how many of today's doses are taken.
class _MedicinesLink extends StatelessWidget {
  const _MedicinesLink();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final controller = Get.isRegistered<MedicinesController>()
        ? Get.find<MedicinesController>()
        : null;
    return Padding(
      padding: EdgeInsets.only(bottom: 14.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () => Get.toNamed<void>(AppRoutes.medicines),
        child: SoftCard(
          child: Obx(() {
            final summary = controller?.todaySummary;
            final language = currentLanguage();
            return RowTile(
              icon: Icons.medication_outlined,
              color: AppColors.indigo,
              title: Strings.medTitle.text,
              subtitle: summary == null
                  ? Strings.medLinkDesc.text
                  : Strings.medSummaryToday.withParams({
                      'done': NumberText.digits('${summary.done}', language),
                      'total': NumberText.digits('${summary.total}', language),
                    }),
              trailing: Icon(
                Icons.chevron_right,
                size: 20.w,
                color: scheme.onSurfaceVariant,
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// One card per measurement: its newest value, or an invitation to add one.
class _LatestGrid extends GetView<HealthController> {
  const _LatestGrid();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final language = currentLanguage();
    final latest = controller.latest;
    final bmi = controller.bmiX100;
    final today = controller.clock.today();
    final width = ContentWidth.availableWidth(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // Two cards to a row, one when the text is very large or the screen tiny.
    final perRow = (width < 300 || scale > 1.6) ? 1 : 2;
    const gap = 10.0;
    final cardWidth = (width - gap * (perRow - 1)) / perRow;

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final kind in healthKinds)
          SizedBox(
            width: cardWidth,
            child: _KindCard(
              kind: kind,
              record: latest[kind],
              language: language,
              today: today,
              extra: kind == HealthKind.weight && bmi != null
                  ? Strings.healthBmi.withParams({
                      'value': hundredths(bmi, language),
                    })
                  : null,
              weightX100: controller.weightX100,
            ),
          ),
      ],
    );
  }
}

class _KindCard extends GetView<HealthController> {
  const _KindCard({
    required this.kind,
    required this.record,
    required this.language,
    required this.today,
    required this.weightX100,
    this.extra,
  });

  final HealthKind kind;
  final HealthRecord? record;
  final AppLanguage language;
  final CalendarDay today;
  final int? weightX100;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final r = record;
    final color = kindColor(kind);
    final detail = r == null
        ? null
        : recordDetail(r, language, weightX100: weightX100);
    final when = r == null
        ? Strings.healthNotYet.text
        : DateText.heading(
            controller.clock.dayOf(r.recordedAt),
            today,
            language,
          );
    return Semantics(
      button: true,
      label:
          '${kindLabel(kind).text}: ${r == null ? Strings.healthNotYet.text : recordValue(r, language)}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () =>
            r == null ? openHealthForm(kind) : openHealthForm(kind, record: r),
        child: SoftCard(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(kindIcon(kind), size: 18.w, color: color),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      kindLabel(kind).text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.w),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  r == null ? NumberText.unavailable : recordValue(r, language),
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w800,
                    color: r == null
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                  ),
                ),
              ),
              if (detail != null || extra != null) ...[
                SizedBox(height: 2.w),
                Text(
                  [?detail, ?extra].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              SizedBox(height: 4.w),
              Text(
                when,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Recent extends GetView<HealthController> {
  const _Recent();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    if (!controller.loaded.value) return const SizedBox.shrink();
    final days = controller.days;
    if (days.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 24.w),
        child: Center(
          child: Text(
            Strings.healthEmpty.text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }
    final today = controller.clock.today();
    final weight = controller.weightX100;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 4.w, bottom: 8.w),
          child: Semantics(
            header: true,
            child: Text(
              Strings.healthRecent.text,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        for (final d in days) ...[
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: 4.w,
              bottom: 6.w,
              top: 4.w,
            ),
            child: Semantics(
              header: true,
              child: Text(
                DateText.heading(d.day, today, language),
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          SoftCard(
            child: Column(
              children: [
                for (var i = 0; i < d.records.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: scheme.outline),
                  RowTile(
                    icon: kindIcon(d.records[i].kind),
                    color: kindColor(d.records[i].kind),
                    title: kindLabel(d.records[i].kind).text,
                    subtitle: recordDetail(
                      d.records[i],
                      language,
                      weightX100: weight,
                    ),
                    trailing: Text(
                      recordValue(d.records[i], language),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    onTap: () =>
                        openHealthForm(d.records[i].kind, record: d.records[i]),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 12.w),
        ],
      ],
    );
  }
}
