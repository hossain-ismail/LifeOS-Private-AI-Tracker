import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/report_math.dart';
import 'charts/bar_chart.dart';
import 'charts/donut_chart.dart';
import 'finance_labels.dart';
import 'reports_controller.dart';

/// The colour of the slice that gathers the small categories.
const Color _otherColor = Color(0xFF9AA5A0);

/// S11: where the money went (or came from) this month, the last six months,
/// and what was saved.
class ReportsPage extends GetView<ReportsController> {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            Obx(
              () => PageHeader(
                title: Strings.reportsTitle.text,
                subtitle: DateText.monthYear(
                  controller.month.value,
                  currentLanguage(),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RoundButton(
                      icon: Icons.chevron_left,
                      label: Strings.moneyPrevMonth.text,
                      onTap: controller.previousMonth,
                    ),
                    _RoundButton(
                      icon: Icons.chevron_right,
                      label: Strings.moneyNextMonth.text,
                      onTap: controller.canGoNext ? controller.nextMonth : null,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 14.w),
            Obx(
              () => SegmentedChoice<ReportTab>(
                selected: controller.tab.value,
                onChanged: controller.setTab,
                options: [
                  (ReportTab.spending, Strings.segSpending.text),
                  (ReportTab.income, Strings.segIncome.text),
                  (ReportTab.savings, Strings.segSavings.text),
                ],
              ),
            ),
            SizedBox(height: 14.w),
            const _Content(),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24.w,
        child: SizedBox(
          width: tapSize(),
          height: tapSize(),
          child: Center(
            child: Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: scheme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outline),
              ),
              child: Icon(
                icon,
                size: 20.w,
                color: enabled
                    ? scheme.onSurface
                    : scheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Content extends GetView<ReportsController> {
  const _Content();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Read the things the screen depends on first, in every case.
      final tab = controller.tab.value;
      if (!controller.loaded.value) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tab == ReportTab.savings)
            const _SavingsSummary()
          else
            const _Categories(),
          SizedBox(height: 14.w),
          const _Months(),
        ],
      );
    });
  }
}

/// The donut and its legend for spending or income.
class _Categories extends GetView<ReportsController> {
  const _Categories();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final currency = controller.currency;
    final breakdown = controller.breakdown;
    final isIncome = controller.tab.value == ReportTab.income;

