import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/app_lock/domain/app_lock_service.dart';
import 'package:lifeos/features/app_lock/domain/device_auth.dart';
import 'package:lifeos/features/app_lock/presentation/app_lock_controller.dart';

import '../../app/splash/fake_startup.dart';
import '../../support/in_memory_secure_key_store.dart';

import 'dart:async';

import 'package:lifeos/app/startup/app_startup.dart';

class FakeDeviceAuth implements DeviceAuth {
  bool available = true;
  bool confirms = true;
  int asked = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return confirms;
  }
}

void main() {
  late InMemorySecureKeyStore store;
  late FakeDeviceAuth device;
  late DateTime now;
  late AppLockController lock;

  Future<void> start(
    WidgetTester tester, {
    required String route,
    String? pin,
  }) async {
    Get.reset();
    // After unlocking the splash runs; it never finishes here.
    Get.put<AppStartup>(FakeStartup(() => Completer<void>().future));
    store = InMemorySecureKeyStore();
    device = FakeDeviceAuth();
    now = DateTime(2026, 12, 16, 10);
    final service = AppLockService(store: store, now: () => now);
    if (pin != null) await service.setPin(pin);
    lock = AppLockController(
      service: service,
      deviceAuth: device,
      now: () => now,
    );
    Get.put<AppLockController>(lock);
    await lock.load();
    await tester.pumpWidget(LifeOSApp(initialRoute: route));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.bySemanticsLabel(d));
      await tester.pump();
    }
    // Not pumpAndSettle: the splash behind an unlock animates for ever.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  tearDown(Get.reset);

  // Every test ends by removing the app, so no animation or timer is left.
  void lockTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  lockTest('the lock screen asks for the PIN', (tester) async {
    await start(tester, route: AppRoutes.lock, pin: '1234');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Enter your PIN to unlock'), findsOneWidget);
    expect(find.text('Forgot PIN?'), findsOneWidget);
  });

  lockTest('a wrong PIN shows the tries left and clears the dots', (
    tester,
  ) async {
    await start(tester, route: AppRoutes.lock, pin: '1234');
    await type(tester, '0000');
    expect(find.text('Wrong PIN. 4 tries left.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  lockTest('five wrong PINs start a wait and the pad stops', (tester) async {
    await start(tester, route: AppRoutes.lock, pin: '1234');
    for (var i = 0; i < 5; i++) {
      await type(tester, '0000');
    }
    expect(find.textContaining('Too many wrong tries'), findsOneWidget);
    expect(find.textContaining('0:30'), findsOneWidget);
    // Even the right PIN is ignored while waiting.
    await type(tester, '1234');
    expect(find.text('Welcome back'), findsOneWidget);
    // Stop the ticking timer.
  });

  lockTest('the delete key removes the last digit', (tester) async {
    await start(tester, route: AppRoutes.lock, pin: '1234');
    await tester.tap(find.bySemanticsLabel('1'));
    await tester.tap(find.bySemanticsLabel('2'));
    await tester.pump();
    expect(find.bySemanticsLabel('2 of 4 digits entered'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Delete last digit'));
    await tester.pump();
    expect(find.bySemanticsLabel('1 of 4 digits entered'), findsOneWidget);
  });

  lockTest('Forgot PIN uses the phone lock, then a new PIN works', (
    tester,
  ) async {
    await start(tester, route: AppRoutes.lock, pin: '1234');
    await tester.tap(find.text('Forgot PIN?'));
    await tester.pumpAndSettle();
    expect(device.asked, 1);
    expect(find.text('Choose a PIN'), findsOneWidget);
    await type(tester, '5678');
    expect(find.text('Enter it again'), findsOneWidget);
    await type(tester, '5678');
    expect(
      (await AppLockService(store: store).verify('5678')).check,
      PinCheck.ok,
    );
    expect(
      (await AppLockService(store: store).verify('1234')).check,
      PinCheck.wrong,
    );
  });

  lockTest('Forgot PIN works even during a wait, and the pad is usable', (
    tester,
  ) async {
    await start(tester, route: AppRoutes.lock, pin: '1234');
    for (var i = 0; i < 5; i++) {
      await type(tester, '0000');
    }
    expect(find.textContaining('Too many wrong tries'), findsOneWidget);
    await tester.tap(find.text('Forgot PIN?'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a PIN'), findsOneWidget);
    await type(tester, '8888');
    expect(find.text('Enter it again'), findsOneWidget);
  });

  lockTest('Forgot PIN changes nothing when the phone does not confirm', (
    tester,
  ) async {
    await start(tester, route: AppRoutes.lock, pin: '1234');
    device.confirms = false;
    await tester.tap(find.text('Forgot PIN?'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a PIN'), findsNothing);
    expect(
      find.text('Could not confirm it is you. Your PIN was not changed.'),
      findsOneWidget,
    );
    expect(
      (await AppLockService(store: store).verify('1234')).check,
      PinCheck.ok,
    );
  });

  lockTest('turning the lock on needs the same PIN twice', (tester) async {
    await start(tester, route: AppRoutes.pinSetup);
    expect(find.text('Choose a PIN'), findsOneWidget);
    await type(tester, '1111');
    await type(tester, '2222');
    expect(
      find.text('The two PINs were different. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Choose a PIN'), findsOneWidget);
    expect(lock.enabled.value, isFalse);
    await type(tester, '1111');
    await type(tester, '1111');
    expect(lock.enabled.value, isTrue);
    expect(
      (await AppLockService(store: store).verify('1111')).check,
      PinCheck.ok,
    );
  });

  lockTest('the lock cannot be turned on without a phone screen lock', (
    tester,
  ) async {
    Get.reset();
    store = InMemorySecureKeyStore();
    device = FakeDeviceAuth()..available = false;
    lock = AppLockController(
      service: AppLockService(store: store),
      deviceAuth: device,
    );
    Get.put<AppLockController>(lock);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.pinSetup));
    await tester.pumpAndSettle();
    expect(find.textContaining('First set a screen lock'), findsOneWidget);
    expect(find.text('Choose a PIN'), findsNothing);
  });

  lockTest('changing the PIN asks for the old one first', (tester) async {
    await start(tester, route: AppRoutes.pinSetup, pin: '1234');
    // Re-open in change mode.
    Get.toNamed<void>(
      AppRoutes.pinSetup,
      arguments: {'mode': 'change'},
      preventDuplicates: false,
    );
    await tester.pumpAndSettle();
    expect(find.text('Enter your current PIN'), findsOneWidget);
    await type(tester, '1234');
    expect(find.text('Choose a PIN'), findsOneWidget);
    await type(tester, '4321');
    await type(tester, '4321');
    expect(
      (await AppLockService(store: store).verify('4321')).check,
      PinCheck.ok,
    );
  });

  lockTest('turning the lock off needs the PIN', (tester) async {
    await start(tester, route: AppRoutes.pinSetup, pin: '1234');
    Get.toNamed<void>(
      AppRoutes.pinSetup,
      arguments: {'mode': 'disable'},
      preventDuplicates: false,
    );
    await tester.pumpAndSettle();
    await type(tester, '0000');
    expect(lock.enabled.value, isTrue);
    await type(tester, '1234');
    expect(lock.enabled.value, isFalse);
    expect(await AppLockService(store: store).isEnabled(), isFalse);
  });

  group('locking again after the app was away', () {
    lockTest('only after 30 seconds, and only when the lock is on', (
      tester,
    ) async {
      await start(tester, route: AppRoutes.pinSetup, pin: '1234');
      expect(lock.shouldLockAfter(const Duration(seconds: 29)), isFalse);
      expect(lock.shouldLockAfter(const Duration(seconds: 30)), isTrue);
      await lock.turnOff();
      expect(lock.shouldLockAfter(const Duration(hours: 5)), isFalse);
    });

    lockTest('coming back after a while shows the lock screen', (tester) async {
      await start(tester, route: AppRoutes.pinSetup, pin: '1234');
      lock.didChangeAppLifecycleState(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2));
      lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      await type(tester, '1234');
      expect(find.text('Welcome back'), findsNothing);
    });

    lockTest('asking to lock twice shows only one lock screen', (tester) async {
      await start(tester, route: AppRoutes.pinSetup, pin: '1234');
      lock.lockNow();
      await tester.pumpAndSettle();
      lock.lockNow();
      await tester.pumpAndSettle();
      await type(tester, '1234');
      expect(find.text('Welcome back'), findsNothing);
    });

    lockTest('a short trip away does not lock', (tester) async {
      await start(tester, route: AppRoutes.pinSetup, pin: '1234');
      lock.didChangeAppLifecycleState(AppLifecycleState.paused);
      now = now.add(const Duration(seconds: 5));
      lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsNothing);
    });

    lockTest('"inactive" (a permission dialog) never locks', (tester) async {
      await start(tester, route: AppRoutes.pinSetup, pin: '1234');
      lock.didChangeAppLifecycleState(AppLifecycleState.inactive);
      now = now.add(const Duration(minutes: 5));
      lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsNothing);
    });
  });
}
