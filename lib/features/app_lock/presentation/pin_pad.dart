import 'package:flutter/material.dart';

import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/format/current_language.dart';
import '../../../shared/format/number_text.dart';
import '../domain/app_lock_service.dart';

/// The four dots and the number pad of the design's lock screen. It only
/// reports the digits; the screen around it decides what they mean.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.entered,
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
    this.error = false,
  });

  /// How many digits are typed so far (0 to 4).
  final int entered;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  /// False while waiting (after too many wrong tries).
  final bool enabled;

  /// Draws the dots in red (a wrong PIN).
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // A soft circle behind each key, lighter than the dark background.
    final keyColor = scheme.onSurface.withValues(alpha: dark ? 0.09 : 0.06);
    final filled = error ? scheme.error : scheme.primary;
    final language = currentLanguage();
    // Keys shrink on a small phone so the whole pad always fits.
    final height = MediaQuery.sizeOf(context).height;
    final key = tapSize(height < 640 ? 56 : 72);

    Widget digit(String d) => _Key(
      size: key,
      color: keyColor,
      label: NumberText.digits(d, language),
      semantics: NumberText.digits(d, language),
      onTap: enabled && entered < AppLockService.pinLength
          ? () => onDigit(d)
          : null,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: Strings.lockDigits.withParams({
            'count': NumberText.digits('$entered', language),
          }),
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < AppLockService.pinLength; i++)
                Container(
                  width: 14.w,
                  height: 14.w,
                  margin: EdgeInsets.symmetric(horizontal: 9.w),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < entered ? filled : Colors.transparent,
                    border: Border.all(
                      color: i < entered ? filled : scheme.onSurfaceVariant,
                      width: 1.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 26.w),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Padding(
            padding: EdgeInsets.only(bottom: 12.w),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final d in row)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: digit(d),
                  ),
              ],
            ),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: SizedBox(width: key, height: key),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: digit('0'),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: _Key(
                size: key,
                color: keyColor,
                icon: Icons.backspace_outlined,
                semantics: Strings.lockDelete.text,
                onTap: enabled && entered > 0 ? onDelete : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.size,
    required this.color,
    required this.semantics,
    required this.onTap,
    this.label,
    this.icon,
  });

  final double size;
  final Color color;
  final String semantics;
  final String? label;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semantics,
      excludeSemantics: true,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: label != null
                  ? Text(
                      label!,
                      style: TextStyle(
                        fontSize: 24.sp,
                        fontWeight: FontWeight.w600,
                        color: onTap == null
                            ? scheme.onSurface.withValues(alpha: 0.4)
                            : scheme.onSurface,
                      ),
                    )
                  : Icon(
                      icon,
                      size: 22.w,
                      color: onTap == null
                          ? scheme.onSurface.withValues(alpha: 0.4)
                          : scheme.onSurface,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
