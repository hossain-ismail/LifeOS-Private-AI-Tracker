import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/translations/strings.dart';
import '../../../../core/device/device_profile.dart';
import '../../../../core/layout/scale.dart';
import '../../../../shared/format/current_language.dart';
import '../../../../shared/widgets/content_width.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/soft_card.dart';
import '../domain/model_advisor.dart';
import '../domain/model_item.dart';
import '../domain/model_self_test.dart';
import 'model_labels.dart';
import 'model_manager_controller.dart';

/// S22: the models that can be downloaded, what this phone can take, and
/// which one is in use.
class ModelsPage extends GetView<ModelManagerController> {
  const ModelsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final side = ContentWidth.sidePadding(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, 16.w, side, 32.w),
          children: [
            PageHeader(title: Strings.aiModelsTitle.text),
            SizedBox(height: 12.w),
            const _Intro(),
            const _List(),
          ],
        ),
      ),
    );
  }
}

class _Intro extends GetView<ModelManagerController> {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 13.sp,
      height: 1.4,
      color: scheme.onSurfaceVariant,
    );
    return Obx(() {
      final unknown = controller.ready.value && controller.device.value == null;
      return Padding(
        padding: EdgeInsets.only(bottom: 14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Strings.aiModelsIntro.text, style: style),
            SizedBox(height: 6.w),
            Text(Strings.aiModelsOptional.text, style: style),
            if (unknown) ...[
              SizedBox(height: 8.w),
              Text(
                Strings.aiModelsUnknownDevice.text,
                style: style.copyWith(color: scheme.error),
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _List extends GetView<ModelManagerController> {
  const _List();

  @override
  Widget build(BuildContext context) => Obx(() {
    final items = controller.items.toList();
    final loadError = controller.loadError.value;
    final device = controller.device.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loadError != null)
          Padding(
            padding: EdgeInsets.only(bottom: 12.w),
            child: Text(
              Strings.aiModelLoadFailed.text,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        for (final item in items) ...[
          _ModelCard(
            item: item,
            device: device,
            loaded: controller.loaded.value,
          ),
          SizedBox(height: 12.w),
        ],
      ],
    );
  });
}

class _ModelCard extends GetView<ModelManagerController> {
  const _ModelCard({
    required this.item,
    required this.device,
    required this.loaded,
  });

  final ModelItem item;
  final DeviceProfile? device;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final language = currentLanguage();
    final m = item.entry;
    final failed = item.status == ModelItemStatus.failed;
    final showBar =
        item.status == ModelItemStatus.downloading ||
        item.status == ModelItemStatus.verifying ||
        item.status == ModelItemStatus.paused;
    return SoftCard(
      padding: EdgeInsets.all(14.w),
      borderColor: item.isSelected && loaded ? AppColors.ai : null,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${m.name} · ${m.quantization}',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (item.isSelected && loaded) _Badge(Strings.aiModelInUse.text),
            ],
          ),
          SizedBox(height: 4.w),
          Text(
            ModelLabels.kind(m).text,
            style: TextStyle(fontSize: 12.5.sp, color: scheme.onSurfaceVariant),
          ),
          SizedBox(height: 2.w),
          Text(
            '${Strings.aiModelSize.withParams({'size': ModelLabels.size(m.sizeBytes, language)})}'
            ' · ${Strings.aiModelLicense.withParams({'license': m.license})}',
            style: TextStyle(fontSize: 12.5.sp, color: scheme.onSurfaceVariant),
          ),
          if (item.isRecommended) ...[
            SizedBox(height: 6.w),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _Badge(
                Strings.aiModelRecommended.text,
                color: AppColors.ai,
                flush: true,
              ),
            ),
          ],
          SizedBox(height: 10.w),
          Text(
            ModelLabels.status(item, language),
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
              color: failed ? scheme.error : scheme.onSurface,
            ),
          ),
          if (showBar) ...[
            SizedBox(height: 8.w),
            ClipRRect(
              borderRadius: BorderRadius.circular(99.w),
              child: LinearProgressIndicator(
                // No percentage while the file is being checked.
                value: item.status == ModelItemStatus.verifying
                    ? null
                    : item.progress,
                minHeight: 8.w,
                color: scheme.primary,
                backgroundColor: scheme.outline.withValues(alpha: 0.5),
              ),
            ),
          ],
          _FitNote(item: item),
          if (item.isSelected && loaded) const _SelfTest(),
          SizedBox(height: 10.w),
          _Actions(item: item, loaded: loaded),
        ],
      ),
    );
  }
}

/// A small soft pill ("In use", "Recommended"), as in the design.
class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.color, this.flush = false});
  final String text;
  final Color? color;

  /// No space before it (when it stands on its own line).
  final bool flush;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      margin: EdgeInsetsDirectional.only(start: flush ? 0 : 8.w),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.w),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99.w),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: tone,
        ),
      ),
    );
  }
}

