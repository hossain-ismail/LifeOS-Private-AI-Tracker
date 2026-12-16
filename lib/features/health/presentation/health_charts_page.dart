import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/choice_style.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/soft_card.dart';
import '../../profile/domain/app_language.dart';
import '../domain/health_record.dart';
import '../domain/health_trends.dart';
import 'charts/line_chart.dart';
import 'health_charts_controller.dart';
import 'health_labels.dart';

/// S19: trends over time for blood pressure, blood sugar, weight and heart
/// rate. It shows the numbers as they are; it does not say whether they are
/// good or bad.
class HealthChartsPage extends GetView<HealthChartsController> {
  const HealthChartsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            PageHeader(title: Strings.healthChartsTitle.text),
            SizedBox(height: 14.w),
            const _Controls(),
            SizedBox(height: 14.w),
            const _ChartCard(),
            SizedBox(height: 14.w),
            const _Stats(),
          ],
        ),
      ),
    );
  }
}

String _rangeLabel(TrendRange r) => switch (r) {
  TrendRange.week => Strings.healthRangeWeek.text,
  TrendRange.month => Strings.healthRangeMonth.text,
  TrendRange.quarter => Strings.healthRangeQuarter.text,
  TrendRange.year => Strings.healthRangeYear.text,
};

class _Controls extends GetView<HealthChartsController> {
  const _Controls();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kind = controller.kind.value;
    final unit = controller.glucoseUnit.value;

    Widget chip<T>(String label, bool selected, VoidCallback onTap) =>
        ChoiceChip(
          label: Text(label),
          labelStyle: choiceLabelStyle(context, selected: selected),
          selected: selected,
          selectedColor: scheme.primary.withValues(alpha: 0.15),
          backgroundColor: scheme.surface,
          side: BorderSide(color: selected ? scheme.primary : scheme.outline),
          onSelected: (_) => onTap(),
        );

