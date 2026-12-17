import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/shared/widgets/option_sheet.dart';

import '../../support/pump_app.dart';

void main() {
  tearDown(Get.reset);

  const options = [
    OptionItem(value: 'dhaka', title: 'Asia/Dhaka', subtitle: 'GMT+6'),
    OptionItem(value: 'kolkata', title: 'Asia/Kolkata', subtitle: 'GMT+5:30'),
    OptionItem(value: 'new_york', title: 'America/New_York', subtitle: 'GMT-5'),
  ];

  /// Opens the sheet and remembers what it returns.
  Future<void> openSheet(
    WidgetTester tester, {
    required void Function(String?) onResult,
    bool searchable = false,
    String? selected,
  }) async {
    await pumpInApp(
      tester,
      Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () async => onResult(
              await showOptionSheet<String>(
                context,
                title: 'Choose time zone',
                options: options,
                selected: selected,
                searchable: searchable,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the title and every option', (tester) async {
    await openSheet(tester, onResult: (_) {});
    expect(find.text('Choose time zone'), findsOneWidget);
    for (final o in options) {
      expect(find.text(o.title), findsOneWidget);
    }
    expect(find.text('GMT+5:30'), findsOneWidget);
  });

  testWidgets('tapping an option returns its value and closes', (tester) async {
    String? result;
    var called = false;
    await openSheet(
      tester,
      onResult: (v) {
        result = v;
        called = true;
      },
    );

    await tester.tap(find.text('Asia/Kolkata'));
    await tester.pumpAndSettle();

    expect(called, isTrue);
    expect(result, 'kolkata');
    expect(find.text('Choose time zone'), findsNothing);
  });

  testWidgets('closing without choosing returns null', (tester) async {
    String? result = 'unchanged';
    await openSheet(tester, onResult: (v) => result = v);

    await tester.tapAt(const Offset(10, 10)); // the dimmed area outside
    await tester.pumpAndSettle();

    expect(result, isNull);
  });

  testWidgets('the current choice is marked', (tester) async {
    await openSheet(tester, onResult: (_) {}, selected: 'kolkata');
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Asia/Kolkata'),
          matching: find.byKey(const Key('option_row')),
        ),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no search box unless asked for', (tester) async {
    await openSheet(tester, onResult: (_) {});
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('search filters the list, ignoring case', (tester) async {
    await openSheet(tester, onResult: (_) {}, searchable: true);

    await tester.enterText(find.byType(TextField), 'KOLK');
    await tester.pump();

    expect(find.text('Asia/Kolkata'), findsOneWidget);
    expect(find.text('Asia/Dhaka'), findsNothing);
    expect(find.text('America/New_York'), findsNothing);
  });

  testWidgets('a space in the search finds an underscore name', (tester) async {
    await openSheet(tester, onResult: (_) {}, searchable: true);

    await tester.enterText(find.byType(TextField), 'new york');
    await tester.pump();

    expect(find.text('America/New_York'), findsOneWidget);
  });

  testWidgets('search also matches the subtitle', (tester) async {
    await openSheet(tester, onResult: (_) {}, searchable: true);

    await tester.enterText(find.byType(TextField), '5:30');
    await tester.pump();

    expect(find.text('Asia/Kolkata'), findsOneWidget);
    expect(find.text('Asia/Dhaka'), findsNothing);
  });

  testWidgets('says so when nothing matches', (tester) async {
    await openSheet(tester, onResult: (_) {}, searchable: true);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();

    expect(find.text('Nothing found'), findsOneWidget);
    expect(find.byKey(const Key('option_row')), findsNothing);
  });

  testWidgets('the search hint and empty message are Bengali in Bengali', (
    tester,
  ) async {
    await pumpInApp(
      tester,
      Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => showOptionSheet<String>(
            context,
            title: 'x',
            options: options,
            searchable: true,
          ),
          child: const Text('open'),
        ),
      ),
      locale: const Locale('bn'),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('খুঁজুন'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('কিছু পাওয়া যায়নি'), findsOneWidget);
  });
}