/// The "Test the model" line of the model in use.
class _SelfTest extends GetView<ModelManagerController> {
  const _SelfTest();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final testing = controller.testing.value;
      final result = controller.testResult.value;
      final language = currentLanguage();
      final String? line = testing
          ? Strings.aiModelTesting.text
          : result == null
          ? null
          : ModelLabels.test(result, language);
      final bad = result != null && result.outcome != ModelTestOutcome.passed;
      return Padding(
        padding: EdgeInsets.only(top: 8.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (line != null)
              Text(
                line,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w700,
                  color: bad ? scheme.error : scheme.onSurface,
                ),
              ),
            if (line != null) SizedBox(height: 6.w),
            _Button(
              label: Strings.aiModelTest.text,
              onTap: testing ? null : controller.runSelfTest,
            ),
          ],
        ),
      );
    });
  }
}

/// Says why a model cannot be downloaded on this phone.
class _FitNote extends StatelessWidget {
  const _FitNote({required this.item});
  final ModelItem item;

  @override
  Widget build(BuildContext context) {
    final fit = item.fit;
    if (fit == null || fit.fits || item.isReady || item.isBusy) {
      return const SizedBox.shrink();
    }
    final language = currentLanguage();
    final text = fit.problem == ModelFitProblem.notEnoughRam
        ? Strings.aiModelNeedRam.text
        : Strings.aiModelNeedStorage.withParams({
            'size': ModelLabels.size(fit.storageNeeded, language),
          });
    return Padding(
      padding: EdgeInsets.only(top: 8.w),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5.sp,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    );
  }
}

class _Actions extends GetView<ModelManagerController> {
  const _Actions({required this.item, required this.loaded});

  final ModelItem item;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    final id = item.entry.id;
    final children = <Widget>[];
    switch (item.status) {
      case ModelItemStatus.notDownloaded:
      case ModelItemStatus.failed:
      case ModelItemStatus.paused:
        // Another download is running, or this phone cannot take the model.
        final blocked =
            controller.anyBusy || (item.fit != null && !item.fit!.fits);
        children.add(
          _Button(
            label:
                (item.status == ModelItemStatus.paused ||
                    (item.status == ModelItemStatus.failed &&
                        item.progress > 0))
                ? Strings.aiModelResume.text
                : Strings.aiModelDownload.text,
            filled: true,
            onTap: blocked ? null : () => _start(context),
          ),
        );
        if (item.progress > 0) {
          children.add(
            _Button(
              label: Strings.aiModelDelete.text,
              onTap: () => _confirmDelete(context),
            ),
          );
        }
      case ModelItemStatus.downloading:
        children.add(
          _Button(
            label: Strings.aiModelPause.text,
            filled: true,
            onTap: () => controller.pause(id),
          ),
        );
      case ModelItemStatus.verifying:
        break;
      case ModelItemStatus.ready:
        children.add(
          item.isSelected && loaded
              ? _Button(
                  label: Strings.aiModelStopUsing.text,
                  onTap: controller.unselect,
                )
              : _Button(
                  label: Strings.aiModelUse.text,
                  filled: true,
                  onTap: () => controller.select(id),
                ),
        );
        children.add(
          _Button(
            label: Strings.aiModelDelete.text,
            onTap: () => _confirmDelete(context),
          ),
        );
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 8.w, runSpacing: 8.w, children: children);
  }

  /// A fresh download asks first, because the file is large and may use
  /// mobile data. Resuming a stopped download does not ask again.
  Future<void> _start(BuildContext context) async {
    if (item.progress > 0) {
      await controller.download(item.entry.id);
      return;
    }
    final language = currentLanguage();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(Strings.aiModelConfirmTitle.text),
        content: Text(
          Strings.aiModelConfirmBody.withParams({
            'size': ModelLabels.size(item.entry.sizeBytes, language),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(Strings.cancel.text),
          ),
          FilledButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(Strings.aiModelDownload.text),
          ),
        ],
      ),
    );
    if (yes == true) await controller.download(item.entry.id);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final language = currentLanguage();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(Strings.aiModelDeleteTitle.text),
        content: Text(
          Strings.aiModelDeleteBody.withParams({
            'size': ModelLabels.size(item.entry.sizeBytes, language),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(Strings.cancel.text),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(Strings.aiModelDelete.text),
          ),
        ],
      ),
    );
    if (yes == true) await controller.delete(item.entry.id);
  }
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(tapSize(), tapSize())),
    );
    final text = Text(label, textAlign: TextAlign.center);
    return filled
        ? FilledButton(onPressed: onTap, style: style, child: text)
        : OutlinedButton(onPressed: onTap, style: style, child: text);
  }
}