    // As in the design: the measurement is a segmented control, the period
    // is a row of pills in the measurement's colour.
    final tone = kindColor(kind);
    Widget pill(String label, bool selected, VoidCallback onTap) => ChoiceChip(
      label: Text(label),
      labelStyle: choiceLabelStyle(
        context,
        selected: selected,
      ).copyWith(color: selected ? Colors.white : scheme.onSurface),
      selected: selected,
      selectedColor: tone,
      backgroundColor: scheme.surface,
      side: BorderSide(color: selected ? tone : scheme.outline),
      onSelected: (_) => onTap(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedChoice<HealthKind>(
          selected: kind,
          onChanged: controller.setKind,
          options: [for (final k in chartKinds) (k, kindLabel(k).text)],
        ),
        SizedBox(height: 12.w),
        Wrap(
          spacing: 8.w,
          runSpacing: 6.w,
          children: [
            for (final r in TrendRange.values)
              pill(
                _rangeLabel(r),
                r == controller.range.value,
                () => controller.setRange(r),
              ),
          ],
        ),
        if (kind == HealthKind.glucose) ...[
          SizedBox(height: 12.w),
          Wrap(
            spacing: 8.w,
            children: [
              for (final u in GlucoseUnit.values)
                chip<GlucoseUnit>(
                  glucoseUnitText(u),
                  u == unit,
                  () => controller.setGlucoseUnit(u),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A value of the chosen measurement as text, from hundredths.
String _value(HealthKind kind, GlucoseUnit unit, int x100, AppLanguage lang) =>
    switch (kind) {
      HealthKind.glucose =>
        '${hundredths(x100, lang)} ${glucoseUnitText(unit)}',
      HealthKind.weight => '${hundredths(x100, lang)} kg',
      HealthKind.heartRate => '${hundredths(x100, lang)} bpm',
      _ => hundredths(x100, lang),
    };

class _ChartCard extends GetView<HealthChartsController> {
  const _ChartCard();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final kind = controller.kind.value;
    final unit = controller.glucoseUnit.value;
    final lines = controller.lines;
    final from = controller.from;
    final to = controller.to;
    final today = controller.today;
    final color = kindColor(kind);
    final colors = kind == HealthKind.bp
        ? [AppColors.danger, AppColors.indigo]
        : [color];
    final all = [for (final l in lines) l.points];
    final empty = all.every((p) => p.isEmpty);

    final stats = controller.statsOf(all.first);
    final second = all.length > 1 ? controller.statsOf(all[1]) : null;
    String pair(int Function(TrendStats) pick) =>
        second == null || stats == null
        ? _value(kind, unit, stats == null ? 0 : pick(stats), language)
        : '${hundredths(pick(stats), language)}/${hundredths(pick(second), language)}';
    final semantics = stats == null
        ? Strings.healthChartsEmpty.text
        : Strings.healthChartSemantics.withParams({
            'kind': kindLabel(kind).text,
            'range': _rangeLabel(controller.range.value),
            'count': NumberText.digits('${stats.count}', language),
            'latest': pair((s) => s.latest),
            'average': pair((s) => s.average),
            'low': pair((s) => s.lowest),
            'high': pair((s) => s.highest),
          });

    return SoftCard(
      padding: EdgeInsets.all(16.w),
      child: empty
          ? Padding(
              padding: EdgeInsets.symmetric(vertical: 28.w),
              child: Center(
                child: Text(
                  Strings.healthChartsEmpty.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (kind == HealthKind.bp)
                  Padding(
                    padding: EdgeInsets.only(bottom: 10.w),
                    child: Wrap(
                      spacing: 14.w,
                      runSpacing: 4.w,
                      children: [
                        _Legend(colors[0], Strings.healthLegendTop.text),
                        _Legend(colors[1], Strings.healthLegendBottom.text),
                      ],
                    ),
                  ),
                LineChart(
                  series: all,
                  colors: colors,
                  from: from,
                  to: to,
                  height: 170.w,
                  grid: scheme.outline.withValues(alpha: 0.6),
                  semanticLabel: semantics,
                ),
                SizedBox(height: 6.w),
                ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          DateText.dayMonth(
                            controller.clock.dayOf(from),
                            today,
                            language,
                          ),
                          style: _small(scheme),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          DateText.dayMonth(today, today, language),
                          textAlign: TextAlign.end,
                          style: _small(scheme),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  TextStyle _small(ColorScheme scheme) =>
      TextStyle(fontSize: 11.sp, color: scheme.onSurfaceVariant);
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.text);

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10.w,
          height: 10.w,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6.w),
        Text(
          text,
          style: TextStyle(
            fontSize: 11.5.sp,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Stats extends GetView<HealthChartsController> {
  const _Stats();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final kind = controller.kind.value;
    final unit = controller.glucoseUnit.value;
    final lines = controller.lines;
    final first = controller.statsOf(lines.first.points);
    if (first == null) return const SizedBox.shrink();
    final second = lines.length > 1
        ? controller.statsOf(lines[1].points)
        : null;

    String show(int Function(TrendStats) pick) {
      if (second != null) {
        return '${hundredths(pick(first), language)}/${hundredths(pick(second), language)}';
      }
      return _value(kind, unit, pick(first), language);
    }

    Widget row(String label, String value) => Padding(
      padding: EdgeInsets.symmetric(vertical: 4.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return SoftCard(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.w),
      child: Column(
        children: [
          row(Strings.healthLatest.text, show((s) => s.latest)),
          row(Strings.healthStatAverage.text, show((s) => s.average)),
          row(Strings.healthStatLowest.text, show((s) => s.lowest)),
          row(Strings.healthStatHighest.text, show((s) => s.highest)),
          row(
            Strings.healthStatCount.text,
            NumberText.digits('${first.count}', language),
          ),
        ],
      ),
    );
  }
}
