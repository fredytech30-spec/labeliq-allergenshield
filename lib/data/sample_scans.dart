/// Default family profiles and real-life demo scan scenarios for LabelIQ.
library;

import '../models/labeliq_models.dart';
import '../services/safety_engine.dart';

/// Default household profiles showcasing multi-member simultaneous protection:
/// - Claire: Pregnancy + Atopic/Eczema skin sensitivity
/// - Léo: Egg + Peanut allergy with strict trace protection
/// - Paul: Statin medication (CYP3A4 grapefruit interaction)
const List<HealthProfile> defaultFamilyProfiles = <HealthProfile>[
  HealthProfile(
    id: 'profile_claire',
    name: 'Claire',
    relation: 'Mother · Expecting',
    active: true,
    allergens: <String>[],
    strictTraces: false,
    conditions: <String>['pregnancy'],
    skinSensitivities: <String>['eczema_atopic'],
    medications: <String>[],
  ),
  HealthProfile(
    id: 'profile_leo',
    name: 'Léo',
    relation: 'Son · 6 yrs',
    active: true,
    allergens: <String>['egg', 'peanut'],
    strictTraces: true,
    conditions: <String>[],
    skinSensitivities: <String>[],
    medications: <String>[],
  ),
  HealthProfile(
    id: 'profile_paul',
    name: 'Paul',
    relation: 'Father',
    active: true,
    allergens: <String>[],
    strictTraces: false,
    conditions: <String>[],
    skinSensitivities: <String>[],
    medications: <String>['statins'],
  ),
];

/// Individual dish definition attached to a [ScanMode.menu] demo preset.
class SampleMenuDish {
  const SampleMenuDish({
    required this.dishName,
    required this.rawText,
    this.translatedText,
  });

  final String dishName;
  final String rawText;
  final String? translatedText;
}

/// Reusable demo scan input preset that can be re-evaluated dynamically
/// against any modified set of family [HealthProfile]s.
class SampleScanPreset {
  const SampleScanPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.mode,
    required this.productName,
    required this.brand,
    required this.category,
    required this.detectedLang,
    required this.rawText,
    this.translatedText,
    required this.ocrConfidence,
    required this.alternatives,
    required this.source,
    this.menuDishes = const <SampleMenuDish>[],
  });

  final String id;
  final String title;
  final String subtitle;
  final ScanMode mode;
  final String productName;
  final String brand;
  final String category;
  final String detectedLang;
  final String rawText;
  final String? translatedText;
  final double ocrConfidence;
  final List<SafeAlternative> alternatives;
  final String source;
  final List<SampleMenuDish> menuDishes;

  ScanResult evaluateFor(List<HealthProfile> profiles) {
    final ScanResult base = LabelIqSafetyEngine.evaluateIngredients(
      id: id,
      mode: mode,
      productName: productName,
      brand: brand,
      category: category,
      detectedLang: detectedLang,
      rawText: rawText,
      translatedText: translatedText,
      ocrConfidence: ocrConfidence,
      profiles: profiles,
      alternatives: alternatives,
      source: source,
    );

    if (menuDishes.isEmpty) {
      return base;
    }

    final List<MenuDishVerdict> evaluatedDishes = menuDishes.map((
      SampleMenuDish dish,
    ) {
      final ScanResult dishScan = LabelIqSafetyEngine.evaluateIngredients(
        id: '${id}_${dish.dishName}',
        mode: ScanMode.menu,
        productName: dish.dishName,
        brand: brand,
        category: category,
        detectedLang: detectedLang,
        rawText: dish.rawText,
        translatedText: dish.translatedText,
        ocrConfidence: ocrConfidence,
        profiles: profiles,
        source: source,
      );
      return MenuDishVerdict(
        dishName: dish.dishName,
        rawText: dish.rawText,
        translatedText: dish.translatedText,
        ingredients: dishScan.ingredients,
        verdict: dishScan.overallVerdict,
        profileVerdicts: dishScan.profileVerdicts,
      );
    }).toList(growable: false);

    return base.copyWith(
      menuDishes: List<MenuDishVerdict>.unmodifiable(evaluatedDishes),
    );
  }
}

