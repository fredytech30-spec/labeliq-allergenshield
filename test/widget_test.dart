import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/main.dart';

void main() {
  testWidgets('LabelIqApp boots cleanly with zero exceptions and ErrorWidgets',
      (WidgetTester tester) async {
    await tester.pumpWidget(const LabelIqApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('LabelIQ'), findsOneWidget);

    // Jump straight into Family Demo workspace.
    await tester.tap(find.text('Démo Famille'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);

    // Scroll to and open a real-life scenario verdict sheet.
    final Finder scenarioFinder = find.text('Tokyo Japanese Menu');
    await tester.scrollUntilVisible(
      scenarioFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(scenarioFinder);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('Tempura & Kitsune Udon Set'), findsOneWidget);

    // Dismiss the verdict sheet and verify Family & Settings tabs render cleanly.
    Navigator.of(tester.element(find.text('Tempura & Kitsune Udon Set'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Famille'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);

    await tester.tap(find.text('Réglages & Pro'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
  });
}
