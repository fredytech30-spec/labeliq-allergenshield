import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:labeliq/models/labeliq_models.dart';

void main() {
  group('Domain enums toJson/fromJson', () {
    test('VerdictLevel round-trips and fails safe to unverified', () {
      for (final VerdictLevel level in VerdictLevel.values) {
        expect(VerdictLevel.fromJson(level.toJson()), level);
      }
      expect(VerdictLevel.fromJson('DANGER'), VerdictLevel.danger);
      expect(VerdictLevel.fromJson('  Safe '), VerdictLevel.safe);
      expect(VerdictLevel.fromJson('unknown'), VerdictLevel.unverified);
      expect(VerdictLevel.fromJson(null), VerdictLevel.unverified);
      expect(VerdictLevel.fromJson(123), VerdictLevel.unverified);
    });

    test('ScanMode, TriggerCategory, and CustomRuleSeverity round-trip safely',
        () {
      for (final ScanMode mode in ScanMode.values) {
        expect(ScanMode.fromJson(mode.toJson()), mode);
      }
      expect(ScanMode.fromJson('MENU'), ScanMode.menu);
      expect(ScanMode.fromJson('unknown'), ScanMode.label);

      for (final TriggerCategory cat in TriggerCategory.values) {
        expect(TriggerCategory.fromJson(cat.toJson()), cat);
      }
      expect(TriggerCategory.fromJson('CUSTOM'), TriggerCategory.custom);
      expect(TriggerCategory.fromJson(null), TriggerCategory.allergen);

      for (final CustomRuleSeverity sev in CustomRuleSeverity.values) {
        expect(CustomRuleSeverity.fromJson(sev.toJson()), sev);
      }
      expect(CustomRuleSeverity.danger.isDanger, isTrue);
      expect(CustomRuleSeverity.caution.isDanger, isFalse);
      expect(
        CustomRuleSeverity.fromJson('caution'),
        CustomRuleSeverity.caution,
      );
      expect(
        CustomRuleSeverity.fromJson('invalid'),
        CustomRuleSeverity.danger,
      );
    });
  });

  group('CustomRule & HealthProfile round-trip', () {
    test('CustomRule supports JSON round-trip, copyWith, and validation', () {
      const CustomRule rule = CustomRule(
        id: 'cr_palm',
        keyword: 'Palm Oil',
        severity: CustomRuleSeverity.caution,
        note: 'Avoid refined palm derivatives',
        enabled: true,
      );

      final Map<String, dynamic> decoded =
          jsonDecode(jsonEncode(rule.toJson())) as Map<String, dynamic>;
      final CustomRule roundTripped = CustomRule.fromJson(decoded);

      expect(roundTripped, equals(rule));
      expect(roundTripped.hashCode, equals(rule.hashCode));

      final CustomRule updated = roundTripped.copyWith(
        severity: CustomRuleSeverity.danger,
        clearNote: true,
        enabled: false,
      );
      expect(updated.severity, CustomRuleSeverity.danger);
      expect(updated.note, isNull);
      expect(updated.enabled, isFalse);

      expect(
        () => CustomRule.fromJson(const <String, dynamic>{'id': 'x'}),
        throwsFormatException,
      );
    });

    test('HealthProfile round-trips with nested CustomRules and legacy JSON', () {
      const HealthProfile profile = HealthProfile(
        id: 'profile_leo',
        name: 'Léo',
        relation: 'Son · 6 yrs',
        active: true,
        allergens: <String>['egg', 'peanut'],
        strictTraces: true,
        conditions: <String>[],
        skinSensitivities: <String>['eczema_atopic'],
        medications: <String>[],
        customRules: <CustomRule>[
          CustomRule(
            id: 'cr_msg',
            keyword: 'E621',
            severity: CustomRuleSeverity.caution,
            note: 'Trigger headache',
          ),
        ],
      );

      final Map<String, dynamic> decoded =
          jsonDecode(jsonEncode(profile.toJson())) as Map<String, dynamic>;
      final HealthProfile roundTripped = HealthProfile.fromJson(decoded);

      expect(roundTripped, equals(profile));
      expect(roundTripped.hashCode, equals(profile.hashCode));
      expect(roundTripped.customRules, hasLength(1));

      // Legacy profile JSON without customRules key.
      final HealthProfile legacy = HealthProfile.fromJson(
        const <String, dynamic>{
          'id': 'profile_paul',
          'name': 'Paul',
          'relation': 'Father',
          'medications': <String>['statins'],
        },
      );
      expect(legacy.active, isTrue);
      expect(legacy.customRules, isEmpty);
      expect(legacy.medications, <String>['statins']);

      expect(
        () => HealthProfile.fromJson(const <String, dynamic>{'name': 'NoId'}),
        throwsFormatException,
      );
    });
  });

  group('MenuDishVerdict & ScanResult round-trip', () {
    test('ScanResult with MenuDishVerdict, ProfileVerdict, and SafeAlternative round-trips',
        () {
      const TriggeredRule eggTrigger = TriggeredRule(
        ruleId: 'egg',
        category: TriggerCategory.allergen,
        matchedIngredient: 'egg',
        label: 'Egg',
        explanation: 'Direct egg protein detected in tempura batter.',
        isDanger: true,
      );

      const ProfileVerdict leoVerdict = ProfileVerdict(
        profileId: 'profile_leo',
        profileName: 'Léo',
        verdict: VerdictLevel.danger,
        triggers: <TriggeredRule>[eggTrigger],
      );

      const MenuDishVerdict tempuraDish = MenuDishVerdict(
        dishName: 'Tempura Udon',
        rawText: '天ぷらうどん（小麦粉、卵衣）',
        translatedText: 'Wheat flour udon, tempura batter (egg)',
        ingredients: <String>['Wheat flour', 'egg'],
        verdict: VerdictLevel.danger,
        profileVerdicts: <ProfileVerdict>[leoVerdict],
      );

      const MenuDishVerdict onigiriDish = MenuDishVerdict(
        dishName: 'Shio Onigiri',
        rawText: '塩おにぎり（米、海塩）',
        translatedText: 'Steamed rice, sea salt',
        ingredients: <String>['Steamed rice', 'sea salt'],
        verdict: VerdictLevel.safe,
      );

      expect(tempuraDish.triggers, hasLength(1));
      expect(onigiriDish.triggers, isEmpty);

      final ScanResult scan = ScanResult(
        id: 'scan_menu_1',
        timestamp: DateTime(2026, 12, 23, 13, 0),
        mode: ScanMode.menu,
        productName: 'Tokyo Bento & Udon Menu',
        brand: 'Shinjuku Ramen-Tei',
        category: 'Restaurant Menu',
        detectedLang: 'JA → EN',
        rawText: '天ぷらうどん / 塩おにぎり',
        translatedText: 'Tempura Udon / Shio Onigiri',
        ingredients: const <String>['Wheat flour', 'egg', 'Steamed rice'],
        mayContain: const <String>['peanuts'],
        ocrConfidence: 0.91,
        overallVerdict: VerdictLevel.danger,
        profileVerdicts: const <ProfileVerdict>[leoVerdict],
        alternatives: const <SafeAlternative>[
          SafeAlternative(
            name: 'Shio Onigiri',
            brand: 'Traditional Menu',
            reason: 'Plain rice and sea salt.',
          ),
        ],
        source: 'On-Device Menu OCR',
        menuDishes: const <MenuDishVerdict>[tempuraDish, onigiriDish],
      );

      final Map<String, dynamic> rawMap =
          jsonDecode(jsonEncode(scan.toJson())) as Map<String, dynamic>;
      final ScanResult roundTripped = ScanResult.fromJson(rawMap);

      expect(roundTripped, equals(scan));
      expect(roundTripped.hashCode, equals(scan.hashCode));
      expect(roundTripped.menuDishes, hasLength(2));
      expect(roundTripped.menuDishes.first.verdict, VerdictLevel.danger);
      expect(roundTripped.menuDishes.last.verdict, VerdictLevel.safe);

      // Integer confidence in JSON deserializes cleanly and clamps to [0, 1].
      final ScanResult intConfidence = ScanResult.fromJson(<String, dynamic>{
        ...rawMap,
        'ocrConfidence': 1,
      });
      expect(intConfidence.ocrConfidence, 1.0);

      final ScanResult clampedConfidence = ScanResult.fromJson(<String, dynamic>{
        ...rawMap,
        'ocrConfidence': 1.5,
      });
      expect(clampedConfidence.ocrConfidence, 1.0);

      // copyWith clearTranslatedText removes translatedText.
      final ScanResult cleared = scan.copyWith(clearTranslatedText: true);
      expect(cleared.translatedText, isNull);

      expect(
        () => ScanResult.fromJson(<String, dynamic>{
          ...rawMap,
          'timestamp': 'not-a-date',
        }),
        throwsFormatException,
      );
    });
  });

  group('PantryItem & RecallAlert round-trip', () {
    test('PantryItem.fromScanResult, re-evaluation tracking, and JSON round-trip',
        () {
      final ScanResult safeScan = ScanResult(
        id: 'scan_safe_oats',
        timestamp: DateTime.utc(2026, 12, 20, 9, 30),
        mode: ScanMode.barcode,
        productName: 'Pure Rolled Oats',
        brand: 'Nordic Harvest',
        category: 'Breakfast',
        detectedLang: 'EN',
        rawText: '100% certified gluten-free wholegrain oats.',
        ingredients: const <String>['wholegrain oats'],
        mayContain: const <String>[],
        ocrConfidence: 0.99,
        overallVerdict: VerdictLevel.safe,
        profileVerdicts: const <ProfileVerdict>[],
        alternatives: const <SafeAlternative>[],
        source: 'On-Device Deterministic Engine',
      );

      final PantryItem item = PantryItem.fromScanResult(
        safeScan,
        note: 'Verified safe for school mornings',
      );
      expect(item.hasVerdictChanged, isFalse);

      final PantryItem reevaluated = item.copyWith(
        currentVerdict: VerdictLevel.caution,
        clearNote: true,
      );
      expect(reevaluated.hasVerdictChanged, isTrue);
      expect(reevaluated.note, isNull);

      final Map<String, dynamic> decoded =
          jsonDecode(jsonEncode(reevaluated.toJson())) as Map<String, dynamic>;
      final PantryItem roundTripped = PantryItem.fromJson(decoded);

      expect(roundTripped, equals(reevaluated));
      expect(roundTripped.hashCode, equals(reevaluated.hashCode));
    });

    test('RecallAlert supports JSON round-trip, copyWith, and validation', () {
      final RecallAlert alert = RecallAlert(
        id: 'recall_2026_01',
        productName: 'Artisan Oat Cookies',
        brand: 'Maison Dorée',
        reason: 'Undeclared hazelnut traces detected in batch L402.',
        affectedLot: 'LOT-2026-L402',
        affectedRuleIds: const <String>['tree_nuts'],
        severity: VerdictLevel.danger,
        issuedAt: DateTime.utc(2026, 12, 22, 18, 15),
        isReformulation: false,
        dismissed: false,
        source: 'RappelConso',
      );

      final Map<String, dynamic> decoded =
          jsonDecode(jsonEncode(alert.toJson())) as Map<String, dynamic>;
      final RecallAlert roundTripped = RecallAlert.fromJson(decoded);

      expect(roundTripped, equals(alert));
      expect(roundTripped.hashCode, equals(alert.hashCode));

      final RecallAlert dismissedAlert = roundTripped.copyWith(
        dismissed: true,
        isReformulation: true,
        severity: VerdictLevel.caution,
      );
      expect(dismissedAlert.dismissed, isTrue);
      expect(dismissedAlert.isReformulation, isTrue);
      expect(dismissedAlert.severity, VerdictLevel.caution);

      expect(
        () => RecallAlert.fromJson(<String, dynamic>{
          'id': 'r1',
          'productName': 'Cookies',
          'issuedAt': '2026-12-22T18:15:00Z',
        }),
        throwsFormatException,
      );
    });
  });
}