/// Four vivid real-world demo scenarios covering menu translation, INCI
/// cosmetic scanning, hidden food E-numbers, and drug-food interactions.
const List<SampleScanPreset> sampleScanPresets = <SampleScanPreset>[
  SampleScanPreset(
    id: 'demo_tokyo_menu',
    title: 'Tokyo Japanese Menu',
    subtitle: 'Menu OCR · 4 Dishes (2 Safe · 2 Risk)',
    mode: ScanMode.menu,
    productName: 'Tempura & Kitsune Udon Set',
    brand: 'Shinjuku Ramen-Tei (Tokyo)',
    category: 'Restaurant Menu',
    detectedLang: 'JA → EN',
    rawText:
        '天ぷらうどん定食：小麦粉、卵衣（たまご）、海老出汁（だし）、醤油、ごま油。アレルゲン注意：落花生（ピーナッツ）を含む製品と共通の設備で製造。',
    translatedText:
        'Wheat flour udon, tempura batter (egg), shrimp dashi broth, soy sauce, sesame oil. May contain: peanuts, crustaceans.',
    ocrConfidence: 0.91,
    menuDishes: <SampleMenuDish>[
      SampleMenuDish(
        dishName: 'Tempura & Kitsune Udon',
        rawText: '天ぷらうどん：小麦粉、卵衣（たまご）、海老出汁（だし）、醤油',
        translatedText:
            'Wheat flour udon, tempura batter (egg), shrimp dashi broth, soy sauce.',
      ),
      SampleMenuDish(
        dishName: 'Tantanmen Sesame & Peanut Ramen',
        rawText:
            '担々麺：小麦麺、ごま油、醤油。アレルゲン注意：落花生（ピーナッツ）を含む製品と共通の設備で製造。',
        translatedText:
            'Wheat noodles, sesame oil, soy sauce. May contain traces of peanuts.',
      ),
      SampleMenuDish(
        dishName: 'Shio Onigiri (Salted Rice Ball)',
        rawText: '塩おにぎり：国産白米、海塩、焼き海苔',
        translatedText: 'Steamed Japanese rice, sea salt, roasted nori seaweed.',
      ),
      SampleMenuDish(
        dishName: 'Yakitori Shio (Salt-Grilled Chicken)',
        rawText: '焼き鳥（塩）：鶏もも肉、海塩、長ねぎ',
        translatedText:
            'Salt-grilled chicken thigh, sea salt, charred scallion.',
      ),
    ],
    alternatives: <SafeAlternative>[
      SafeAlternative(
        name: 'Shio Onigiri (Salted Rice Ball)',
        brand: 'Traditional Menu Option',
        reason: 'Plain steamed rice & sea salt — free from egg, peanuts, and shellfish dashi.',
      ),
      SafeAlternative(
        name: 'Yakitori Shio (Salt-Grilled Chicken)',
        brand: 'Izakaya Grill Option',
        reason: 'Grilled with sea salt only (request no tare glaze and clean grill surface).',
      ),
    ],
    source: 'On-Device Menu OCR + Translation',
  ),
  SampleScanPreset(
    id: 'demo_sephora_serum',
    title: 'Sephora Pregnancy Serum',
    subtitle: 'INCI Label · Retinyl Palmitate & Parfum',
    mode: ScanMode.label,
    productName: 'Glow Renewal Night Serum',
    brand: 'Lumière Botanicals',
    category: 'Cosmetic · INCI',
    detectedLang: 'INCI / EN',
    rawText:
        'Ingredients: Aqua, Glycerin, Niacinamide, Caprylic/Capric Triglyceride, Retinyl Palmitate, Salicylic Acid, Tocopherol, Parfum, Linalool, Limonene, Phenoxyethanol.',
    ocrConfidence: 0.96,
    alternatives: <SafeAlternative>[
      SafeAlternative(
        name: 'Azelaic Acid 10% Soothing Serum',
        brand: 'DermaPure Lab',
        reason: 'Pregnancy-compatible brightener with zero retinoids, salicylic acid, or fragrance.',
      ),
      SafeAlternative(
        name: 'Ceramide Barrier Repair Cream',
        brand: 'AtopiCalm',
        reason: 'Fragrance-free, linalool-free formula designed for eczema-prone skin.',
      ),
    ],
    source: 'On-Device INCI Label OCR',
  ),
  SampleScanPreset(
    id: 'demo_family_biscuits',
    title: 'Family Biscuits (E1105)',
    subtitle: 'Barcode · Hidden Egg Lysozyme & Traces',
    mode: ScanMode.barcode,
    productName: 'Golden Butter Shortbread',
    brand: 'Biscuiterie du Moulin',
    category: 'Packaged Food',
    detectedLang: 'FR / EN',
    rawText:
        'Ingredients: Wheat flour, butter (milk), cane sugar, preservative: E1105 (lysozyme), sea salt, natural vanilla extract. May contain traces of peanuts and tree nuts.',
    ocrConfidence: 0.98,
    alternatives: <SafeAlternative>[
      SafeAlternative(
        name: 'Oat & Maple Crisp Biscuits',
        brand: 'FreeFrom Bakery',
        reason: 'Certified egg-free and peanut-free facility; no E1105 preservative.',
      ),
      SafeAlternative(
        name: 'Organic Rice & Cocoa Wafers',
        brand: 'SafeSnack Co.',
        reason: 'Top-14 allergen-free recipe suitable for strict trace households.',
      ),
    ],
    source: 'Verified Barcode Database',
  ),
  SampleScanPreset(
    id: 'demo_grapefruit_juice',
    title: 'Grapefruit Detox Juice',
    subtitle: 'Barcode · Statin CYP3A4 Interaction',
    mode: ScanMode.barcode,
    productName: 'Cold-Pressed Pink Citrus Detox',
    brand: 'Verda Press',
    category: 'Beverage',
    detectedLang: 'EN / FR',
    rawText:
        'Ingredients: Cold-pressed pink grapefruit juice (65%), apple juice, ginger root, lemon juice, turmeric extract.',
    ocrConfidence: 0.95,
    alternatives: <SafeAlternative>[
      SafeAlternative(
        name: 'Cold-Pressed Green Apple & Ginger',
        brand: 'Verda Press',
        reason: 'Zero grapefruit or pomelo — safe alongside CYP3A4 statin medications.',
      ),
      SafeAlternative(
        name: 'Organic Berry & Mint Infusion',
        brand: 'PurePress',
        reason: 'Antioxidant-rich citrus-free blend with no known drug interactions.',
      ),
    ],
    source: 'Verified Barcode Database',
  ),
];

