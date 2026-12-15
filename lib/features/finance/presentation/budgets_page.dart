import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/date_text.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/soft_card.dart';
import '../../profile/domain/currency.dart';
import '../domain/budget.dart';
import '../domain/budget_status.dart';
import '../../../shared/time/user_clock.dart';
import 'budget_card.dart';
import 'budgets_controller.dart';
import 'finance_labels.dart';

/// S10: the budgets of the current month or week, each with how much of it is
/// used.
class BudgetsPage extends GetView<BudgetsController> {
  const BudgetsPage({super.key});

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
                title: Strings.budgetsTitle.text,
                subtitle: _periodLabel(),
                trailing: _AddButton(
                  label: Strings.budgetsAdd.text,
                  onTap: () => Get.toNamed<void>(
                    AppRoutes.budgetForm,
                    arguments: {'period': controller.period.value},
                  ),
                ),
              ),
            ),
            SizedBox(height: 14.w),
            Obx(
              () => SegmentedChoice<BudgetPeriod>(
                selected: controller.period.value,
                onChanged: controller.setPeriod,
                options: [
                  (BudgetPeriod.monthly, Strings.segMonthly.text),
                  (BudgetPeriod.weekly, Strings.segWeekly.text),
                ],
              ),
            ),
            SizedBox(height: 14.w),
            const _Body(),
            SizedBox(height: 16.w),
            FilledButton.icon(
              onPressed: () => Get.toNamed<void>(
                AppRoutes.budgetForm,
                arguments: {'period': controller.period.value},
              ),
              icon: const Icon(Icons.add),
              label: Text(Strings.budgetsAdd.text),
            ),
          ],
        ),
      ),
    );
  }

  /// "December 2026", or "12 December – 18 December".
  String _periodLabel() {
    final language = currentLanguage();
    final range = controller.rangeOf(controller.period.value);
    final today = controller.clock.today();
    if (controller.period.value == BudgetPeriod.monthly) {
      return DateText.monthYear(CalendarMonth.fromDay(range.start), language);
    }
    final last = range.endExclusive.addDays(-1);
    return '${DateText.dayMonth(range.start, today, language)} – '
        '${DateText.dayMonth(last, today, language)}';
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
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
              child: Icon(Icons.add, size: 20.w, color: scheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends GetView<BudgetsController> {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (!controller.loaded.value) return const SizedBox.shrink();
      final total = controller.total;
      final categories = controller.categoryStatuses;
      if (total == null && categories.isEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 24.w),
          child: Center(
            child: Text(
              Strings.budgetsEmpty.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (total != null) ...[
            BudgetTile(
              status: total,
              title: Strings.budgetTotalTitle.text,
              icon: Icons.account_balance_wallet_outlined,
              color: AppColors.money,
              showPace: true,
            ),
            SizedBox(height: 12.w),
          ],
          for (final s in categories) ...[
            BudgetTile(
              status: s,
              title: _name(s),
              icon: _icon(s),
              color: _color(s),
            ),
            SizedBox(height: 12.w),
          ],
        ],
      );
    });
  }

  String _name(BudgetStatus s) {
    final c = controller.categoryById(s.budget.categoryId);
    return c == null ? '?' : categoryLabel(c);
  }

  IconData _icon(BudgetStatus s) {
    final c = controller.categoryById(s.budget.categoryId);
    return c == null ? Icons.category_outlined : categoryIcon(c.iconKey);
  }

  Color _color(BudgetStatus s) {
    final c = controller.categoryById(s.budget.categoryId);
    return c == null ? AppColors.indigo : Color(c.colorValue);
  }
}

/// One budget: its name, how much is used, a bar, and what is left. Tap to
/// change it.
class BudgetTile extends StatelessWidget {
  const BudgetTile({
    super.key,
    required this.status,
    required this.title,
    required this.icon,
    required this.color,
    this.showPace = false,
    this.onTap,
  });

  final BudgetStatus status;
  final String title;
  final IconData icon;
  final Color color;
  final bool showPace;

  /// What a tap does. By default: open the budget to change it.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final currency =
        Currencies.byCode(status.budget.currencyCode) ??
        Currencies.defaultCurrency;
    final texts = BudgetTexts(status, currency, language);
    final tone = budgetColor(status.level, scheme);
    return InkWell(
      borderRadius: BorderRadius.circular(18.w),
      onTap:
          onTap ??
          () => Get.toNamed<void>(
            AppRoutes.budgetForm,
            arguments: {'budget': status.budget},
          ),
      child: SoftCard(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ToneIcon(icon: icon, color: color),
                SizedBox(width: 12.w),
                Expanded(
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
              ],
            ),
            SizedBox(height: 10.w),
            Text(
              texts.spentOfLimit,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            SizedBox(height: 8.w),
            BudgetBar(status: status),
            SizedBox(height: 8.w),
            Row(
              children: [
                Expanded(
                  child: Text(
                    texts.percent,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    texts.remaining,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: tone,
                    ),
                  ),
                ),
              ],
            ),
            if (showPace) ...[
              SizedBox(height: 4.w),
              Text(
                texts.pace,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
