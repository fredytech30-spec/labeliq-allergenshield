import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/main.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/screens/pantry_screen.dart';
import 'package:labeliq/screens/verdict_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Safe Pantry UX & dynamic re-evaluation', () {
    final List<String> clipboardCopies = <String>[];

    setUp(() {
      clipboardCopies.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            final Map<Object?, Object?> args =
                call.arguments as Map<Object?, Object?>;
            clipboardCopies.add(args['text'] as String);
          }
          return null;
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets(
        'renders minimalist CustomPaint empty state with actionable Scanner CTA',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 2,
        locale: AppLocale.en,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.byType(PantryScreen), findsOneWidget);
      expect(find.byType(PantryEmptyIllustration), findsOneWidget);
      expect(find.text(AppL10n.en.pantryEmptyTitle), findsOneWidget);

      final CustomPaint illustrationPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(PantryEmptyIllustration),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(illustrationPaint.painter, isA<PantryEmptyShelfPainter>());

      // Tap actionable CTA in empty state to jump back to Scanner tab (index 0).
      final Finder scannerCta = find.descendant(
        of: find.byType(PantryScreen),
        matching: find.text(AppL10n.en.navScanner),
      );
      await tester.tap(scannerCta);
      await tester.pumpAndSettle();
      expect(controller.tabIndex, 0);
    });

    testWidgets(
        'saves SAFE scan from VerdictSheet, shares to clipboard, and dynamically flags profile changes',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 0,
        locale: AppLocale.en,
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_alex',
            name: 'Alex',
            relation: 'Self',
            allergens: <String>['peanut'],
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      // Run a SAFE scan containing egg (Alex is only allergic to peanut).
      final ScanResult safeScan = controller.runScan(
        id: 'pantry_waffles',
        productName: 'Oat & Egg Waffles',
        brand: 'Nordic Bake',
        rawText: 'Ingredients: Oat flour, free-range egg, cane sugar.',
        ocrConfidence: 0.96,
      );
      expect(safeScan.overallVerdict, VerdictLevel.safe);

      // Open VerdictSheet for the SAFE scan and save to Safe Pantry.
      final BuildContext shellContext = tester.element(find.byType(Scaffold));
      showVerdictSheet(shellContext, safeScan);
      await tester.pumpAndSettle();

      final Finder saveFinder = find.text(AppL10n.en.pantrySaveCta);
      await tester.ensureVisible(saveFinder);
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      expect(controller.isInPantry('pantry_waffles'), isTrue);
      expect(
        find.text(
          '${AppL10n.en.pantrySavedBadge} · ${AppL10n.en.pantryRemoveCta}',
        ),
        findsOneWidget,
      );

      // Dismiss sheet and switch to Safe Pantry tab.
      Navigator.of(tester.element(find.text('Oat & Egg Waffles'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppL10n.en.navPantry));
      await tester.pumpAndSettle();

      expect(find.text('Oat & Egg Waffles'), findsOneWidget);
      expect(find.text('1 / 1'), findsOneWidget);
      final Text countText = tester.widget<Text>(find.text('1 / 1'));
      expect(
        countText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      // Verify >= 48dp touch target on remove IconButton.
      final Size removeSize = tester.getSize(
        find.byTooltip(AppL10n.en.pantryRemoveCta),
      );
      expect(removeSize.width, greaterThanOrEqualTo(48));
      expect(removeSize.height, greaterThanOrEqualTo(48));

      // Share Safe List to clipboard.
      await tester.tap(find.text('${AppL10n.en.pantryShareCta} (1)'));
      await tester.pumpAndSettle();
      expect(clipboardCopies, hasLength(1));
      expect(clipboardCopies.single, contains('Oat & Egg Waffles (Nordic Bake)'));
      expect(find.text(AppL10n.en.pantryShareCopied), findsOneWidget);

      // Add a household member allergic to egg -> Pantry re-evaluates dynamically!
      controller.addProfile(
        const HealthProfile(
          id: 'p_leo',
          name: 'Léo',
          relation: 'Son',
          allergens: <String>['egg'],
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.pantryAlertCount, 1);
      expect(find.text('0 / 1'), findsOneWidget);
      expect(find.text(AppL10n.en.pantryAlertSummary(1)), findsOneWidget);
      expect(
        find.text('${AppL10n.en.pantryReevaluatedBadge} · SAFE → DANGER'),
        findsOneWidget,
      );
      // BottomNavigationBar badge shows 1
      expect(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      // Tapping the re-evaluated card opens live DANGER verdict sheet.
      await tester.tap(find.text('Oat & Egg Waffles'));
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.en.verdictDangerTitle), findsOneWidget);
      expect(find.text('Léo · Avoid'), findsOneWidget);

      // Dismiss and remove item from Safe Pantry.
      Navigator.of(tester.element(find.text(AppL10n.en.verdictDangerTitle)))
          .pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(AppL10n.en.pantryRemoveCta));
      await tester.pumpAndSettle();
      expect(controller.pantryItems, isEmpty);
      expect(find.byType(PantryEmptyIllustration), findsOneWidget);
    });

    testWidgets(
        'does not show Save to Pantry for DANGER verdict and renders cleanly in Obsidian Dark',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 2,
        locale: AppLocale.fr,
        themeMode: ThemeMode.dark,
        initialPantryItems: <PantryItem>[
          PantryItem(
            id: 'dark_safe_1',
            productName: 'Purée de Pommes Bio',
            brand: 'Verger',
            category: 'Food',
            rawText: 'Pommes 100%',
            savedAt: DateTime.utc(2026, 12, 29),
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      final BuildContext pantryCtx = tester.element(find.byType(PantryScreen));
      expect(pantryCtx.liq.brightness, Brightness.dark);
      expect(find.text('Purée de Pommes Bio'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);

      // Verify DANGER VerdictSheet omits Save to Pantry CTA.
      final ScanResult dangerScan = controller.runScan(
        id: 'danger_scan_1',
        productName: 'Biscuit Cacahuète',
        rawText: 'Farine de blé, cacahuètes, oeufs',
        ocrConfidence: 0.97,
      );
      expect(dangerScan.overallVerdict, VerdictLevel.danger);

      showVerdictSheet(pantryCtx, dangerScan);
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.fr.pantrySaveCta), findsNothing);
    });
  });
}
