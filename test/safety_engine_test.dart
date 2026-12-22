import 'package:flutter_test/flutter_test.dart';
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
  });
}
