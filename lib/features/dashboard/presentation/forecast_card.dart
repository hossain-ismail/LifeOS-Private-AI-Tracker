import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/format/number_text.dart';
import '../../ai/ask/domain/month_forecast.dart';
import '../../profile/domain/currency.dart';
import '../domain/forecast_bars.dart';

/// Where this month's spending may end, why, and a small chart. With too few
/// records it says so and shows no number.
class ForecastCard extends StatelessWidget {
  const ForecastCard({
    super.key,
    required this.currency,
    this.forecast,
    this.chart,
    this.budgetMinor,
  });

  final Currency currency;
  final MonthForecast? forecast;
  final ForecastBars? chart;

  /// The monthly budget, when there is one.
  final int? budgetMinor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    String amount(int minor) =>
        NumberText.money(minor, currency, language: language);
    final muted = TextStyle(
      fontSize: 11.5.sp,
      height: 1.4,
      color: scheme.onSurfaceVariant,
    );
    final forecast = this.forecast;
    final chart = this.chart;
    final budget = budgetMinor;

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          AppColors.indigo.withValues(alpha: 0.10),
          scheme.surface,
        ),
        borderRadius: BorderRadius.circular(18.w),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8.w,
            children: [
              Text(
                Strings.forecastTitle.text,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              Text(Strings.forecastSource.text, style: muted),
            ],
          ),
          SizedBox(height: 8.w),
          if (forecast == null)
            Text(Strings.homeBriefNeedMore.text, style: muted)
          else ...[
            Text(
              Strings.forecastHeadline.withParams({
                'amount': amount(forecast.projectedMinor),
              }),
              style: TextStyle(
                fontSize: 16.sp,
                height: 1.35,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            SizedBox(height: 4.w),
            if (budget != null)
              Text(
                (forecast.projectedMinor > budget
                        ? Strings.forecastOver
                        : Strings.forecastUnder)
                    .withParams({
                      'budget': amount(budget),
                      'amount': amount(
                        (budget - forecast.projectedMinor).abs(),
                      ),
                    }),
                style: muted,
              ),
            Text(
              Strings.forecastBasis.withParams({
                'days': NumberText.digits('${forecast.paceDays}', language),
              }),
              style: muted,
            ),
            if (forecast.oneOffs > 0)
              Text(Strings.forecastOneOffs.text, style: muted),
            if (chart != null) ...[
              SizedBox(height: 12.w),
              _Chart(chart, amount),
              SizedBox(height: 6.w),
              Text(
                chart.byMonth
                    ? Strings.forecastByMonth.text
                    : Strings.forecastThisMonth.text,
                style: muted,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart(this.chart, this.amount);

  final ForecastBars chart;
  final String Function(int) amount;

  String _label(ForecastBar bar) {
    final language = currentLanguage();
    if (chart.byMonth) {
      return DateText.monthName(bar.day.month).characters.take(3).toString();
    }
    return bar.estimate
        ? Strings.forecastEnd.text
        : NumberText.digits('${bar.day.day}', language);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final most = chart.bars.fold(1, (a, b) => math.max(a, b.amountMinor));
    final height = 64.w;
    return Semantics(
      label: [
        for (final b in chart.bars)
          '${_label(b)} ${amount(b.amountMinor)}'
              '${b.estimate ? ' (${Strings.forecastEstimate.text})' : ''}',
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final b in chart.bars)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 3.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      key: ValueKey(b.estimate ? 'bar-estimate' : 'bar'),
                      // A sliver for nothing, so the bar can still be seen.
                      height: math.max(3.w, height * b.amountMinor / most),
                      width: double.infinity,
                      child: CustomPaint(
                        painter: BarPainter(
                          color: AppColors.indigo,
                          striped: b.estimate,
                        ),
                      ),
                    ),
                    SizedBox(height: 4.w),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _label(b),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A rounded bar; striped when it is only an estimate.
class BarPainter extends CustomPainter {
  const BarPainter({required this.color, required this.striped});

  final Color color;
  final bool striped;

  @override
  void paint(Canvas canvas, Size size) {
    final bar = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(4),
    );
    final fill = Paint()
      ..color = color.withValues(alpha: striped ? 0.25 : 0.55);
    canvas.drawRRect(bar, fill);
    if (!striped) return;
    canvas.clipRRect(bar);
    final line = Paint()
      ..color = color
      ..strokeWidth = 3;
    for (var x = -size.height; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }
  }

  @override
  bool shouldRepaint(BarPainter old) =>
      old.color != color || old.striped != striped;
}
