import 'package:flutter_test/flutter_test.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/data/sample_scans.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/services/menu_dish_parser.dart';
import 'package:labeliq/services/safety_engine.dart';

void main() {
  group('MenuDishParser.parseDishes', () {
    test('returns empty list for blank raw and translated inputs', () {
      expect(MenuDishParser.parseDishes(rawText: ''), isEmpty);
      expect(
        MenuDishParser.parseDishes(rawText: '   \n\t  ', translatedText: '  '),
        isEmpty,
      );
    });

    test('parses multi-line colon-delimited dishes cleanly', () {
      const String menuText = '''
Tempura & Kitsune Udon: Wheat flour udon, tempura batter (egg), shrimp dashi broth, soy sauce
Tantanmen Ramen: Wheat noodles, sesame oil, soy sauce. May contain traces of peanuts.
Shio Onigiri: Steamed Japanese rice, sea salt, roasted nori seaweed
Yakitori Shio: Salt-grilled chicken thigh, sea salt, charred scallion
''';

      final List<ParsedMenuDish> dishes = MenuDishParser.parseDishes(
        rawText: menuText,
      );

      expect(dishes, hasLength(4));
      expect(dishes[0].dishName, 'Tempura & Kitsune Udon');
      expect(
        dishes[0].rawText,
        'Wheat flour udon, tempura batter (egg), shrimp dashi broth, soy sauce',
      );
      expect(dishes[1].dishName, 'Tantanmen Ramen');
      expect(dishes[2].dishName, 'Shio Onigiri');
      expect(dishes[3].dishName, 'Yakitori Shio');
    });

    test('supports pipe-separated, numbered, bulleted, dash, and paren formats',
        () {
      const String menuText =
          '1. Grilled Salmon — Atlantic salmon, lemon, olive oil | '
          '• Pasta Carbonara (wheat pasta, egg, parmesan) | '
          '3) Golden Shortbread: wheat flour, preservative: E1105, sea salt';

      final List<ParsedMenuDish> dishes = MenuDishParser.parseDishes(
        rawText: menuText,
      );

      expect(dishes, hasLength(3));
      expect(dishes[0].dishName, 'Grilled Salmon');
      expect(dishes[0].rawText, 'Atlantic salmon, lemon, olive oil');
      expect(dishes[1].dishName, 'Pasta Carbonara');
      expect(dishes[1].rawText, 'wheat pasta, egg, parmesan');
      expect(dishes[2].dishName, 'Golden Shortbread');
      expect(dishes[2].rawText, 'wheat flour, preservative: E1105, sea salt');
    });

    test('handles generic Ingredients prefix and single-dish fallback name',
        () {
      final List<ParsedMenuDish> dishes = MenuDishParser.parseDishes(
        rawText: 'Ingredients: Rice noodles, tamarind, peanuts, bean sprouts',
        fallbackDishName: 'Pad Thai',
      );

      expect(dishes, hasLength(1));
      expect(dishes.single.dishName, 'Pad Thai');
      expect(
        dishes.single.rawText,
        'Rice noodles, tamarind, peanuts, bean sprouts',
      );
    });

    test('pairs non-Latin raw menu lines with translated dish names & text',
        () {
      const String jaMenu = '''
天ぷらうどん：小麦粉、卵衣（たまご）、海老出汁
塩おにぎり：国産白米、海塩、焼き海苔
''';
      const String enMenu = '''
Tempura Udon: Wheat flour, tempura batter (egg), shrimp dashi
Shio Onigiri: Steamed rice, sea salt, roasted nori
''';

      final List<ParsedMenuDish> dishes = MenuDishParser.parseDishes(
        rawText: jaMenu,
        translatedText: enMenu,
      );

      expect(dishes, hasLength(2));
      expect(dishes[0].dishName, 'Tempura Udon');
      expect(dishes[0].rawText, '小麦粉、卵衣（たまご）、海老出汁');
      expect(
        dishes[0].translatedText,
        'Wheat flour, tempura batter (egg), shrimp dashi',
      );
      expect(dishes[1].dishName, 'Shio Onigiri');
      expect(dishes[1].rawText, '国産白米、海塩、焼き海苔');
      expect(
        dishes[1].translatedText,
        'Steamed rice, sea salt, roasted nori',
      );
    });

    test('propagates standalone menu-wide May contain footer to every dish',
        () {
      const String menuText = '''
Shio Onigiri: Steamed rice, sea salt, nori
Yakitori Shio: Chicken thigh, sea salt
May contain: peanuts
''';

      final List<ParsedMenuDish> dishes = MenuDishParser.parseDishes(
        rawText: menuText,
      );

      expect(dishes, hasLength(2));
      expect(dishes[0].dishName, 'Shio Onigiri');
      expect(dishes[0].rawText, contains('May contain: peanuts'));
      expect(dishes[1].dishName, 'Yakitori Shio');
      expect(dishes[1].rawText, contains('May contain: peanuts'));
    });
  });

  group('MenuDishParser evaluation & SafetyEngine ScanMode.menu integration',
      () {
    test('evaluateIngredients on ScanMode.menu populates List<MenuDishVerdict>',
        () {
      const String menuText = '''
Tempura Udon: Wheat flour udon, egg batter, shrimp dashi
Tantanmen Ramen: Wheat noodles, sesame oil, soy sauce. May contain traces of peanuts.
Shio Onigiri: Steamed rice, sea salt, roasted nori
Yakitori Shio: Grilled chicken thigh, sea salt, scallion
''';

      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        mode: ScanMode.menu,
        productName: 'Tokyo Bistro Menu',
        rawText: menuText,
        ocrConfidence: 0.94,
        profiles: defaultFamilyProfiles,
      );

      expect(result.mode, ScanMode.menu);
      expect(result.overallVerdict, VerdictLevel.danger);
      expect(result.menuDishes, hasLength(4));

      expect(result.menuDishes[0].dishName, 'Tempura Udon');
      expect(result.menuDishes[0].verdict, VerdictLevel.danger);
      expect(
        result.menuDishes[0].triggers.any((TriggeredRule t) => t.ruleId == 'egg'),
        isTrue,
      );

      expect(result.menuDishes[1].dishName, 'Tantanmen Ramen');
      expect(result.menuDishes[1].verdict, VerdictLevel.danger);
      expect(
        result.menuDishes[1].triggers.any(
          (TriggeredRule t) =>
              t.ruleId == 'peanut' && t.category == TriggerCategory.trace,
        ),
        isTrue,
      );

      expect(result.menuDishes[2].dishName, 'Shio Onigiri');
      expect(result.menuDishes[2].verdict, VerdictLevel.safe);
      expect(result.menuDishes[2].triggers, isEmpty);

      expect(result.menuDishes[3].dishName, 'Yakitori Shio');
      expect(result.menuDishes[3].verdict, VerdictLevel.safe);
      expect(result.menuDishes[3].triggers, isEmpty);
    });

    test('per-dish May contain does not bleed into subsequent dishes direct ingredients',
        () {
      const HealthProfile moderateEggAndPeanut = HealthProfile(
        id: 'p_alex',
        name: 'Alex',
        relation: 'Self',
        allergens: <String>['egg', 'peanut'],
        strictTraces: false,
      );

      const String menuText = '''
Sesame Ramen: Wheat noodles, sesame oil. May contain traces of peanuts.
Herb Omelette: Free-range egg, butter, chives
''';

      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        mode: ScanMode.menu,
        productName: 'Lunch Menu',
        rawText: menuText,
        ocrConfidence: 0.95,
        profiles: const <HealthProfile>[moderateEggAndPeanut],
      );

      expect(result.menuDishes, hasLength(2));
      // Dish 1: peanut trace with strictTraces: false -> CAUTION
      expect(result.menuDishes[0].verdict, VerdictLevel.caution);
      // Dish 2: direct egg ingredient (must remain DANGER, not trace CAUTION)
      expect(result.menuDishes[1].verdict, VerdictLevel.danger);
      expect(
        result.menuDishes[1].triggers.single.category,
        TriggerCategory.allergen,
      );
      expect(result.overallVerdict, VerdictLevel.danger);
    });

    test('enforces Fail-Safe unverified verdict on clean dishes when OCR < 0.85',
        () {
      const String menuText = '''
Shio Onigiri: Steamed rice, sea salt, roasted nori
Tempura Udon: Wheat flour, egg batter
''';

      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        mode: ScanMode.menu,
        productName: 'Blurry Menu',
        rawText: menuText,
        ocrConfidence: 0.68,
        profiles: defaultFamilyProfiles,
      );

      expect(result.menuDishes, hasLength(2));
      expect(result.menuDishes[0].verdict, VerdictLevel.unverified);
      expect(result.menuDishes[1].verdict, VerdictLevel.danger);
      expect(result.overallVerdict, VerdictLevel.danger);
    });

    test('returns unverified and empty menuDishes when menu text is blank', () {
      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        mode: ScanMode.menu,
        productName: 'Empty Menu',
        rawText: '   ',
        ocrConfidence: 0.96,
        profiles: defaultFamilyProfiles,
      );

      expect(result.overallVerdict, VerdictLevel.unverified);
      expect(result.menuDishes, isEmpty);
    });

    test('LabelIqController.runScan populates menuDishes including custom rules',
        () {
      final LabelIqController controller = LabelIqController(
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_claire',
            name: 'Claire',
            relation: 'Self',
            customRules: <CustomRule>[
              CustomRule(
                id: 'custom_msg',
                keyword: 'E621',
                severity: CustomRuleSeverity.caution,
              ),
            ],
          ),
        ],
      );
      addTearDown(controller.dispose);

      final ScanResult scan = controller.runScan(
        mode: ScanMode.menu,
        productName: 'Ramen Bar',
        rawText: '''
Broth Bowl: Vegetable stock, E621, scallions
Plain Rice: Steamed jasmine rice, sea salt
''',
      );

      expect(scan.menuDishes, hasLength(2));
      expect(scan.menuDishes[0].dishName, 'Broth Bowl');
      expect(scan.menuDishes[0].verdict, VerdictLevel.caution);
      expect(
        scan.menuDishes[0].triggers.single.category,
        TriggerCategory.custom,
      );
      expect(scan.menuDishes[1].dishName, 'Plain Rice');
      expect(scan.menuDishes[1].verdict, VerdictLevel.safe);
      expect(scan.overallVerdict, VerdictLevel.caution);
    });
  });
}
