import 'package:flutter_test/flutter_test.dart';
import 'package:labeliq/data/allergen_db.dart';
import 'package:labeliq/data/sample_scans.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/services/safety_engine.dart';

void main() {
  group('LabelIqSafetyEngine deterministic fail-safe tests', () {
    test('detects hidden egg additive E1105 (lysozyme) as DANGER', () {
      const HealthProfile leo = HealthProfile(
        id: 'leo',
        name: 'Léo',
        relation: 'Son',
        allergens: <String>['egg'],
      );

      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Golden Butter Shortbread',
        rawText: 'Wheat flour, butter, sugar, preservative: E1105, sea salt.',
        ocrConfidence: 0.98,
        profiles: const <HealthProfile>[leo],
      );

      expect(result.overallVerdict, VerdictLevel.danger);
      expect(result.profileVerdicts, hasLength(1));
      expect(result.profileVerdicts.first.verdict, VerdictLevel.danger);
      expect(
        result.profileVerdicts.first.triggers
            .any((TriggeredRule t) => t.ruleId == 'egg' && t.isDanger),
        isTrue,
      );
    });

    test('detects pregnancy cosmetic INCI Retinyl Palmitate as DANGER', () {
      const HealthProfile claire = HealthProfile(
        id: 'claire',
        name: 'Claire',
        relation: 'Mother',
        conditions: <String>['pregnancy'],
      );

      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Glow Renewal Night Serum',
        rawText:
            'Aqua, Glycerin, Niacinamide, Retinyl Palmitate, Tocopherol, Phenoxyethanol.',
        ocrConfidence: 0.96,
        profiles: const <HealthProfile>[claire],
      );

      expect(result.overallVerdict, VerdictLevel.danger);
      expect(result.profileVerdicts.first.verdict, VerdictLevel.danger);
      expect(
        result.profileVerdicts.first.triggers.any(
          (TriggeredRule t) =>
              t.ruleId == 'pregnancy' &&
              t.matchedIngredient.toLowerCase().contains('retinyl palmitate'),
        ),
        isTrue,
      );
    });

    test('detects statins medication interaction with grapefruit as DANGER', () {
      const HealthProfile paul = HealthProfile(
        id: 'paul',
        name: 'Paul',
        relation: 'Father',
        medications: <String>['statins'],
      );

      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Cold-Pressed Pink Citrus Detox',
        rawText: 'Pink grapefruit juice (65%), apple juice, ginger root.',
        ocrConfidence: 0.95,
        profiles: const <HealthProfile>[paul],
      );

      expect(result.overallVerdict, VerdictLevel.danger);
      expect(result.profileVerdicts.first.verdict, VerdictLevel.danger);
      expect(
        result.profileVerdicts.first.triggers.any(
          (TriggeredRule t) =>
              t.ruleId == 'statins' &&
              t.category == TriggerCategory.medication &&
              t.isDanger,
        ),
        isTrue,
      );
    });

    test('differentiates strictTraces (DANGER) vs moderate traces (CAUTION)', () {
      const HealthProfile strictProfile = HealthProfile(
        id: 'strict_leo',
        name: 'Léo (Strict)',
        relation: 'Son',
        allergens: <String>['peanut'],
        strictTraces: true,
      );
      const HealthProfile moderateProfile = HealthProfile(
        id: 'moderate_alex',
        name: 'Alex (Moderate)',
        relation: 'Adult',
        allergens: <String>['peanut'],
        strictTraces: false,
      );

      const String labelText =
          'Oats, maple syrup, sunflower oil. May contain traces of peanuts.';

      final ScanResult strictResult = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Granola Bar',
        rawText: labelText,
        ocrConfidence: 0.97,
        profiles: const <HealthProfile>[strictProfile],
      );
      final ScanResult moderateResult = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Granola Bar',
        rawText: labelText,
        ocrConfidence: 0.97,
        profiles: const <HealthProfile>[moderateProfile],
      );

      expect(strictResult.overallVerdict, VerdictLevel.danger);
      expect(
        strictResult.profileVerdicts.first.triggers.first.category,
        TriggerCategory.trace,
      );

      expect(moderateResult.overallVerdict, VerdictLevel.caution);
      expect(
        moderateResult.profileVerdicts.first.triggers.first.category,
        TriggerCategory.trace,
      );
    });

    test('enforces low OCR confidence (< 0.85) fail-safe as UNVERIFIED', () {
      final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Blurry Organic Crackers',
        rawText: 'Rice flour, olive oil, sea salt.',
        ocrConfidence: 0.72,
        profiles: defaultFamilyProfiles,
      );

      expect(result.overallVerdict, VerdictLevel.unverified);
      expect(result.overallVerdict, isNot(VerdictLevel.safe));
      for (final ProfileVerdict pv in result.profileVerdicts) {
        expect(pv.verdict, VerdictLevel.unverified);
      }
      expect(
        LabelIqSafetyEngine.countMonitoredSubstances(defaultFamilyProfiles),
        greaterThan(0),
      );
    });

    test('covers complete EU-14 and FDA-9 allergen catalog (14 rules)', () {
      const Set<String> expectedIds = <String>{
        'peanut',
        'milk',
        'egg',
        'soy',
        'gluten',
        'tree_nuts',
        'crustaceans',
        'sesame',
        'fish',
        'celery',
        'mustard',
        'lupin',
        'sulfites',
        'molluscs',
      };

      final Set<String> actualIds =
          allergenOptions.map((RuleDefinition r) => r.id).toSet();
      expect(actualIds, containsAll(expectedIds));
      expect(allergenOptions, hasLength(14));

      for (final String id in expectedIds) {
        final RuleDefinition? rule = ruleDefinitionById[id];
        expect(rule, isNotNull, reason: 'Missing ruleDefinitionById[$id]');
        expect(rule!.category, TriggerCategory.allergen);
        expect(rule.keywords, isNotEmpty);
      }
    });

    test('detects fish & hidden fish derivatives across EN/FR/ES/DE/JA', () {
      const HealthProfile fishProfile = HealthProfile(
        id: 'fish_user',
        name: 'Marc',
        relation: 'Adult',
        allergens: <String>['fish'],
      );

      for (final String label in <String>[
        'Water, tomato paste, Worcestershire sauce, vinegar.',
        'Bouillon : katsuobushi (bonito), sauce soja, algues.',
        'Pescado blanco, sal marina, aceite de oliva.',
        'Zutaten: Seelachsfilet (Fisch), Rapsöl, Zitronensaft.',
        'Bâtonnets de surimi, huile de colza, blanc d’œuf.',
      ]) {
        final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
          productName: 'Fish Matrix Check',
          rawText: label,
          ocrConfidence: 0.97,
          profiles: const <HealthProfile>[fishProfile],
        );
        expect(result.overallVerdict, VerdictLevel.danger, reason: label);
        expect(
          result.profileVerdicts.first.triggers
              .any((TriggeredRule t) => t.ruleId == 'fish'),
          isTrue,
          reason: label,
        );
      }
    });

    test('detects celery, mustard, and lupin across multilingual synonyms', () {
      const HealthProfile euProfile = HealthProfile(
        id: 'eu_user',
        name: 'Sofia',
        relation: 'Adult',
        allergens: <String>['celery', 'mustard', 'lupin'],
      );

      final ScanResult celeryScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Vegetable Broth',
        rawText: 'Carottes, sel de céleri, oignons, Knollensellerie, apio.',
        ocrConfidence: 0.96,
        profiles: const <HealthProfile>[euProfile],
      );
      expect(celeryScan.overallVerdict, VerdictLevel.danger);
      expect(
        celeryScan.profileVerdicts.first.triggers
            .any((TriggeredRule t) => t.ruleId == 'celery'),
        isTrue,
      );

      final ScanResult mustardScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Bistro Dressing',
        rawText: 'Huile de tournesol, vinaigre, moutarde de Dijon, Senfmehl.',
        ocrConfidence: 0.96,
        profiles: const <HealthProfile>[euProfile],
      );
      expect(mustardScan.overallVerdict, VerdictLevel.danger);
      expect(
        mustardScan.profileVerdicts.first.triggers
            .any((TriggeredRule t) => t.ruleId == 'mustard'),
        isTrue,
      );

      final ScanResult lupinScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Brioche Artisanale',
        rawText: 'Farine de maïs, beurre, Süßlupine, farine de lupin.',
        ocrConfidence: 0.96,
        profiles: const <HealthProfile>[euProfile],
      );
      expect(lupinScan.overallVerdict, VerdictLevel.danger);
      expect(
        lupinScan.profileVerdicts.first.triggers
            .any((TriggeredRule t) => t.ruleId == 'lupin'),
        isTrue,
      );
    });

    test('detects sulfites (E220-E228) and molluscs across FR/EN/ES/DE', () {
      const HealthProfile sulfiteMolluscProfile = HealthProfile(
        id: 'sm_user',
        name: 'Elena',
        relation: 'Adult',
        allergens: <String>['sulfites', 'molluscs'],
      );

      final ScanResult sulfiteScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Dried Apricots & Vinegar',
        rawText: 'Abricots secs, conservateur : E220 (anhydride sulfureux).',
        ocrConfidence: 0.98,
        profiles: const <HealthProfile>[sulfiteMolluscProfile],
      );
      expect(sulfiteScan.overallVerdict, VerdictLevel.danger);
      expect(
        sulfiteScan.profileVerdicts.first.triggers
            .any((TriggeredRule t) => t.ruleId == 'sulfites'),
        isTrue,
      );

      final ScanResult metabisulfiteScan =
          LabelIqSafetyEngine.evaluateIngredients(
        productName: 'White Wine Vinaigrette',
        rawText: 'Wine vinegar, conservateur E 224 (potassium metabisulfite).',
        ocrConfidence: 0.95,
        profiles: const <HealthProfile>[sulfiteMolluscProfile],
      );
      expect(metabisulfiteScan.overallVerdict, VerdictLevel.danger);
      expect(
        metabisulfiteScan.profileVerdicts.first.triggers
            .any((TriggeredRule t) => t.ruleId == 'sulfites'),
        isTrue,
      );

      final ScanResult molluscScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Seafood Stir-Fry',
        rawText: 'Nouilles de riz, sauce huître (oyster sauce), calamar, pulpo.',
        ocrConfidence: 0.96,
        profiles: const <HealthProfile>[sulfiteMolluscProfile],
      );
      expect(molluscScan.overallVerdict, VerdictLevel.danger);
      expect(
        molluscScan.profileVerdicts.first.triggers
            .any((TriggeredRule t) => t.ruleId == 'molluscs'),
        isTrue,
      );
    });

    test('word-boundary matching avoids false positives on lookalike words', () {
      const HealthProfile fullEu14 = HealthProfile(
        id: 'eu14_user',
        name: 'Nadia',
        relation: 'Adult',
        allergens: <String>[
          'fish',
          'celery',
          'mustard',
          'lupin',
          'sulfites',
          'molluscs',
        ],
      );

      final ScanResult cleanScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Vanilla Rice Pudding',
        rawText: 'Rice, coconut milk, cane sugar, vanilla custard, sea salt.',
        ocrConfidence: 0.97,
        profiles: const <HealthProfile>[fullEu14],
      );

      expect(cleanScan.overallVerdict, VerdictLevel.safe);
      expect(cleanScan.profileVerdicts.first.triggers, isEmpty);
    });

    test('evaluates enabled CustomRule blacklist entries with danger/caution severity and diacritic normalization', () {
      const HealthProfile customProfile = HealthProfile(
        id: 'custom_claire',
        name: 'Claire',
        relation: 'Mother',
        customRules: <CustomRule>[
          CustomRule(
            id: 'rule_carrageenan',
            keyword: 'carraghénane',
            severity: CustomRuleSeverity.danger,
            note: 'Avoid carrageenan thickener due to GI sensitivity.',
          ),
          CustomRule(
            id: 'rule_e621',
            keyword: 'E621',
            severity: CustomRuleSeverity.caution,
          ),
        ],
      );

      final ScanResult dangerScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Chocolate Oat Dessert',
        rawText: 'Water, oats, cocoa, thickener: carraghenane, sea salt.',
        ocrConfidence: 0.97,
        profiles: const <HealthProfile>[customProfile],
      );

      expect(dangerScan.overallVerdict, VerdictLevel.danger);
      expect(dangerScan.profileVerdicts.single.verdict, VerdictLevel.danger);
      final TriggeredRule dangerTrigger =
          dangerScan.profileVerdicts.single.triggers.single;
      expect(dangerTrigger.ruleId, 'rule_carrageenan');
      expect(dangerTrigger.category, TriggerCategory.custom);
      expect(dangerTrigger.isDanger, isTrue);
      expect(
        dangerTrigger.explanation,
        'Avoid carrageenan thickener due to GI sensitivity.',
      );

      final ScanResult cautionScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Savory Noodle Broth',
        rawText: 'Rice noodles, yeast extract, flavor enhancer (e621), scallion.',
        ocrConfidence: 0.96,
        profiles: const <HealthProfile>[customProfile],
      );

      expect(cautionScan.overallVerdict, VerdictLevel.caution);
      expect(cautionScan.profileVerdicts.single.verdict, VerdictLevel.caution);
      final TriggeredRule cautionTrigger =
          cautionScan.profileVerdicts.single.triggers.single;
      expect(cautionTrigger.ruleId, 'rule_e621');
      expect(cautionTrigger.category, TriggerCategory.custom);
      expect(cautionTrigger.isDanger, isFalse);
      expect(cautionTrigger.explanation, contains('CAUTION'));
    });

    test('enforces word-boundary matching, skips disabled/blank custom rules, and tracks custom counts', () {
      const HealthProfile boundaryProfile = HealthProfile(
        id: 'custom_boundary',
        name: 'Marc',
        relation: 'Adult',
        strictTraces: true,
        customRules: <CustomRule>[
          CustomRule(
            id: 'rule_ice',
            keyword: 'ice',
            severity: CustomRuleSeverity.danger,
          ),
          CustomRule(
            id: 'rule_msg',
            keyword: 'msg',
            severity: CustomRuleSeverity.caution,
          ),
          CustomRule(
            id: 'rule_disabled',
            keyword: 'palm oil',
            severity: CustomRuleSeverity.danger,
            enabled: false,
          ),
          CustomRule(
            id: 'rule_blank',
            keyword: '   ',
            severity: CustomRuleSeverity.danger,
          ),
        ],
      );

      // Only 'ice' and 'msg' are enabled and non-empty.
      expect(
        LabelIqSafetyEngine.countActiveRules(
          const <HealthProfile>[boundaryProfile],
        ),
        2,
      );
      expect(
        LabelIqSafetyEngine.countMonitoredSubstances(
          const <HealthProfile>[boundaryProfile],
        ),
        2,
      );

      // Lookalikes ("rice", "licorice", "amsgtest") and disabled ("palm oil") must NOT trigger.
      final ScanResult safeScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Spiced Rice Cookie',
        rawText: 'Rice flour, palm oil, licorice root, amsgtest.',
        ocrConfidence: 0.98,
        profiles: const <HealthProfile>[boundaryProfile],
      );
      expect(safeScan.overallVerdict, VerdictLevel.safe);
      expect(safeScan.profileVerdicts.single.triggers, isEmpty);

      // Custom rule in "may contain" obeys strictTraces.
      final ScanResult traceScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'Frozen Sorbet Base',
        rawText: 'Organic mango puree, cane sugar. May contain traces of ice.',
        ocrConfidence: 0.96,
        profiles: const <HealthProfile>[boundaryProfile],
      );
      expect(traceScan.overallVerdict, VerdictLevel.danger);
      expect(
        traceScan.profileVerdicts.single.triggers.single.category,
        TriggerCategory.trace,
      );
      expect(traceScan.profileVerdicts.single.triggers.single.isDanger, isTrue);

      // Inactive profile custom rules are ignored even when another profile is active.
      const HealthProfile activeOther = HealthProfile(
        id: 'active_other',
        name: 'Léo',
        relation: 'Son',
        allergens: <String>['peanut'],
      );
      final ScanResult inactiveScan = LabelIqSafetyEngine.evaluateIngredients(
        productName: 'MSG Seasoning',
        rawText: 'Sea salt, msg, garlic powder.',
        ocrConfidence: 0.96,
        profiles: <HealthProfile>[
          boundaryProfile.copyWith(active: false),
          activeOther,
        ],
      );
      expect(inactiveScan.overallVerdict, VerdictLevel.safe);
      expect(inactiveScan.profileVerdicts, hasLength(1));
      expect(inactiveScan.profileVerdicts.single.profileId, 'active_other');
      expect(inactiveScan.profileVerdicts.single.triggers, isEmpty);
    });
  });
}
