import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/translations/strings.dart';
import '../../../shared/widgets/content_width.dart';
import '../../../shared/widgets/lifeos_logo.dart';
import '../../profile/domain/app_language.dart';
import 'ai_demo_card.dart';
import '../../../core/layout/scale.dart';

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
                        LifeOsLogo(size: 36.w, decorative: true),
                        SizedBox(width: 10.w),
                        Semantics(
                          header: true,
                          child: Text(
                            'LifeOS',
                            style: TextStyle(
                              fontSize: 19.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: _spacing(-0.38),
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 23.w),
                    const AiDemoCard(),
                    SizedBox(height: 17.w),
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
                          fontSize: 31.sp,
                          height: 1.16.w,
                          fontWeight: FontWeight.w800,
                          letterSpacing: _spacing(-0.93),
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    SizedBox(height: 17.w),
                    Text(
                      Strings.welcomeSubtitle.text,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        height: 1.6.w,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(height: 24.w),
                    FilledButton(
                      onPressed: () =>
                          Get.toNamed<void>(AppRoutes.profileSetup),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.w),
                        ),
                        textStyle: TextStyle(
                          fontSize: 15.sp,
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
