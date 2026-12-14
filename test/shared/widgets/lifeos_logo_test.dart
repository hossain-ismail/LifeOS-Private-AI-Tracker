import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/app/theme/app_colors.dart';
import 'package:lifeos/shared/widgets/lifeos_logo.dart';

void main() {
  // These tests draw the logo without the whole app, so register the text
  // the way the app does.
  setUp(() {
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en');
  });
  tearDown(Get.reset);

  test('the logo asset is declared in pubspec and loads', () async {
    final data = await rootBundle.load(LifeOsLogo.assetPath);
    expect(data.lengthInBytes, greaterThan(1000));
  });

  testWidgets('draws at the requested size', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(),
          child: Center(child: LifeOsLogo(size: 80)),
        ),
      ),
    );

    final box = tester.getSize(find.byType(LifeOsLogo));
    expect(box, const Size(80, 80));
  });

  testWidgets('has a screen-reader label by default', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(),
          child: Center(child: LifeOsLogo()),
        ),
      ),
    );

    expect(find.bySemanticsLabel('LifeOS logo'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the screen-reader label is Bengali in a Bengali app', (
    tester,
  ) async {
    Get.locale = const Locale('bn');
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(),
          child: Center(child: LifeOsLogo()),
        ),
      ),
    );

    expect(find.bySemanticsLabel('LifeOS লোগো'), findsOneWidget);
    expect(find.bySemanticsLabel('LifeOS logo'), findsNothing);
    handle.dispose();
  });

  testWidgets('decorative logo is hidden from screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(),
          child: Center(child: LifeOsLogo(decorative: true)),
        ),
      ),
    );

    expect(find.bySemanticsLabel('LifeOS logo'), findsNothing);
    handle.dispose();
  });

  test('Inter and Hind Siliguri fonts are really bundled', () async {
    final manifest = await rootBundle.loadString('FontManifest.json');
    expect(manifest, contains('"family":"Inter"'));
    expect(manifest, contains('"family":"HindSiliguri"'));
  });

  test('module colours match the logo', () {
    expect(AppColors.money, const Color(0xFFB7791F));
    expect(AppColors.time, const Color(0xFF4F5BD5));
    expect(AppColors.health, const Color(0xFFD6455B));
    expect(AppColors.ai, const Color(0xFF6D5DF6));
  });
}
