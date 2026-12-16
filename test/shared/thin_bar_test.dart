import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/shared/widgets/hero_card.dart';

void main() {
  testWidgets('the track is full width and the fill can be seen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ScreenUtilInit(
        designSize: Size(800, 600),
        child: MaterialApp(
          home: Center(
            child: SizedBox(
              width: 200,
              // A column that does not stretch its children, as in the cards.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [ThinBar(fraction: 0.25, color: Colors.red)],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fill = find.byWidgetPredicate(
      (w) => w is ColoredBox && w.color == Colors.red,
    );
    expect(tester.getSize(find.byType(ThinBar)).width, 200);
    expect(tester.getSize(fill).width, 50);
    expect(
      tester.getSize(fill).height,
      tester.getSize(find.byType(ThinBar)).height,
    );
    expect(tester.getSize(fill).height, greaterThan(0));
  });
}
