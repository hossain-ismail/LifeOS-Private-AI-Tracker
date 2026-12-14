import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/layout/scale.dart';

/// The white rounded box the design puts around every field.
class FieldBox extends StatelessWidget {
  const FieldBox({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: BoxConstraints(minHeight: tapSize()),
      padding: padding ?? EdgeInsets.symmetric(horizontal: 15.w),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: AppColors.fieldBorder(theme.brightness)),
        borderRadius: BorderRadius.circular(14.w),
      ),
      child: child,
    );
  }
}

TextStyle fieldTextStyle(BuildContext context) => TextStyle(
  fontSize: 13.5.sp,
  fontWeight: FontWeight.w600,
  color: Theme.of(context).colorScheme.onSurface,
);

/// The small label above a field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.w),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A line of red help under a field.
class FieldError extends StatelessWidget {
  const FieldError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 6.w),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: TextStyle(fontSize: 12.sp, color: AppColors.danger),
        ),
      ),
    );
  }
}

/// A one-line text box in a [FieldBox], with its label.
class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.onChanged,
    this.controller,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.error,
    this.maxLength,
  });

  final String label;
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final String? error;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        Semantics(
          label: label,
          child: FieldBox(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              keyboardType: keyboardType,
              textCapitalization: textCapitalization,
              textInputAction: TextInputAction.done,
              style: fieldTextStyle(context),
              cursorColor: scheme.primary,
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: fieldTextStyle(context)
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
        if (error != null) FieldError(error!),
      ],
    );
  }
}
