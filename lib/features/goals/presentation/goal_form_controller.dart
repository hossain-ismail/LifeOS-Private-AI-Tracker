import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/translations/strings.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../finance/domain/finance_rules.dart';
import '../../finance/presentation/finance_labels.dart';
import '../../finance/presentation/user_context.dart';
import '../../profile/domain/currency.dart';
import '../../time/domain/duration_parser.dart';
import '../../time/domain/time_entry.dart';
import '../../time/presentation/time_labels.dart';
import '../domain/goal.dart';
import '../domain/goal_rules.dart';
import '../domain/goal_use_cases.dart';
import 'goal_labels.dart';

/// State of the add / change goal screen (S20).
class GoalFormController extends GetxController {
  GoalFormController({
    required this.addGoal,
    required this.changeTarget,
    required this.deleteGoal,
    required UserContext context,
    required this.availableMetrics,
    this.categoriesStream,
    this.editing,
    void Function()? onDone,
  }) : _context = context,
       _onDone = onDone ?? Get.back,
       metric =
           (editing?.metric ??
                   availableMetrics.firstOrNull ??
                   GoalMetric.timeLogged)
               .obs,
       period = (editing?.period ?? GoalPeriod.weekly).obs,
       categoryId = Rxn<String>(editing?.categoryId);

  final AddGoal addGoal;
  final ChangeGoalTarget changeTarget;
  final DeleteGoal deleteGoal;
  final UserContext _context;
  final void Function() _onDone;

  /// The kinds of goal the user can set (their parts of the app that are on).
  final List<GoalMetric> availableMetrics;

  /// Time categories to choose from, for a goal on time logged.
  final Stream<List<ActivityCategory>>? categoriesStream;
  final RxList<ActivityCategory> categories = <ActivityCategory>[].obs;
  StreamSubscription<List<ActivityCategory>>? _categorySubscription;

  final Goal? editing;
  bool get isEditing => editing != null;

  final Rx<GoalMetric> metric;
  final Rx<GoalPeriod> period;

  /// For time goals: one category, or null for all time logged.
  final Rxn<String> categoryId;

  late final TextEditingController targetField;
  final RxMap<String, String> errors = <String, String>{}.obs;
  final RxBool isSaving = false.obs;

  Currency get currency => _context.currency.value;

  /// The currency of a goal being changed, else the user's own.
  Currency get _currency => isEditing && editing!.currencyCode != null
      ? Currencies.byCode(editing!.currencyCode!) ?? currency
      : currency;

  @override
  void onInit() {
    super.onInit();
    _categorySubscription = categoriesStream?.listen(categories.assignAll);
    final g = editing;
    targetField = TextEditingController(
      text: g == null
          ? ''
          : g.metric.isDuration
          ? DurationText.format(g.target, currentLanguage())
          : NumberText.plainAmount(
              g.target,
              _currency.minorUnitDigits,
              language: currentLanguage(),
            ),
    );
  }

  void setMetric(GoalMetric m) {
    if (isEditing) return;
    metric.value = m;
    if (m != GoalMetric.timeLogged) categoryId.value = null;
    errors.remove('target');
  }

  void setPeriod(GoalPeriod p) {
    if (isEditing) return;
    period.value = p;
    errors.remove('target');
  }

  void setCategory(String? id) {
    if (isEditing) return;
    categoryId.value = id;
    errors.remove('general');
  }

  void clearError(String key) => errors.remove(key);

  /// The target typed, in minutes or small money units, or null with the
  /// error set.
  int? _target() {
    final text = targetField.text;
    if (metric.value.isDuration) {
      final parsed = DurationParser.parse(
        text,
        maxMinutes: GoalRules.maxMinutes(period.value),
      );
      if (!parsed.isValid) {
        errors['target'] = parsed.error == DurationError.tooLong
            ? Strings.goalErrTooLong.text
            : durationErrorText(parsed.error!).text;
        return null;
      }
      return parsed.minutes;
    }
    final parsed = AmountParser.parse(
      text,
      fractionDigits: _currency.minorUnitDigits,
    );
    if (!parsed.isValid) {
      errors['target'] = amountErrorText(parsed.error!).text;
      return null;
    }
    return parsed.minor;
  }

  Future<void> save() async {
    if (isSaving.value) return;
    errors.clear();
    final target = _target();
    if (target == null) return;
    isSaving.value = true;
    try {
      if (isEditing) {
        await changeTarget(editing!.id, target);
      } else {
        await addGoal(
          GoalDraft(
            metric: metric.value,
            period: period.value,
            target: target,
            startDay: _context.clock.value.today(),
            categoryId: metric.value == GoalMetric.timeLogged
                ? categoryId.value
                : null,
            currencyCode: metric.value == GoalMetric.saving
                ? currency.code
                : null,
          ),
        );
      }
      _onDone();
    } on GoalsException catch (e) {
      errors[e.error == GoalsError.exists ? 'general' : 'target'] =
          goalsErrorMessage(e.error);
    } on FinanceException catch (e) {
      errors['target'] = financeErrorMessage(e.error);
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> delete() async {
    final g = editing;
    if (g == null || isSaving.value) return;
    isSaving.value = true;
    try {
      await deleteGoal(g.id);
      _onDone();
    } catch (_) {
      errors['general'] = Strings.errSaveFailed.text;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    _categorySubscription?.cancel();
    targetField.dispose();
    super.onClose();
  }
}
