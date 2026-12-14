import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/startup/app_startup.dart';
import 'package:lifeos/features/profile/data/timezone_service_impl.dart';
import 'package:lifeos/features/profile/domain/profile_use_cases.dart';
import 'package:lifeos/features/profile/domain/timezone_service.dart';

import '../features/profile/fakes.dart';
import '../app/splash/fake_startup.dart';

/// Phone and tablet sizes every screen is tested at, in logical pixels.
const Map<String, Size> testScreenSizes = {
  'small phone 320x568': Size(320, 568),
  'phone 360x640': Size(360, 640),
  'large phone 411x914': Size(411, 914),
  '7-inch tablet 600x960': Size(600, 960),
  '10-inch tablet 820x1180': Size(820, 1180),
  'phone sideways 914x411': Size(914, 411),
  'tablet sideways 1280x800': Size(1280, 800),
};

/// Opens the real app at [route] on a screen of [size], with the profile
/// objects the screens need backed by an in-memory repository. Returns that
/// repository so a test can look at what was saved.
Future<FakeProfileRepository> openScreen(
  WidgetTester tester,
  String route, {
  Size size = const Size(411, 914),
  double textScale = 1,
  Locale phoneLocale = const Locale('en', 'US'),
  Brightness brightness = Brightness.light,
  FakeProfileRepository? repository,
  AppStartup? startup,
}) async {
  const pixelRatio = 2.625;
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  tester.platformDispatcher.localeTestValue = phoneLocale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final repo = repository ?? FakeProfileRepository();
  final timezones = TimezoneServiceImpl();
  Get.put<TimezoneService>(timezones);
  Get.put<GetUserProfile>(GetUserProfile(repo));
  Get.put<WatchUserProfile>(WatchUserProfile(repo));
  Get.put<SaveUserProfile>(SaveUserProfile(repo, timezones));
  Get.put<AppStartup>(startup ?? FakeStartup(() async {}));

  await tester.pumpWidget(LifeOSApp(initialRoute: route));
  await tester.pump();
  return repo;
}
