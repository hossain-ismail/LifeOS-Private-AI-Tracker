import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/theme/app_theme.dart';
import 'package:lifeos/shared/widgets/choice_style.dart';

void main() {
  /// How much lighter one colour is than another (WCAG contrast ratio).
  double contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  for (final brightness in Brightness.values) {
    testWidgets('a chosen chip is readable in $brightness', (tester) async {
      late TextStyle chosen;
      late TextStyle other;
      late ColorScheme scheme;
      await tester.pumpWidget(
        MaterialApp(
          theme: brightness == Brightness.light
              ? AppTheme.light
              : AppTheme.dark,
          home: Builder(
            builder: (context) {
              scheme = Theme.of(context).colorScheme;
              chosen = choiceLabelStyle(context, selected: true);
              other = choiceLabelStyle(context, selected: false);
              return const SizedBox();
            },
          ),
        ),
      );
      // On the pale tint a chosen chip is drawn with (primary at 15%).
      final tint = Color.alphaBlend(
        scheme.primary.withValues(alpha: 0.15),
        scheme.surface,
      );
      expect(contrast(chosen.color!, tint), greaterThanOrEqualTo(4.5));
      expect(contrast(other.color!, scheme.surface), greaterThanOrEqualTo(4.5));
      expect(chosen.fontWeight, FontWeight.w700);
      expect(other.fontWeight, FontWeight.w500);
    });
  }
}
