import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/translations/strings.dart';
import '../../../../core/layout/scale.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/content_width.dart';
import 'ai_setup_controller.dart';
import 'ai_status_message.dart';

AiSetupController? _setup() => Get.isRegistered<AiSetupController>()
    ? Get.find<AiSetupController>()
    : null;

AiStatusMessage? _message(AiSetupController c) => AiStatusMessage.of(
  c.status.value,
  modelBytes: c.manager.catalog.defaultModel?.sizeBytes ?? 0,
);

/// The strip at the top of the chat that says the AI model is missing, and
/// why. Red when something is wrong, amber while it is on its way. Nothing
/// when the model is ready.
class AiChatBanner extends StatelessWidget {
  const AiChatBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final c = _setup();
    if (c == null) return const SizedBox.shrink();
    return Obx(() {
      final m = _message(c);
      if (m == null) return const SizedBox.shrink();
      final tone = m.isProblem ? AppColors.danger : AppColors.amber;
      final scheme = Theme.of(context).colorScheme;
      final side = ContentWidth.sidePadding(context);
      return Padding(
        padding: EdgeInsets.fromLTRB(side, 4.w, side, 4.w),
        child: Container(
          key: Key(m.isProblem ? 'ai.banner.problem' : 'ai.banner.busy'),
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14.w),
            border: Border.all(color: tone.withValues(alpha: 0.6)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                m.isProblem
                    ? Icons.error_outline_rounded
                    : Icons.downloading_rounded,
                color: tone,
                size: 22.w,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.title,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.w),
                    Text(
                      m.line,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        height: 1.35,
                        color: scheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.w),
                    Text(
                      Strings.aiNote.text,
                      style: TextStyle(
                        fontSize: 12.sp,
                        height: 1.35,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (m.progress != null) ...[
                      SizedBox(height: 8.w),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4.w),
                        child: LinearProgressIndicator(
                          value: m.progress,
                          minHeight: 6.w,
                          color: tone,
                          backgroundColor: tone.withValues(alpha: 0.18),
                        ),
                      ),
                    ],
                    if (m.actionLabel != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: Size(48.w, 48.w),
                            foregroundColor: tone,
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: () => unawaited(c.downloadNow()),
                          child: Text(
                            m.actionLabel!,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// The same message, drawn inside the Home card's gradient (white text), so
/// the card keeps its design and the user sees the AI model is missing.
class AiHomeNotice extends StatelessWidget {
  const AiHomeNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final c = _setup();
    if (c == null) return const SizedBox.shrink();
    return Obx(() {
      final m = _message(c);
      if (m == null) return const SizedBox.shrink();
      final white = Colors.white;
      return Padding(
        padding: EdgeInsets.only(top: 10.w),
        child: Container(
          key: const Key('ai.homeNotice'),
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: (m.isProblem ? AppColors.danger : Colors.white).withValues(
              alpha: m.isProblem ? 0.35 : 0.16,
            ),
            borderRadius: BorderRadius.circular(14.w),
            border: Border.all(color: white.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.title,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  color: white,
                ),
              ),
              SizedBox(height: 2.w),
              Text(
                m.line,
                style: TextStyle(
                  fontSize: 12.sp,
                  height: 1.35,
                  color: white.withValues(alpha: 0.92),
                ),
              ),
              if (m.progress != null) ...[
                SizedBox(height: 8.w),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4.w),
                  child: LinearProgressIndicator(
                    value: m.progress,
                    minHeight: 6.w,
                    color: white,
                    backgroundColor: white.withValues(alpha: 0.25),
                  ),
                ),
              ],
              if (m.actionLabel != null)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: Size(48.w, 48.w),
                    foregroundColor: white,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => unawaited(c.downloadNow()),
                  child: Text(
                    m.actionLabel!,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

/// Wraps the app frame: starts the model setup once the user is past the
/// first screens, and shows the one-time message on a phone that cannot take
/// the model.
class AiSetupGate extends StatefulWidget {
  const AiSetupGate({super.key, required this.child});

  final Widget child;

  @override
  State<AiSetupGate> createState() => _AiSetupGateState();
}

class _AiSetupGateState extends State<AiSetupGate> {
  Worker? _watch;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    final c = _setup();
    if (c == null) return;
    _watch = ever(c.needsNotice, (due) {
      if (due) _showNotice(c);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(c.start());
    });
  }

  @override
  void dispose() {
    _watch?.dispose();
    super.dispose();
  }

  Future<void> _showNotice(AiSetupController c) async {
    if (_showing || !mounted) return;
    _showing = true;
    final reason = AiStatusMessage.reason(c.status.value);
    final openSettings = await showConfirmDialog(
      context,
      icon: Icons.cloud_off_rounded,
      color: AppColors.danger,
      title: Strings.aiNoticeTitle.text,
      body: '$reason\n\n${Strings.aiNoticeBody.text}',
      cancelLabel: Strings.aiNoticeConfirm.text,
      confirmLabel: Strings.aiNoticeSettings.text,
    );
    _showing = false;
    // Closing the box by tapping outside is not a confirmation.
    if (openSettings == null) return;
    await c.acknowledgeNotice();
    if (openSettings) unawaited(Get.toNamed(AppRoutes.aiModels));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
