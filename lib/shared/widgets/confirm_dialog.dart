import 'package:flutter/material.dart';

import '../../core/layout/scale.dart';
import 'soft_card.dart';

/// A question with two answers, in the app's own look: a round icon on a faint
/// tint, a title, a short line, and two full-width buttons. Returns true for
/// [confirmLabel], false for [cancelLabel], null when closed by tapping
/// outside or pressing back.
///
/// The safe answer ([cancelLabel]) is the filled button, so a quick tap never
/// does the thing the user may not want.
Future<bool?> showConfirmDialog(
  BuildContext context, {
  required IconData icon,
  required Color color,
  required String title,
  required String body,
  required String cancelLabel,
  required String confirmLabel,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialog) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 24.w),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 400.w),
        child: _ConfirmCard(
          icon: icon,
          color: color,
          title: title,
          body: body,
          cancelLabel: cancelLabel,
          confirmLabel: confirmLabel,
        ),
      ),
    ),
  );
}

class _ConfirmCard extends StatelessWidget {
  const _ConfirmCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String cancelLabel;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = Size(double.infinity, 50.w);
    return SoftCard(
      padding: EdgeInsets.fromLTRB(22.w, 26.w, 22.w, 20.w),
      // Long text or large letters scroll instead of overflowing.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ExcludeSemantics(
                child: Container(
                  width: 64.w,
                  height: 64.w,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 30.w, color: color),
                ),
              ),
            ),
            SizedBox(height: 18.w),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: scheme.onSurface,
                ),
              ),
            ),
            SizedBox(height: 8.w),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5.sp,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 22.w),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: size),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(cancelLabel),
            ),
            SizedBox(height: 10.w),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: size,
                foregroundColor: color,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                confirmLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
