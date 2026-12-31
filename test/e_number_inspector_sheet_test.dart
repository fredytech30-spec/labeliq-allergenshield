import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/data/sample_scans.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/screens/verdict_sheet.dart';
import 'package:labeliq/services/e_number_catalog.dart';
import 'package:labeliq/services/safety_engine.dart';
import 'package:labeliq/widgets/e_number_inspector_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('E-Number Quick Lookup integration in VerdictSheetBody', () {
    final List<String> hapticCalls = <String>[];
    String? copiedClipboardText;

    setUp(() {
      hapticCalls.clear();
      copiedClipboardText = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            hapticCalls.add(call.arguments as String);
          } else if (call.method == 'Clipboard.setData') {
            final Map<Object?, Object?> args =
                call.arguments as Map<Object?, Object?>;
            copiedClipboardText = args['text'] as String?;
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
        'renders >=48dp tabular E-number chips in VerdictSheetBody and opens Quick Lookup sheet on tap',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        locale: AppLocale.en,
      );
      addTearDown(controller.dispose);

      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        id: 'scan_e_numbers',
        productName: 'Artisan Glazed Biscuits',
        brand: 'Test Bakery',
        rawText:
            'Wheat flour, preservative: E1105 (lysozyme), emulsifier e 322, E999.',
        ocrConfidence: 0.97,
        profiles: defaultFamilyProfiles,
      );

      await tester.pumpWidget(
        LabelIqScope(
          controller: controller,
          child: MaterialApp(
            theme: buildLabelIqLightTheme(),
            home: Scaffold(
              body: VerdictSheetBody(
                result: result,
                scrollController: ScrollController(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppL10n.en.eNumberSectionEyebrow), findsOneWidget);

      final Finder e1105Chip = find.byKey(const ValueKey<String>('e_number_chip_E1105'));
      final Finder e322Chip = find.byKey(const ValueKey<String>('e_number_chip_E322'));
      final Finder e999Chip = find.byKey(const ValueKey<String>('e_number_chip_E999'));
      expect(e1105Chip, findsOneWidget);
      expect(e322Chip, findsOneWidget);
      expect(e999Chip, findsOneWidget);

      // Minimum 48x48dp touch target & tabularFigures check
      final Size chipSize = tester.getSize(e1105Chip);
      expect(chipSize.width, greaterThanOrEqualTo(48));
      expect(chipSize.height, greaterThanOrEqualTo(48));

      final Text chipCodeText = tester.widget<Text>(
        find.descendant(of: e1105Chip, matching: find.text('E1105')),
      );
      expect(
        chipCodeText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      // Tap E1105 chip -> opens ENumberInspectorSheet with selectionClick haptic
      hapticCalls.clear();
      await tester.ensureVisible(e1105Chip);
      await tester.pumpAndSettle();
      await tester.tap(e1105Chip);
      await tester.pumpAndSettle();

      expect(hapticCalls, contains('HapticFeedbackType.selectionClick'));
      expect(find.byType(ENumberInspectorSheet), findsOneWidget);
      expect(find.text(AppL10n.en.eNumberLookupTitle), findsOneWidget);

      final ENumberEntry e1105 = ENumberCatalog.lookup('E1105')!;
      expect(find.text(e1105.nameFor(AppLocale.en)), findsOneWidget);
      expect(
        find.text(e1105.origin.labelFor(AppLocale.en)),
        findsOneWidget,
      );
      expect(
        find.text(e1105.functionFor(AppLocale.en)),
        findsOneWidget,
      );
      expect(find.text(AppL10n.en.eNumberVeganStatus(false)), findsOneWidget);
      expect(
        find.text(AppL10n.en.eNumberVegetarianStatus(true)),
        findsOneWidget,
      );
      // Household member Léo has 'egg' monitored -> linked rule highlights Léo
      expect(find.textContaining('Egg · Léo'), findsOneWidget);

      // Close icon meets >= 48x48dp touch target
      final Finder closeButton = find.descendant(
        of: find.byType(ENumberInspectorSheet),
        matching: find.byType(IconButton),
      );
      final Size closeSize = tester.getSize(closeButton);
      expect(closeSize.width, greaterThanOrEqualTo(48));
      expect(closeSize.height, greaterThanOrEqualTo(48));

      // Switch to E322 via quick switcher inside the modal sheet
      final Finder switcher322 =
          find.byKey(const ValueKey<String>('e_number_switcher_E322'));
      expect(switcher322, findsOneWidget);
      await tester.tap(switcher322);
      await tester.pumpAndSettle();

      final ENumberEntry e322 = ENumberCatalog.lookup('E322')!;
      expect(find.text(e322.nameFor(AppLocale.en)), findsOneWidget);
      expect(find.text(AppL10n.en.eNumberVeganStatus(true)), findsOneWidget);

      // Switch to unknown E999 -> Fail-Safe fallback copy
      final Finder switcher999 =
          find.byKey(const ValueKey<String>('e_number_switcher_E999'));
      await tester.tap(switcher999);
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.en.eNumberUnknownTitle), findsOneWidget);
      expect(find.text(AppL10n.en.eNumberUnknownSubtitle), findsOneWidget);

      // Copy summary button -> Clipboard + mediumImpact + floating SnackBar
      hapticCalls.clear();
      final Finder copyBtn = find.text(AppL10n.en.eNumberCopySummaryCta);
      await tester.ensureVisible(copyBtn);
      await tester.pumpAndSettle();
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      expect(hapticCalls, contains('HapticFeedbackType.mediumImpact'));
      expect(copiedClipboardText, contains('E999'));
      expect(find.text(AppL10n.en.eNumberSummaryCopied('E999')), findsOneWidget);

      // Scroll back up and dismiss the inspector sheet via close button
      await tester.drag(
        find.descendant(
          of: find.byType(ENumberInspectorSheet),
          matching: find.byType(ListView),
        ),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
      expect(find.byType(ENumberInspectorSheet), findsNothing);
      expect(find.byType(VerdictSheetBody), findsOneWidget);

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });

    testWidgets(
        'renders in Obsidian Dark, localized FR/DE copy, and respects disableAnimations',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        locale: AppLocale.fr,
        themeMode: ThemeMode.dark,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        LabelIqScope(
          controller: controller,
          child: MaterialApp(
            theme: buildLabelIqDarkTheme(),
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: ENumberInspectorSheet(
                  initialCode: 'e-120',
                  relatedCodes: const <String>['E120', 'E224'],
                  scrollController: ScrollController(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final BuildContext sheetCtx =
          tester.element(find.byType(ENumberInspectorSheet));
      expect(sheetCtx.liq.brightness, Brightness.dark);

      final ENumberEntry e120 = ENumberCatalog.lookup('E120')!;
      expect(find.text('E120'), findsNWidgets(2)); // switcher chip + hero badge
      expect(find.text(e120.nameFor(AppLocale.fr)), findsOneWidget);
      expect(find.text(AppL10n.fr.eNumberLookupTitle), findsOneWidget);
      expect(find.text(AppL10n.fr.eNumberVeganStatus(false)), findsOneWidget);
      expect(
        find.text(AppL10n.fr.eNumberVegetarianStatus(false)),
        findsOneWidget,
      );

      // Switch to German live via controller
      controller.setLocale(AppLocale.de);
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.de.eNumberLookupTitle), findsOneWidget);
      expect(find.text(e120.nameFor(AppLocale.de)), findsOneWidget);

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });
  });
}
