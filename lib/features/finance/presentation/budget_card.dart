import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../../profile/domain/app_language.dart';
import '../../profile/domain/currency.dart';
import '../domain/budget_status.dart';

/// The colour of a budget's bar and numbers by how full it is.
Color budgetColor(BudgetLevel level, ColorScheme scheme) => switch (level) {
  BudgetLevel.ok => scheme.primary,
  BudgetLevel.warning => AppColors.amber,
  BudgetLevel.over => AppColors.danger,
};

/// A progress bar for a budget. The bar is only a picture of the whole-number
/// percent; it never holds more than the full width.
class BudgetBar extends StatelessWidget {
  const BudgetBar({super.key, required this.status});

  final BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fraction = (status.percent.clamp(0, 100)) / 100;
    return Semantics(
      label: Strings.budgetPercentUsed.withParams({
        'percent': NumberText.digits('${status.percent}', currentLanguage()),
      }),
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99.w),
        child: SizedBox(
          height: 8.w,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: scheme.onSurface.withValues(alpha: 0.08)),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fraction,
                child: ColoredBox(color: budgetColor(status.level, scheme)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How the numbers of a budget read: "৳490.00 / ৳30,000.00", what is left or
/// over, and the pace.
class BudgetTexts {
  BudgetTexts(this.status, this.currency, this.language);

  final BudgetStatus status;
  final Currency currency;
  final AppLanguage language;

  String _money(int minor) =>
      NumberText.money(minor, currency, language: language);

  String get spentOfLimit =>
      '${_money(status.spentMinor)} / ${_money(status.limitMinor)}';

  String get percent => Strings.budgetPercentUsed.withParams({
    'percent': NumberText.digits('${status.percent}', language),
  });

  String get remaining => status.remainingMinor >= 0
      ? Strings.budgetLeft.withParams({'amount': _money(status.remainingMinor)})
      : Strings.budgetOver.withParams({
          'amount': _money(-status.remainingMinor),
        });

  /// "Day 13 of 31 · on pace for about ৳28,900.00", or just the day count when
  /// there is no pace yet.
  String get pace {
    final params = {
      'day': NumberText.digits('${status.daysElapsed}', language),
      'total': NumberText.digits('${status.range.totalDays}', language),
    };
    final projected = status.projectedMinor;
    if (projected == null) return Strings.budgetDay.withParams(params);
    return Strings.budgetPace.withParams({
      ...params,
      'amount': _money(projected),
    });
  }
}
