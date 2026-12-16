import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/app_lock/domain/app_lock_service.dart';
import 'package:lifeos/features/app_lock/domain/device_auth.dart';
import 'package:lifeos/features/app_lock/presentation/app_lock_controller.dart';
import 'package:lifeos/features/app_lock/presentation/pin_pad.dart';

import '../support/in_memory_secure_key_store.dart';
import '../support/open_screen.dart';

class _Device implements DeviceAuth {
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<bool> authenticate(String reason) async => true;
}

/// The lock screen and the PIN setup screen at every size, at normal and
/// double text, in both languages, light and dark. An overflow is an
/// exception, so "no exception" means it fits, and the keys stay big enough.
void main() {
  tearDown(Get.reset);

  for (final route in [AppRoutes.lock, AppRoutes.pinSetup]) {
    for (final size in testScreenSizes.entries) {
      for (final scale in [1.0, 2.0]) {
        for (final bengali in [false, true]) {
          for (final dark in [false, true]) {
            final label =
                '$route · ${size.key} · ×$scale · ${bengali ? 'bn' : 'en'}'
                ' · ${dark ? 'dark' : 'light'}';
            testWidgets(label, (tester) async {
              Get.reset();
              final service = AppLockService(store: InMemorySecureKeyStore());
              await service.setPin('1234');
              Get.put<AppLockController>(
                AppLockController(service: service, deviceAuth: _Device()),
              );
              tester.view.physicalSize = size.value;
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              tester.platformDispatcher.localesTestValue = [
                bengali ? const Locale('bn', 'BD') : const Locale('en', 'US'),
              ];
              tester.platformDispatcher.platformBrightnessTestValue = dark
                  ? Brightness.dark
                  : Brightness.light;
              addTearDown(tester.platformDispatcher.clearAllTestValues);

              await tester.pumpWidget(LifeOSApp(initialRoute: route));
              await tester.pumpAndSettle(const Duration(milliseconds: 100));
              expect(tester.takeException(), isNull);
              // Twelve pad cells are tappable keys (ten digits, delete and
              // the blank) and each is at least 48 dp.
              if (route == AppRoutes.lock) {
                final keys = find.descendant(
                  of: find.byType(PinPad),
                  matching: find.byType(InkWell),
                );
                expect(keys, findsNWidgets(11));
                for (var i = 0; i < 11; i++) {
                  await tester.ensureVisible(keys.at(i));
                  expect(
                    tester.getSize(keys.at(i)).shortestSide,
                    greaterThanOrEqualTo(48),
                  );
                }
              }
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }
  }
}
