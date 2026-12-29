import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/main.dart';
import 'package:labeliq/screens/scanner_screen.dart';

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

    await tester.tap(find.text('Garde-manger'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);

    await tester.tap(find.text('Réglages & Pro'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
  });

  testWidgets(
      'LabelIqScope drives live 4-language l10n cycling and Obsidian Dark ThemeExtension across screens',
      (WidgetTester tester) async {
    final LabelIqController controller = LabelIqController(showOnboarding: false);
    addTearDown(controller.dispose);

    await tester.pumpWidget(LabelIqApp(controller: controller));
    await tester.pumpAndSettle();

    // Verify light palette initially via context.liq inside ScannerScreen
    BuildContext scannerCtx = tester.element(find.byType(ScannerScreen));
    expect(scannerCtx.liq.brightness, Brightness.light);
    expect(scannerCtx.liq.canvas, LabelIqPalette.light.canvas);
    expect(find.text('FR'), findsOneWidget);

    // Cycle FR -> EN -> ES -> DE using AppBar locale button
    await tester.tap(find.text('FR'));
    await tester.pumpAndSettle();
    expect(controller.locale, AppLocale.en);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(controller.locale, AppLocale.es);
    expect(find.text('ES'), findsOneWidget);
    expect(find.text('Familia'), findsOneWidget);

    await tester.tap(find.text('ES'));
    await tester.pumpAndSettle();
    expect(controller.locale, AppLocale.de);
    expect(find.text('DE'), findsOneWidget);
    expect(find.text('Familie'), findsOneWidget);

    // Switch to Settings & Pro tab and toggle Obsidian Dark mode
    await tester.tap(find.text(AppL10n.de.navSettings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppL10n.de.darkModeLabel));
    await tester.pumpAndSettle();

    expect(controller.isDarkMode, isTrue);
    final BuildContext activeCtx = tester.element(find.byType(Scaffold));
    expect(activeCtx.liq.brightness, Brightness.dark);
    expect(activeCtx.liq.canvas, LabelIqPalette.dark.canvas);
    scannerCtx = tester.element(
      find.byType(ScannerScreen, skipOffstage: false),
    );
    expect(scannerCtx.liq.brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
  });
}
