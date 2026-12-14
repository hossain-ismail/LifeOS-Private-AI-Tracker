import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/layout/scale.dart';
import '../../features/profile/domain/app_language.dart';

/// Letter-spacing makes Bengali letters fall apart (they join into shapes),
/// so tight spacing is used for English only.
double headingSpacing(double emSize) =>
    Get.locale?.languageCode == AppLanguage.bengali.code ? 0 : emSize;

/// The top of a screen: a round back button, a title with a small line under
/// it, and an optional action on the right (a 48 px tap area).
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;

  /// Shown on the right. Give it a tap area of at least 48 px.
  final Widget? trailing;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        if (showBack)
          Semantics(
            button: true,
            label: MaterialLocalizations.of(context).backButtonTooltip,
            excludeSemantics: true,
            child: InkResponse(
              onTap: Get.back,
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
                      Icons.chevron_left,
                      size: 22.w,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        SizedBox(width: showBack ? 4.w : 0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w700,
                    height: 1.2.w,
                    letterSpacing: headingSpacing(-0.4),
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: 1.w),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing ?? SizedBox(width: showBack ? tapSize() : 0),
      ],
    );
  }
}
