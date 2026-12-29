import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/data/sample_scans.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/screens/verdict_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Tokyo Menu preset & MenuDishVerdict evaluation', () {
    test('demo_tokyo_menu produces 4 dishes: 2 safe and 2 at risk', () {
      final SampleScanPreset tokyo = sampleScanPresets.firstWhere(
        (SampleScanPreset p) => p.id == 'demo_tokyo_menu',
      );

      final ScanResult result = tokyo.evaluateFor(defaultFamilyProfiles);
      expect(result.mode, ScanMode.menu);
      expect(result.menuDishes, hasLength(4));

      final List<MenuDishVerdict> safeDishes = result.menuDishes
          .where((MenuDishVerdict d) => d.verdict == VerdictLevel.safe)
          .toList(growable: false);
      final List<MenuDishVerdict> riskDishes = result.menuDishes
          .where((MenuDishVerdict d) => d.verdict != VerdictLevel.safe)
          .toList(growable: false);

      expect(safeDishes, hasLength(2));
      expect(riskDishes, hasLength(2));
      expect(
        safeDishes.map((MenuDishVerdict d) => d.dishName),
        containsAll(<String>[
          'Shio Onigiri (Salted Rice Ball)',
          'Yakitori Shio (Salt-Grilled Chicken)',
        ]),
      );
      expect(
        riskDishes.map((MenuDishVerdict d) => d.dishName),
        containsAll(<String>[
          'Tempura & Kitsune Udon',
          'Tantanmen Sesame & Peanut Ramen',
        ]),
      );
    });

    test('dish verdicts re-evaluate dynamically when profiles change', () {
      final SampleScanPreset tokyo = sampleScanPresets.firstWhere(
        (SampleScanPreset p) => p.id == 'demo_tokyo_menu',
      );

      const List<HealthProfile> noEggPeanutProfiles = <HealthProfile>[
        HealthProfile(
          id: 'p_claire',
          name: 'Claire',
          relation: 'Mother',
          conditions: <String>['pregnancy'],
        ),
      ];

      final ScanResult result = tokyo.evaluateFor(noEggPeanutProfiles);
      expect(result.menuDishes, hasLength(4));
      expect(
        result.menuDishes.every(
          (MenuDishVerdict d) => d.verdict == VerdictLevel.safe,
        ),
        isTrue,
      );
    });
  });

  group('VerdictSheetBody Menu Dish-by-Dish Breakdown UX', () {
    final List<String> hapticCalls = <String>[];

    setUp(() {
      hapticCalls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            hapticCalls.add(call.arguments as String);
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
        'renders 4 dishes with tabular safe counter, geometric badges, >=48dp rows, and expandable details',
        (WidgetTester tester) async {
      final SampleScanPreset tokyo = sampleScanPresets.firstWhere(
        (SampleScanPreset p) => p.id == 'demo_tokyo_menu',
      );
      final ScanResult result = tokyo.evaluateFor(defaultFamilyProfiles);
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        locale: AppLocale.en,
      );
      addTearDown(controller.dispose);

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

      expect(find.text(AppL10n.en.menuDishesEyebrow), findsOneWidget);
      final Finder safePill = find.text('2/4 ${AppL10n.en.verdictSafeTag}');
      expect(safePill, findsOneWidget);
      final Text pillWidget = tester.widget<Text>(safePill);
      expect(
        pillWidget.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      for (int i = 0; i < result.menuDishes.length; i++) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey<String>('menu_dish_card_$i')),
            matching: find.text(result.menuDishes[i].dishName),
          ),
          findsOneWidget,
        );
      }

      // 1 hero badge + 4 per-dish geometric badges = 5 VerdictGeometryBadge widgets
      expect(find.byType(VerdictGeometryBadge), findsNWidgets(5));

      final Finder firstDishCard = find.byKey(const ValueKey<String>('menu_dish_card_0'));
      await tester.ensureVisible(firstDishCard);
      final Size cardSize = tester.getSize(firstDishCard);
      expect(cardSize.height, greaterThanOrEqualTo(48));

      hapticCalls.clear();
      await tester.tap(firstDishCard);
      await tester.pumpAndSettle();
      expect(hapticCalls, contains('HapticFeedbackType.selectionClick'));
      expect(
        find.text(result.menuDishes.first.rawText),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });

    testWidgets(
        'renders cleanly in Obsidian Dark with MediaQuery.disableAnimations',
        (WidgetTester tester) async {
      final SampleScanPreset tokyo = sampleScanPresets.firstWhere(
        (SampleScanPreset p) => p.id == 'demo_tokyo_menu',
      );
      final ScanResult result = tokyo.evaluateFor(defaultFamilyProfiles);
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
                body: VerdictSheetBody(
                  result: result,
                  scrollController: ScrollController(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final BuildContext bodyCtx = tester.element(find.byType(VerdictSheetBody));
      expect(bodyCtx.liq.brightness, Brightness.dark);
      expect(find.text(AppL10n.fr.menuDishesEyebrow), findsOneWidget);
      expect(find.text('2/4 ${AppL10n.fr.verdictSafeTag}'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -340));
      await tester.pumpAndSettle();
      final Finder dish2 = find.byKey(const ValueKey<String>('menu_dish_card_2'));
      await tester.ensureVisible(dish2);
      await tester.pumpAndSettle();
      await tester.tap(dish2);
      await tester.pumpAndSettle();
      expect(find.text(result.menuDishes[2].rawText), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });
  });
}
