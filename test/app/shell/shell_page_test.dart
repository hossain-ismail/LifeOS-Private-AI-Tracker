import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/shell/placeholder_tab.dart';

void main() {
  tearDown(Get.reset);

  Finder tabLabel(String label) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
  );

  testWidgets('shows the four tabs and the centre AI button', (tester) async {
    await tester.pumpWidget(const LifeOSApp());

    for (final label in ['Home', 'Money', 'Time', 'Health', 'AI assistant']) {
      expect(tabLabel(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('opens on Home and switches tab when tapped', (tester) async {
    await tester.pumpWidget(const LifeOSApp());

    // The Home placeholder is the visible one.
    expect(find.widgetWithText(PlaceholderTab, 'Home'), findsOneWidget);

    await tester.tap(tabLabel('Money'));
    await tester.pump();

    final stack = tester.widget<IndexedStack>(find.byType(IndexedStack));
    expect(stack.index, 1);
  });

  testWidgets('keeps every tab alive when switching', (tester) async {
    await tester.pumpWidget(const LifeOSApp());

    expect(find.byType(PlaceholderTab, skipOffstage: false), findsNWidgets(4));
    await tester.tap(tabLabel('Health'));
    await tester.pump();
    expect(find.byType(PlaceholderTab, skipOffstage: false), findsNWidgets(4));
  });

  testWidgets('AI button tells the user it is coming', (tester) async {
    await tester.pumpWidget(const LifeOSApp());

    await tester.tap(tabLabel('AI assistant'));
    await tester.pump();

    // Only the snackbar has a Text with this title (the button is a Semantics
    // label, not a Text), so this fails if the snackbar does not appear.
    expect(find.text('AI assistant'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
