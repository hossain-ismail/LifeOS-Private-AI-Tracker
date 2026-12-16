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
import '../../../shared/widgets/round_buttons.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/meal.dart';
import 'health_labels.dart';
import 'meal_labels.dart';
import 'meals_controller.dart';

void openMealForm({Meal? meal}) =>
    Get.toNamed<void>(AppRoutes.mealForm, arguments: {'meal': meal});

/// The food log: the last month of meals by day, and a button to add one. It
/// only records; it does not judge what was eaten.
class MealsPage extends GetView<MealsController> {
  const MealsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(side, 16.w, side, 96.w),
              children: [
                PageHeader(title: Strings.foodTitle.text),
                SizedBox(height: 14.w),
                const _Days(),
              ],
            ),
            PositionedDirectional(
              end: side,
              bottom: 16.w,
              child: AddFab(
                color: AppColors.health,
                label: Strings.foodAddLabel.text,
                onTap: openMealForm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Days extends GetView<MealsController> {
  const _Days();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    if (!controller.loaded.value) return const SizedBox.shrink();
    final days = controller.days;
    if (days.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32.w),
        child: Center(
          child: Text(
            Strings.foodEmpty.text,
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
                for (var i = 0; i < d.meals.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: scheme.outline),
                  RowTile(
                    icon: Icons.restaurant_outlined,
                    color: AppColors.amber,
                    title: mealTypeLabel(d.meals[i].type).text,
                    subtitle: mealSummary(d.meals[i], language),
                    trailing: Text(
                      clockText(
                        controller.clock.minutesOfDay(d.meals[i].eatenAt),
                        language,
                      ),
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    onTap: () => openMealForm(meal: d.meals[i]),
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
