import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/shared/widgets/content_width.dart';

void main() {
  /// Reads the helper's two answers on a screen [width] logical pixels wide.
  Future<({double side, double available})> measure(
    WidgetTester tester,
    double width,
  ) async {
    late double side;
    late double available;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: Size(width, 800)),
        child: Builder(
          builder: (context) {
            side = ContentWidth.sidePadding(context);
            available = ContentWidth.availableWidth(context);
            return const SizedBox();
          },
        ),
      ),
    );
    return (side: side, available: available);
  }

  testWidgets('a phone keeps the normal 20 px gutter', (tester) async {
    final m = await measure(tester, 411);
    expect(m.side, 20);
    expect(m.available, 411 - 40);
  });

  testWidgets('a small phone also keeps 20', (tester) async {
    final m = await measure(tester, 320);
    expect(m.side, 20);
    expect(m.available, 280);
  });

  testWidgets('exactly the maximum width needs no extra', (tester) async {
    final m = await measure(tester, 560);
    expect(m.side, 20);
    expect(m.available, 520);
  });

  testWidgets('a tablet gets the content centred in 560', (tester) async {
    final m = await measure(tester, 820);
    expect(m.side, 20 + 130);
    expect(m.available, 520);
    expect(m.side * 2 + m.available, 820, reason: 'the pieces add up');
  });

  testWidgets('a very wide screen still keeps the 560 column', (tester) async {
    final m = await measure(tester, 1280);
    expect(m.available, 520);
    expect(m.side * 2 + m.available, 1280);
  });

  testWidgets('padding never goes negative on a tiny window', (tester) async {
    final m = await measure(tester, 200);
    expect(m.side, 20);
    expect(m.available, greaterThan(0));
  });
}
