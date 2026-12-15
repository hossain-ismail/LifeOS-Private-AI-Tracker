import 'package:flutter/material.dart';

/// The label style of a [ChoiceChip]: the app's green and bold when chosen,
/// the normal text colour when not. (The default is nearly white on the pale
/// green of a chosen chip and hard to read.)
TextStyle choiceLabelStyle(BuildContext context, {required bool selected}) {
  final scheme = Theme.of(context).colorScheme;
  return TextStyle(
    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    // The green, pulled towards the text colour so it reads clearly on the
    // pale green tint of a chosen chip.
    color: selected
        ? Color.lerp(scheme.primary, scheme.onSurface, 0.4)
        : scheme.onSurface,
  );
}
