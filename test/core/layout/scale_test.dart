import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/layout/scale.dart';
import 'package:lifeos/core/layout/window_size.dart';

/// Shows a box that is `100.w` wide and a text `20.sp` big, at a window size.
Future<void> show(WidgetTester tester, Size size, {Widget? below}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => AdaptiveScale(child: child!),
      home: Scaffold(
        body: Builder(
          builder: (context) => Column(
            children: [
              SizedBox(key: const Key('box'), width: 100.w, height: 10.w),
              Text(
                'x',
                key: const Key('text'),
                style: TextStyle(fontSize: 20.sp),
              ),
              Text(context.windowSize.name, key: const Key('class')),
            ],
          ),
        ),
      ),
    ),
  );
}

double boxWidth(WidgetTester t) =>
    t.getSize(find.byKey(const Key('box'))).width;
double fontSize(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('text'))).style!.fontSize!;

/// A page that never looks at the screen size itself and is never rebuilt by
/// its parent (it is `const`), like most real pages.
class _PlainPage extends StatelessWidget {
  const _PlainPage();

  @override
  Widget build(BuildContext context) =>
      SizedBox(key: const Key('plain'), width: 100.w, height: 10);
}

void main() {
  group('WindowSize.fromWidth', () {
    test(
      'goes by width: 599 compact, 600 medium, 839 medium, 840 expanded',
      () {
        expect(WindowSize.fromWidth(320), WindowSize.compact);
        expect(WindowSize.fromWidth(599.9), WindowSize.compact);
        expect(WindowSize.fromWidth(600), WindowSize.medium);
        expect(WindowSize.fromWidth(839.9), WindowSize.medium);
        expect(WindowSize.fromWidth(840), WindowSize.expanded);
        expect(WindowSize.fromWidth(1280), WindowSize.expanded);
      },
    );
  });

  group('on a phone, sizes follow the width', () {
    testWidgets('the design phone (411) keeps its sizes', (tester) async {
      await show(tester, const Size(411, 914));
      expect(boxWidth(tester), closeTo(100, 0.01));
      expect(fontSize(tester), closeTo(20, 0.01));
    });

    testWidgets('a small phone (320) gets smaller sizes', (tester) async {
      await show(tester, const Size(320, 568));
      expect(boxWidth(tester), closeTo(100 * 320 / 411, 0.01));
      expect(fontSize(tester), closeTo(20 * 320 / 411, 0.01));
    });

    testWidgets('a big phone (480) gets bigger sizes', (tester) async {
      await show(tester, const Size(480, 1000));
      expect(boxWidth(tester), closeTo(100 * 480 / 411, 0.01));
    });

    testWidgets('height does not change the scale (tall vs short phone)', (
      tester,
    ) async {
      await show(tester, const Size(360, 640));
      final short = boxWidth(tester);
      await show(tester, const Size(360, 1000));
      expect(boxWidth(tester), closeTo(short, 0.01));
    });
  });

  group('on wide screens nothing scales', () {
    for (final size in const [
      Size(600, 960),
      Size(820, 1180),
      Size(914, 411),
      Size(1280, 800),
    ]) {
      testWidgets('$size', (tester) async {
        await show(tester, size);
        expect(boxWidth(tester), closeTo(100, 0.01));
        expect(fontSize(tester), closeTo(20, 0.01));
      });
    }
  });

  testWidgets('turning the phone sideways updates sizes already on screen', (
    tester,
  ) async {
    await show(tester, const Size(360, 640));
    expect(boxWidth(tester), closeTo(100 * 360 / 411, 0.01));
    expect(find.text('compact'), findsOneWidget);

    tester.view.physicalSize = const Size(640, 360);
    await tester.pump();
    expect(boxWidth(tester), closeTo(100, 0.01), reason: 'no scaling now');
    expect(find.text('medium'), findsOneWidget);

    tester.view.physicalSize = const Size(360, 640);
    await tester.pump();
    expect(boxWidth(tester), closeTo(100 * 360 / 411, 0.01));
  });

  testWidgets(
    'without AdaptiveScale (a bare widget test) sizes are unchanged',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(key: const Key('box'), width: 100.w),
          ),
        ),
      );
      expect(boxWidth(tester), 100);
    },
  );

  testWidgets('a page of unchanged widgets also follows a rotation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => AdaptiveScale(child: child!),
        home: const Scaffold(body: _PlainPage()),
      ),
    );
    double plain() => tester.getSize(find.byKey(const Key('plain'))).width;
    expect(plain(), closeTo(100 * 360 / 411, 0.01));

    tester.view.physicalSize = const Size(320, 568);
    await tester.pump();
    expect(plain(), closeTo(100 * 320 / 411, 0.01));

    tester.view.physicalSize = const Size(900, 400);
    await tester.pump();
    expect(plain(), closeTo(100, 0.01));
  });
}
