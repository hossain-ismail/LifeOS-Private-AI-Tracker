import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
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
import '../domain/transaction.dart';
import '../domain/transaction_type.dart';
import '../domain/budget.dart';
import 'budgets_controller.dart';
import 'budgets_page.dart';
import 'ledger_line.dart';
import 'money_controller.dart';

/// S07: the Money tab. The month's numbers, a filter, a search, and the
/// transactions grouped by day, with a button to add one.
class MoneyTab extends GetView<MoneyController> {
  const MoneyTab({super.key});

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
              // Right under the header, so it is where you just tapped even
              // on a small screen.
              const _SearchBox(),
              SizedBox(height: 14.w),
              const _BalanceCard(),
              SizedBox(height: 14.w),
              const _BudgetSummary(),
              const _ReportsLink(),
              const _Filter(),
              SizedBox(height: 14.w),
              const _Sections(),
            ],
          ),
          PositionedDirectional(
            end: side,
            bottom: 16.w,
            child: _AddButton(
              onTap: () => Get.toNamed<void>(
                AppRoutes.transactionForm,
                arguments: {'type': controller.filter.value},
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends GetView<MoneyController> {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final language = currentLanguage();
      final month = controller.month.value;
      return PageHeader(
        showBack: false,
        title: Strings.moduleMoney.text,
        subtitle: DateText.monthYear(month, language),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _IconAction(
              icon: Icons.chevron_left,
              label: Strings.moneyPrevMonth.text,
              onTap: controller.previousMonth,
            ),
            _IconAction(
              icon: Icons.chevron_right,
              label: Strings.moneyNextMonth.text,
              onTap: controller.canGoNext ? controller.nextMonth : null,
            ),
            _IconAction(
              icon: controller.searching.value ? Icons.close : Icons.search,
              label: controller.searching.value
                  ? Strings.moneySearchClose.text
                  : Strings.moneySearchLabel.text,
              onTap: controller.toggleSearch,
            ),
          ],
        ),
      );
    });
  }
}

/// A round icon button with a 48 px tap area.
class _IconAction extends StatelessWidget {
  const _IconAction({required this.icon, required this.label, this.onTap});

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

class _BalanceCard extends GetView<MoneyController> {
  const _BalanceCard();

  @override
  Widget build(BuildContext context) {
    final language = currentLanguage();
    return Obx(() {
      final currency = controller.currency;
      final totals = controller.monthTotals;
      Widget line(String arrow, String label, int minor) => Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            '$arrow $label ${NumberText.money(minor, currency, language: language)}',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
        ),
      );
      return Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.w),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, Color(0xFF145C34)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Strings.moneyTotalBalance.text,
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
                NumberText.money(
                  controller.totalBalance,
                  currency,
                  language: language,
                ),
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(height: 8.w),
            Row(
              children: [
                line('↑', Strings.moneyIncome.text, totals.incomeMinor),
                SizedBox(width: 8.w),
                line('↓', Strings.moneySpent.text, totals.expenseMinor),
              ],
            ),
          ],
        ),
      );
    });
  }
}

/// A small budget card under the balance: how much of this month's (or
/// week's) overall budget is used, or an invitation to set one. Tap for the
/// Budgets screen.
class _BudgetSummary extends StatelessWidget {
  const _BudgetSummary();

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<BudgetsController>()) return const SizedBox.shrink();
    final controller = Get.find<BudgetsController>();
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (!controller.loaded.value) return const SizedBox.shrink();
      final status = controller.summary;
      void open() => Get.toNamed<void>(AppRoutes.budgets);
      return Padding(
        padding: EdgeInsets.only(bottom: 14.w),
        child: status == null
            ? InkWell(
                borderRadius: BorderRadius.circular(18.w),
                onTap: open,
                child: SoftCard(
                  child: RowTile(
                    icon: Icons.pie_chart_outline,
                    color: AppColors.money,
                    title: Strings.moneyBudgetSet.text,
                    subtitle: Strings.moneyBudgetSetDesc.text,
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 20.w,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            : BudgetTile(
                status: status,
                title: status.budget.period == BudgetPeriod.monthly
                    ? Strings.moneyBudgetTitle.text
                    : '${Strings.moneyBudgetTitle.text} · ${Strings.segWeekly.text}',
                icon: Icons.pie_chart_outline,
                color: AppColors.money,
                onTap: open,
              ),
      );
    });
  }
}

