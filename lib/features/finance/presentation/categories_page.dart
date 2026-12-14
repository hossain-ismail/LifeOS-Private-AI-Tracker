import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/account_type.dart';
import '../domain/category.dart';
import 'categories_controller.dart';
import 'finance_labels.dart';

/// The list of categories, for expenses or income, with a way to add one,
/// change one, and hide one.
class CategoriesPage extends GetView<CategoriesController> {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 24.w),
          children: [
            PageHeader(
              title: Strings.categoriesTitle.text,
              subtitle: Strings.categoriesSubtitle.text,
            ),
            SizedBox(height: 14.w),
            const _TypeSwitch(),
            SizedBox(height: 14.w),
            const _Lists(),
            SizedBox(height: 16.w),
            FilledButton.icon(
              onPressed: () => Get.toNamed<void>(
                AppRoutes.categoryForm,
                arguments: {'type': controller.tab.value},
              ),
              icon: const Icon(Icons.add),
              label: Text(Strings.categoryAdd.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeSwitch extends GetView<CategoriesController> {
  const _TypeSwitch();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      Widget segment(CategoryType type, String label) {
        final on = controller.tab.value == type;
        return Expanded(
          child: Semantics(
            button: true,
            selected: on,
            label: label,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(12.w),
              onTap: () => controller.selectTab(type),
              child: Container(
                constraints: BoxConstraints(minHeight: tapSize()),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? scheme.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(12.w),
                  border: on ? Border.all(color: scheme.outline) : null,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: on ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        );
      }

      return Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14.w),
        ),
        child: Row(
          children: [
            segment(CategoryType.expense, Strings.segExpense.text),
            SizedBox(width: 4.w),
            segment(CategoryType.income, Strings.segIncome.text),
          ],
        ),
      );
    });
  }
}

class _Lists extends GetView<CategoriesController> {
  const _Lists();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (!controller.loaded.value) return const SizedBox.shrink();
      final shown = controller.shown;
      final hidden = controller.hidden;
      if (shown.isEmpty && hidden.isEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 24.w),
          child: Center(
            child: Text(
              Strings.categoriesEmpty.text,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown.isNotEmpty) _Group(categories: shown),
          if (hidden.isNotEmpty) ...[
            SizedBox(height: 16.w),
            Padding(
              padding: EdgeInsets.only(left: 4.w, bottom: 8.w),
              child: Text(
                Strings.categoriesHidden.text,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            _Group(categories: hidden, dimmed: true),
          ],
        ],
      );
    });
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.categories, this.dimmed = false});

  final List<Category> categories;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SoftCard(
      child: Column(
        children: [
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) Divider(height: 1, color: scheme.outline),
            RowTile(
              dimmed: dimmed,
              icon: categoryIcon(categories[i].iconKey),
              color: Color(categories[i].colorValue),
              title: categoryLabel(categories[i]),
              trailing: Icon(
                Icons.chevron_right,
                size: 20.w,
                color: scheme.onSurfaceVariant,
              ),
              onTap: () => Get.toNamed<void>(
                AppRoutes.categoryForm,
                arguments: {'category': categories[i]},
              ),
            ),
          ],
        ],
      ),
    );
  }
}
