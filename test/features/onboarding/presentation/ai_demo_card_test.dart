import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/features/onboarding/presentation/ai_demo_card.dart';

import '../../../support/pump_app.dart';

void main() {
  tearDown(Get.reset);

  const typing = AiDemoCard.typingMs;
  const thinkingEnd = typing + AiDemoCard.thinkingMs;
  const cardEnd = thinkingEnd + AiDemoCard.cardInMs;
  const cycle = AiDemoCard.cycleMs;

  /// The message pill's text without the blinking bar at its end.
  String typedText(WidgetTester tester) {
    final pill = tester
        .widgetList<Text>(find.byType(Text))
        .where((t) => t.textSpan != null)
        .map((t) => t.textSpan!.toPlainText())
        .single;
    expect(pill, endsWith('|'));
    return pill.substring(0, pill.length - 1);
  }

  /// The three small dots shown while the AI "thinks" (8 x 8, round).
  Finder thinkingDots() => find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.constraints == const BoxConstraints.tightFor(width: 8, height: 8),
  );

  bool resultShown(String title) => find.text(title).evaluate().isNotEmpty;

  /// Starts the example and moves time to [ms] after its start, in small steps
  /// so every frame is drawn, as on a phone.
  Future<void> openAt(
    WidgetTester tester,
    int ms, {
    Locale locale = const Locale('en'),
    Size? size,
    double textScale = 1,
  }) async {
    if (size != null) {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
    }
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpInApp(
      tester,
      const Padding(padding: EdgeInsets.all(20), child: AiDemoCard()),
      locale: locale,
    );
    await advance(tester, ms);
  }

  group('one example, step by step', () {
    testWidgets('it begins with nothing typed yet', (tester) async {
      await openAt(tester, 0);
      expect(typedText(tester), '');
      expect(resultShown('Expense'), isFalse);
    });

    testWidgets('the message is typed a little at a time', (tester) async {
      const full = 'Spent 250 on lunch';
      await openAt(tester, typing ~/ 2);

      final partway = typedText(tester);
      expect(partway, isNotEmpty);
      expect(partway.length, lessThan(full.length));
      expect(full, startsWith(partway), reason: 'it is the start of the text');

      await advance(tester, typing ~/ 2 + 20);
      expect(typedText(tester), full);
    });

    testWidgets('then three dots, and no card yet', (tester) async {
      await openAt(tester, typing + 200);

      expect(typedText(tester), 'Spent 250 on lunch');
      expect(resultShown('Expense'), isFalse);
      expect(thinkingDots(), findsNWidgets(3));
    });

    testWidgets('the dots are only there while it "thinks"', (tester) async {
      await openAt(tester, 200);
      expect(thinkingDots(), findsNothing, reason: 'still typing');

      await advance(tester, cardEnd);
      expect(thinkingDots(), findsNothing, reason: 'the card has arrived');
    });

    testWidgets('then the card comes in with what the AI understood', (
      tester,
    ) async {
      await openAt(tester, cardEnd + 100);

      expect(resultShown('Expense'), isTrue);
      expect(find.text('৳250 · Food · Today'), findsOneWidget);
    });

    testWidgets('and stays for a while', (tester) async {
      await openAt(tester, cardEnd + 1500);
      expect(resultShown('Expense'), isTrue);
      expect(typedText(tester), 'Spent 250 on lunch');
    });

    testWidgets('the "Example" tag is always there', (tester) async {
      for (final ms in [0, 800, typing + 200, cardEnd + 500]) {
        await openAt(tester, ms);
        expect(find.text('Example'), findsOneWidget, reason: 'at $ms ms');
      }
    });
  });

  group('the loop', () {
    testWidgets('moves on to Blood pressure, then Learning, then Money', (
      tester,
    ) async {
      await openAt(tester, 0);

      Future<void> expectExample(String input, String title) async {
        // Wait until this example's card is showing.
        await advance(tester, cardEnd + 200);
        expect(typedText(tester), input);
        expect(resultShown(title), isTrue, reason: title);
        // Then let it finish and the next one start.
        await advance(tester, cycle - (cardEnd + 200) + 10);
      }

      await expectExample('Spent 250 on lunch', 'Expense');
      await expectExample('BP 120/80', 'Blood pressure');
      await expectExample('Kotlin 2 hours', 'Learning');
      await expectExample('Spent 250 on lunch', 'Expense'); // round again
    });

    testWidgets('each example fades out before the next begins', (
      tester,
    ) async {
      await openAt(tester, cycle - 100);
      final opacity = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .map((o) => o.opacity)
          .reduce((a, b) => a < b ? a : b);
      expect(opacity, lessThan(1));
    });
  });

  group('Bengali', () {
    testWidgets('the example is in Bengali', (tester) async {
      await openAt(tester, cardEnd + 100, locale: const Locale('bn'));

      expect(typedText(tester), 'দুপুরে ২৫০ টাকা খরচ');
      expect(find.text('খরচ'), findsOneWidget);
      expect(find.text('৳২৫০ · খাবার · আজ'), findsOneWidget);
      expect(find.text('উদাহরণ'), findsOneWidget);
    });

    testWidgets('typing never cuts a joined letter in half', (tester) async {
      // Health in Bengali has joined letters (রক্তচাপ).
      await openAt(tester, 0, locale: const Locale('bn'));
      await advance(tester, cycle); // move to the second example
      const full = 'রক্তচাপ ১২০/৮০';

      for (var i = 0; i < 14; i++) {
        await advance(tester, 100);
        final visible = typedText(tester);
        final whole = full.characters
            .take(visible.characters.length)
            .toString();
        expect(visible, whole, reason: 'a half letter appeared: "$visible"');
      }
    });
  });

  group('less motion', () {
    testWidgets('shows one finished example and then stays still', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await openAt(tester, 0);
      expect(typedText(tester), 'Spent 250 on lunch');
      expect(resultShown('Expense'), isTrue);

      await advance(tester, 20000);
      expect(typedText(tester), 'Spent 250 on lunch');
      expect(resultShown('Expense'), isTrue);
      expect(find.text('Blood pressure'), findsNothing);
    });
  });

  group('screen readers', () {
    testWidgets('it is described once, not read out piece by piece', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openAt(tester, cardEnd + 100);

      expect(
        find.bySemanticsLabel(
          'Example of how the AI turns a message into a record',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Expense'), findsNothing);
      handle.dispose();
    });
  });

  group('fit', () {
    for (final locale in [const Locale('en'), const Locale('bn')]) {
      testWidgets(
        'a small phone with large text, every phase (${locale.languageCode})',
        (tester) async {
          await openAt(
            tester,
            0,
            locale: locale,
            size: const Size(320, 568),
            textScale: 1.6,
          );
          for (var i = 0; i < 3; i++) {
            for (final ms in [300, 900, 1700, 1900, 2500, 3500, 4600, 5200]) {
              await advance(tester, ms);
              expect(
                tester.takeException(),
                isNull,
                reason: 'phase near $ms ms',
              );
            }
          }
        },
      );
    }
  });
}

/// Moves time forward by [ms], in 50 ms steps, drawing every frame.
Future<void> advance(WidgetTester tester, int ms) async {
  var left = ms;
  while (left > 0) {
    final step = left < 50 ? left : 50;
    await tester.pump(Duration(milliseconds: step));
    left -= step;
  }
}