/// Evaluates all 4 demo scenarios against the provided [profiles].
List<ScanResult> buildSampleScans(List<HealthProfile> profiles) {
  return sampleScanPresets
      .map((SampleScanPreset preset) => preset.evaluateFor(profiles))
      .toList(growable: false);
}

/// Pre-evaluated demo scans for the [defaultFamilyProfiles].
final List<ScanResult> sampleScans = List<ScanResult>.unmodifiable(
  buildSampleScans(defaultFamilyProfiles),
);

/// Default recall & reformulation alert feed surfaced on the Scanner workspace
/// until dismissed by the household.
final List<RecallAlert> defaultRecallAlerts = List<RecallAlert>.unmodifiable(
  <RecallAlert>[
    RecallAlert(
      id: 'recall_biscuits_reformulation_2026',
      productName: 'Golden Butter Shortbread',
      brand: 'Biscuiterie du Moulin',
      reason:
          'Recipe reformulated with undeclared egg lysozyme (E1105) and peanut trace cross-contact.',
      affectedLot: 'LOT-2026-49A',
      affectedRuleIds: const <String>['egg', 'peanut'],
      severity: VerdictLevel.danger,
      issuedAt: DateTime.utc(2026, 12, 29, 8, 30),
      isReformulation: true,
      source: 'RappelConso / FDA Alert Feed',
    ),
  ],
);
