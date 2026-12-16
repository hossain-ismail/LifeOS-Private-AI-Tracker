import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/translations/strings.dart';
import '../../../core/layout/scale.dart';
import '../../../shared/widgets/lifeos_logo.dart';
import '../../../shared/widgets/page_header.dart';
import 'app_lock_controller.dart';
import 'pin_flow.dart';

/// S03: the lock screen. Dark, as in the design: the logo, "Welcome back" and
/// the PIN pad. Shown when the app opens, and again after the app has been
/// out of sight for a while.
class LockPage extends StatelessWidget {
  const LockPage({super.key});

  Future<void> _finish(String? newPin) async {
    final c = Get.find<AppLockController>();
    // A new PIN here means the phone's own lock confirmed the owner.
    if (newPin != null) await c.setPin(newPin);
    final args = Get.arguments;
    final resume = args is Map && args['resume'] == true;
    if (resume) {
      Get.back<void>();
    } else {
      await Get.offAllNamed<void>(AppRoutes.splash);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The design's lock screen is always dark.
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          // The back button must not get past the lock.
          return PopScope(
            canPop: false,
            child: Scaffold(
              backgroundColor: scheme.surface,
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.w,
                      vertical: 16.w,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LifeOsLogo(size: 40.w, decorative: true),
                            SizedBox(width: 10.w),
                            Text(
                              'LifeOS',
                              style: TextStyle(
                                fontSize: 19.sp,
                                fontWeight: FontWeight.w800,
                                letterSpacing: headingSpacing(-0.3),
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 22.w),
                        Semantics(
                          header: true,
                          child: Text(
                            Strings.lockWelcome.text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: headingSpacing(-0.5),
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        SizedBox(height: 8.w),
                        PinFlow(
                          steps: const [PinStep.current],
                          allowForgot: true,
                          onDone: _finish,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
