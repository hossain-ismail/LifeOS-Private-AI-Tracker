import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/lifeos_logo.dart';
import '../../profile/domain/app_language.dart';
import 'ai_demo_card.dart';

/// S01. The first screen a new user sees. One screen (the design's single
/// welcome), with a short example of what the AI will do.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  /// Letter-spacing falls apart Bengali letters, so tight spacing is for
  /// English only.
  static double _spacing(double value) =>
      Get.locale?.languageCode == AppLanguage.bengali.code ? 0 : value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The title is three lines; the last one is highlighted in the AI colour.
    final lines = Strings.welcomeTitle.text.split('\n');
    final lead = lines.take(lines.length - 1).join('\n');
    final accent = lines.last;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  ContentWidth.sidePadding(context),
                  24,
                  ContentWidth.sidePadding(context),
                  18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        // "LifeOS" next to it names the app, so the logo is
                        // only decoration for a screen reader.
                        const LifeOsLogo(size: 36, decorative: true),
                        const SizedBox(width: 10),
                        Semantics(
                          header: true,
                          child: Text(
                            'LifeOS',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: _spacing(-0.38),
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 23),
                    const AiDemoCard(),
                    const SizedBox(height: 17),
                    Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '$lead\n'),
                            TextSpan(
                              text: accent,
                              style: const TextStyle(color: AppColors.ai),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 31,
                          height: 1.16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: _spacing(-0.93),
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      Strings.welcomeSubtitle.text,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.6,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () =>
                          Get.toNamed<void>(AppRoutes.profileSetup),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: _spacing(-0.15),
                        ),
                      ),
                      child: Text(Strings.getStarted.text),
                    ),
                    // The design also has "Restore from backup" here. It comes
                    // with the backup feature (F19) and is left out until then.
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