/// A card that opens the reports.
class _ReportsLink extends StatelessWidget {
  const _ReportsLink();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: 14.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(18.w),
        onTap: () => Get.toNamed<void>(AppRoutes.reports),
        child: SoftCard(
          child: RowTile(
            icon: Icons.bar_chart_rounded,
            color: AppColors.indigo,
            title: Strings.reportsTitle.text,
            subtitle: Strings.reportsLinkDesc.text,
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

class _Filter extends GetView<MoneyController> {
  const _Filter();

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => SegmentedChoice<TransactionType?>(
        selected: controller.filter.value,
        onChanged: controller.setFilter,
        options: [
          (null, Strings.segAll.text),
          (TransactionType.expense, Strings.segExpenses.text),
          (TransactionType.income, Strings.segIncome.text),
          (TransactionType.transfer, Strings.segTransfers.text),
        ],
      ),
    );
  }
}

class _SearchBox extends GetView<MoneyController> {
  const _SearchBox();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (!controller.searching.value) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(top: 12.w),
        child: Semantics(
          label: Strings.moneySearchLabel.text,
          child: Container(
            constraints: BoxConstraints(minHeight: tapSize()),
            padding: EdgeInsets.symmetric(horizontal: 15.w),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border.all(
                color: AppColors.fieldBorder(Theme.of(context).brightness),
              ),
              borderRadius: BorderRadius.circular(14.w),
            ),
            child: TextField(
              autofocus: true,
              onChanged: controller.setQuery,
              textInputAction: TextInputAction.search,
              style: TextStyle(
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
              cursorColor: scheme.primary,
              decoration: InputDecoration.collapsed(
                hintText: Strings.moneySearchHint.text,
                hintStyle: TextStyle(
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _Sections extends GetView<MoneyController> {
  const _Sections();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Obx(() {
      if (!controller.loaded.value) return const SizedBox.shrink();
      final sections = controller.sections;
      if (sections.isEmpty) {
        final searching = controller.query.value.trim().isNotEmpty;
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 32.w),
          child: Center(
            child: Text(
              searching
                  ? Strings.moneyEmptySearch.text
                  : Strings.moneyEmptyMonth.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
        );
      }
      final today = controller.clock.today();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final section in sections) ...[
            Padding(
              padding: EdgeInsets.only(left: 4.w, bottom: 8.w, top: 4.w),
              child: Semantics(
                header: true,
                child: Text(
                  DateText.heading(section.day, today, language),
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            SoftCard(
              child: Column(
                children: [
                  for (var i = 0; i < section.entries.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: scheme.outline),
                    _Line(entry: section.entries[i]),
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

class _Line extends GetView<MoneyController> {
  const _Line({required this.entry});

  final LedgerEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = LedgerLine.of(
      entry,
      accounts: controller.accounts,
      categories: controller.categories,
      language: currentLanguage(),
      homeCurrencyCode: controller.currency.code,
    );
    final amountColor = switch (line.tone) {
      AmountTone.expense => AppColors.danger,
      AmountTone.income => scheme.primary,
      AmountTone.neutral => scheme.onSurface,
    };
    return RowTile(
      icon: line.icon,
      color: line.color,
      title: line.title,
      subtitle: line.subtitle,
      trailing: Text(
        line.amount,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
          color: amountColor,
        ),
      ),
      onTap: () => Get.toNamed<void>(
        AppRoutes.transactionForm,
        arguments: {'entry': entry},
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: Strings.moneyAddLabel.text,
      excludeSemantics: true,
      child: Material(
        color: scheme.primary,
        shape: const CircleBorder(),
        elevation: 4,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: tapSize(56),
            height: tapSize(56),
            child: Icon(Icons.add, size: 26.w, color: scheme.onPrimary),
          ),
        ),
      ),
    );
  }
}