    if (breakdown.isEmpty) {
      return SoftCard(
        padding: EdgeInsets.all(24.w),
        child: Center(
          child: Text(
            Strings.reportNoData.text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }

    String nameOf(CategorySlice s) {
      if (s.isOther) return Strings.reportOther.text;
      final c = controller.categoryById(s.categoryId);
      return c == null ? '?' : categoryLabel(c);
    }

    Color colorOf(CategorySlice s) {
      if (s.isOther) return _otherColor;
      final c = controller.categoryById(s.categoryId);
      return c == null ? _otherColor : Color(c.colorValue);
    }

    final biggest = breakdown.slices.first;
    final kind = isIncome ? Strings.segIncome.text : Strings.segSpending.text;
    final label = Strings.reportDonutSemantics.withParams({
      'kind': kind,
      'total': NumberText.money(
        breakdown.totalMinor,
        currency,
        language: language,
      ),
      'name': nameOf(biggest),
      'percent': NumberText.digits('${biggest.percent}', language),
    });

    return SoftCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final size = (constraints.maxWidth * 0.62).clamp(140.0, 220.0);
              return Center(
                child: DonutChart(
                  size: size,
                  strokeWidth: size * 0.11,
                  track: scheme.onSurface.withValues(alpha: 0.07),
                  semanticLabel: label,
                  values: [for (final s in breakdown.slices) s.amountMinor],
                  colors: [for (final s in breakdown.slices) colorOf(s)],
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          NumberText.money(
                            breakdown.totalMinor,
                            currency,
                            language: language,
                          ),
                          style: TextStyle(
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        isIncome
                            ? Strings.reportTotalIncome.text
                            : Strings.reportTotalSpent.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 14.w),
          for (final s in breakdown.slices)
            _LegendRow(
              color: colorOf(s),
              name: nameOf(s),
              percent: NumberText.digits('${s.percent}%', language),
              amount: NumberText.money(
                s.amountMinor,
                currency,
                language: language,
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.name,
    required this.percent,
    required this.amount,
  });

  final Color color;
  final String name;
  final String percent;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.w),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: 28.w),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 12.w,
                height: 12.w,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              flex: 3,
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              percent,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            SizedBox(width: 8.w),
            Flexible(
              flex: 3,
              fit: FlexFit.tight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  amount,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// This month's income, spending, what was kept, and how much of the income.
class _SavingsSummary extends GetView<ReportsController> {
  const _SavingsSummary();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final currency = controller.currency;
    final m = controller.selected;
    final rate = ReportMath.savingRate(
      income: m.incomeMinor,
      saved: m.savedMinor,
    );
    String money(int v) => NumberText.money(v, currency, language: language);

    Widget row(String label, String value, {Color? color}) => Padding(
      padding: EdgeInsets.symmetric(vertical: 6.w),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: color ?? scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );

    final saved = m.savedMinor;
    return SoftCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            Strings.reportSaved.text,
            style: TextStyle(fontSize: 12.sp, color: scheme.onSurfaceVariant),
          ),
          SizedBox(height: 4.w),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              money(saved),
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w800,
                color: saved < 0 ? AppColors.danger : scheme.primary,
              ),
            ),
          ),
          SizedBox(height: 8.w),
          row(Strings.moneyIncome.text, money(m.incomeMinor)),
          row(Strings.moneySpent.text, money(m.expenseMinor)),
          if (rate != null) ...[
            SizedBox(height: 4.w),
            Text(
              rate >= 0
                  ? Strings.reportKept.withParams({
                      'percent': NumberText.digits('$rate', language),
                    })
                  : Strings.reportOverspent.text,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: rate >= 0 ? scheme.primary : AppColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The six-month bars with the change from last month.
class _Months extends GetView<ReportsController> {
  const _Months();

  String _short(int month) {
    final name = DateText.monthName(month);
    return name.characters.take(3).toString();
  }

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final currency = controller.currency;
    final tab = controller.tab.value;
    final series = controller.series;
    final values = controller.barValues;
    final change = controller.change;

    final title = switch (tab) {
      ReportTab.spending => Strings.reportMonthlySpending.text,
      ReportTab.income => Strings.reportMonthlyIncome.text,
      ReportTab.savings => Strings.reportMonthlySavings.text,
    };

    String? delta;
    Color? deltaColor;
    if (tab != ReportTab.savings && change != null) {
      final before = DateText.monthName(series[series.length - 2].month.month);
      final percent = NumberText.digits('${change.abs()}', language);
      delta = change == 0
          ? Strings.reportDeltaSame.withParams({'month': before})
          : (change > 0 ? Strings.reportDeltaUp : Strings.reportDeltaDown)
                .withParams({'percent': percent, 'month': before});
      // More spending is bad news, more income is good news.
      final good = tab == ReportTab.income ? change >= 0 : change <= 0;
      deltaColor = change == 0
          ? scheme.onSurfaceVariant
          : (good ? scheme.primary : AppColors.danger);
    }

    final list = [
      for (var i = 0; i < series.length; i++)
        '${DateText.monthName(series[i].month.month)} '
            '${NumberText.money(values[i], currency, language: language)}',
    ].join(', ');

    final barColor = switch (tab) {
      ReportTab.spending => AppColors.danger,
      ReportTab.income => scheme.primary,
      ReportTab.savings => scheme.primary,
    };

    return SoftCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          if (delta != null)
            Padding(
              padding: EdgeInsets.only(top: 2.w),
              child: Text(
                delta,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: deltaColor,
                ),
              ),
            ),
          SizedBox(height: 12.w),
          BarChart(
            values: values,
            height: 120.w,
            color: barColor,
            negativeColor: AppColors.danger,
            track: scheme.outline,
            highlight: values.length - 1,
            semanticLabel: Strings.reportBarSemantics.withParams({
              'title': title,
              'list': list,
            }),
          ),
          SizedBox(height: 6.w),
          Row(
            children: [
              for (var i = 0; i < series.length; i++)
                Expanded(
                  child: Text(
                    NumberText.digits(_short(series[i].month.month), language),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      fontWeight: i == series.length - 1
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: i == series.length - 1
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
