import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/duration_text.dart';
import '../../../shared/format/number_text.dart';
import '../../../shared/widgets/app_toggle.dart';
import '../../../shared/widgets/hero_card.dart';
import '../../../shared/widgets/soft_card.dart';
import '../domain/step_log.dart';
import 'steps_controller.dart';

/// "6,240": a step count in the user's digits.
String stepsText(int steps) =>
    NumberText.decimal(steps.toDouble(), language: currentLanguage());

/// Walking, on the Health tab: today's steps against the goal, the automatic
/// switch, and a walk to start and stop.
class WalkingCard extends GetView<StepsController> {
  const WalkingCard({super.key});

  Future<void> _editGoal(BuildContext context) async {
    final goal = await showDialog<int>(
      context: context,
      builder: (_) => _GoalDialog(controller.log.value.goal),
    );
    if (goal != null) await controller.setGoal(goal);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12.sp, color: scheme.onSurfaceVariant);
    return SoftCard(
      padding: EdgeInsets.all(14.w),
      child: Obx(() {
        final log = controller.log.value;
        final today = controller.today;
        final left = log.goal - today;
        final started = log.walkStartedAt;
        final problem = controller.problem.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The goal button moves to its own line when text is large.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_walk, color: AppColors.primary),
                    SizedBox(width: 8.w),
                    Text(
                      Strings.stepsTitle.text,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => _editGoal(context),
                  child: Text(
                    Strings.stepsGoal.withParams({'n': stepsText(log.goal)}),
                  ),
                ),
              ],
            ),
            Text(
              Strings.stepsCount.withParams({'n': stepsText(today)}),
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            Text(
              left > 0
                  ? Strings.stepsToGo.withParams({'n': stepsText(left)})
                  : Strings.stepsGoalDone.text,
              style: muted,
            ),
            SizedBox(height: 8.w),
            ThinBar(fraction: today / log.goal, color: AppColors.primary),
            SizedBox(height: 8.w),
            Semantics(
              toggled: log.automatic,
              label: Strings.stepsAuto.text,
              excludeSemantics: true,
              child: InkWell(
                onTap: () => controller.setAutomatic(!log.automatic),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: tapSize()),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Strings.stepsAuto.text,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                            ),
                            Text(Strings.stepsAutoDesc.text, style: muted),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      AppToggle(value: log.automatic),
                    ],
                  ),
                ),
              ),
            ),
            if (problem != null)
              Padding(
                padding: EdgeInsets.only(top: 6.w),
                child: Text(
                  problem == StepProblem.denied
                      ? Strings.stepsDenied.text
                      : Strings.stepsNoSensor.text,
                  style: TextStyle(fontSize: 12.sp, color: scheme.error),
                ),
              ),
            SizedBox(height: 8.w),
            if (started != null) ...[
              Text(
                Strings.stepsWalk.withParams({
                  'n': stepsText(log.walkSteps),
                  'duration': DurationText.format(
                    controller.clock.now().difference(started).inMinutes,
                    currentLanguage(),
                  ),
                }),
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
              SizedBox(height: 6.w),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: Size.fromHeight(tapSize()),
                ),
                onPressed: controller.stopWalk,
                icon: const Icon(Icons.stop),
                label: Text(Strings.stepsStop.text),
              ),
            ] else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.fromHeight(tapSize()),
                ),
                onPressed: controller.startWalk,
                icon: const Icon(Icons.play_arrow),
                label: Text(Strings.stepsStart.text),
              ),
          ],
        );
      }),
    );
  }
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog(this.goal);

  final int goal;

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  late final TextEditingController _text = TextEditingController(
    text: '${widget.goal}',
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = int.tryParse(_text.text);
    final valid =
        value != null && value >= StepLog.minGoal && value <= StepLog.maxGoal;
    return AlertDialog(
      title: Text(Strings.stepsGoalTitle.text),
      content: TextField(
        key: const Key('step_goal'),
        controller: _text,
        keyboardType: TextInputType.number,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          helperText: '${StepLog.minGoal}–${StepLog.maxGoal}',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(Strings.cancel.text),
        ),
        TextButton(
          onPressed: valid ? () => Navigator.pop(context, value) : null,
          child: Text(Strings.save.text),
        ),
      ],
    );
  }
}
