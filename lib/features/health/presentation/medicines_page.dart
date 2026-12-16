import 'dart:async';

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
import '../../../shared/widgets/round_buttons.dart';
import '../../../shared/widgets/soft_card.dart';
import '../../profile/domain/app_language.dart';
import '../domain/medicine.dart';
import '../domain/medicine_rules.dart';
import 'health_labels.dart';
import 'medicine_labels.dart';
import 'medicines_controller.dart';

void openMedicineForm({Medicine? medicine}) => Get.toNamed<void>(
  AppRoutes.medicineForm,
  arguments: {'medicine': medicine},
);

/// S17: today's doses with Taken / Skip, how regularly they were taken, and
/// the medicine list. It records; it does not give medical advice.
class MedicinesPage extends StatefulWidget {
  const MedicinesPage({super.key});

  @override
  State<MedicinesPage> createState() => _MedicinesPageState();
}

class _MedicinesPageState extends State<MedicinesPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Read the clock again each minute, so a dose turns from "time to take
    // it" to "missed" while the screen is open.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (Get.isRegistered<MedicinesController>()) {
        Get.find<MedicinesController>().tick.value++;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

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
                PageHeader(title: Strings.medTitle.text),
                SizedBox(height: 14.w),
                const _Empty(),
                const _Today(),
                const _Regularity(),
                const _Mine(),
                SizedBox(height: 8.w),
                Text(
                  Strings.healthNotice.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            PositionedDirectional(
              end: side,
              bottom: 16.w,
              child: AddFab(
                color: AppColors.health,
                label: Strings.medAddLabel.text,
                onTap: openMedicineForm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends GetView<MedicinesController> {
  const _Empty();

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!controller.loaded.value || controller.current.isNotEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.w),
      child: Center(
        child: Text(
          Strings.medNone.text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.sp,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  });
}

Color _stateColor(DoseState s, ColorScheme scheme) => switch (s) {
  DoseState.taken => scheme.primary,
  DoseState.skipped => scheme.onSurfaceVariant,
  DoseState.missed => AppColors.danger,
  DoseState.due => AppColors.amber,
  DoseState.upcoming => scheme.onSurfaceVariant,
};

class _Today extends GetView<MedicinesController> {
  const _Today();

  @override
  Widget build(BuildContext context) => Obx(() => _body(context));

  Widget _body(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final rows = controller.today;
    if (controller.current.isEmpty) return const SizedBox.shrink();
    if (rows.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(bottom: 14.w),
        child: Center(
          child: Text(
            Strings.medNothingToday.text,
            style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 4.w, bottom: 8.w),
          child: Semantics(
            header: true,
            child: Text(
              Strings.medToday.text,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        for (final r in rows) ...[
          _DoseCard(row: r, language: language),
          SizedBox(height: 10.w),
        ],
        SizedBox(height: 4.w),
      ],
    );
  }
}

class _DoseCard extends GetView<MedicinesController> {
  const _DoseCard({required this.row, required this.language});

  final DoseRow row;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m = row.dose.medicine;
    final state = row.state;
    final answered = state == DoseState.taken || state == DoseState.skipped;
    final color = _stateColor(state, scheme);
    final taken = state == DoseState.taken;
    return SoftCard(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ToneIcon(
                icon: taken ? Icons.check : Icons.medication_outlined,
                color: taken ? scheme.primary : AppColors.health,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicineLine(m),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.w),
                    Text(
                      '${foodRelationLabel(m.food).text} · ${doseStateLabel(state).text}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                clockText(row.dose.slot, language),
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.w),
          if (answered)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => controller.undo(row.dose),
                child: Text(Strings.medUndo.text),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.health,
                    ),
                    onPressed: () => controller.take(row.dose),
                    child: Text(Strings.medTaken.text),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => controller.skip(row.dose),
                    child: Text(Strings.medSkip.text),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Regularity extends GetView<MedicinesController> {
  const _Regularity();

  @override
  Widget build(BuildContext context) => Obx(() {
    if (controller.current.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final a = controller.adherence;
    final percent = a.percent;
    String n(int v) => NumberText.digits('$v', language);
    return Padding(
      padding: EdgeInsets.only(bottom: 14.w),
      child: SoftCard(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Strings.medAdherence.text,
              style: TextStyle(fontSize: 12.sp, color: scheme.onSurfaceVariant),
            ),
            SizedBox(height: 4.w),
            if (percent == null)
              Text(
                Strings.medAdherenceNone.text,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              Text(
                Strings.medAdherenceValue.withParams({'percent': n(percent)}),
                style: TextStyle(
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
              SizedBox(height: 4.w),
              Text(
                Strings.medAdherenceDetail.withParams({
                  'taken': n(a.taken),
                  'skipped': n(a.skipped),
                  'missed': n(a.missed),
                }),
                style: TextStyle(
                  fontSize: 12.sp,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  });
}

class _Mine extends GetView<MedicinesController> {
  const _Mine();

  @override
  Widget build(BuildContext context) => Obx(() {
    final list = controller.current;
    if (list.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 4.w, bottom: 8.w),
          child: Semantics(
            header: true,
            child: Text(
              Strings.medMine.text,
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
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0) Divider(height: 1, color: scheme.outline),
                RowTile(
                  icon: Icons.medication_outlined,
                  color: AppColors.indigo,
                  title: medicineLine(list[i]),
                  subtitle: [
                    [for (final t in list[i].times) clockText(t, language)]
                        .join(', '),
                    foodRelationLabel(list[i].food).text,
                    if (list[i].endDay != null)
                      Strings.medEnds.withParams({
                        'date': DateText.dayMonth(
                          list[i].endDay!,
                          controller.clock.today(),
                          language,
                        ),
                      }),
                  ].join(' · '),
                  onTap: () => openMedicineForm(medicine: list[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  });
}
