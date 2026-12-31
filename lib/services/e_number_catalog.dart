/// Deterministic offline E-Number additive catalog (4 languages) and regex extractor.
library;

import 'package:flutter/foundation.dart' show immutable;

import '../core/l10n/app_l10n.dart';
import '../models/labeliq_models.dart';

/// Biological or industrial origin classification for a food additive.
enum AdditiveOrigin {
  animal,
  plant,
  synthetic,
  mineral,
  microbial;

  /// Localized human-readable origin label in [locale].
  String labelFor(AppLocale locale) {
    switch (this) {
      case AdditiveOrigin.animal:
        switch (locale) {
          case AppLocale.fr:
            return 'Animale';
          case AppLocale.en:
            return 'Animal';
          case AppLocale.es:
            return 'Animal';
          case AppLocale.de:
            return 'Tierisch';
        }
      case AdditiveOrigin.plant:
        switch (locale) {
          case AppLocale.fr:
            return 'Végétale';
          case AppLocale.en:
            return 'Plant';
          case AppLocale.es:
            return 'Vegetal';
          case AppLocale.de:
            return 'Pflanzlich';
        }
      case AdditiveOrigin.synthetic:
        switch (locale) {
          case AppLocale.fr:
            return 'Synthétique';
          case AppLocale.en:
            return 'Synthetic';
          case AppLocale.es:
            return 'Sintético';
          case AppLocale.de:
            return 'Synthetisch';
        }
      case AdditiveOrigin.mineral:
        switch (locale) {
          case AppLocale.fr:
            return 'Minérale';
          case AppLocale.en:
            return 'Mineral';
          case AppLocale.es:
            return 'Mineral';
          case AppLocale.de:
            return 'Mineralisch';
        }
      case AdditiveOrigin.microbial:
        switch (locale) {
          case AppLocale.fr:
            return 'Microbienne / Fermentation';
          case AppLocale.en:
            return 'Microbial / Fermentation';
          case AppLocale.es:
            return 'Microbiana / Fermentación';
          case AppLocale.de:
            return 'Mikrobiell / Fermentation';
        }
    }
  }
}

/// Immutable, multilingual clinical metadata record for an EU E-number additive.
@immutable
class ENumberEntry {
  const ENumberEntry({
    required this.code,
    required this.origin,
    required this.defaultRiskLevel,
    required this.names,
    required this.functions,
    required this.riskSummaries,
    this.linkedRuleIds = const <String>[],
    this.vegan = true,
    this.vegetarian = true,
  });

  /// Canonical E-number identifier (e.g. `E1105`, `E322`, `E150d`).
  final String code;

  /// Primary manufacturing or biological origin.
  final AdditiveOrigin origin;

  /// Baseline fail-safe clinical risk level for rapid triage.
  final VerdictLevel defaultRiskLevel;

  /// Localized additive names across FR, EN, ES, and DE.
  final Map<AppLocale, String> names;

  /// Localized technological role (e.g. Preservative, Emulsifier, Colorant).
  final Map<AppLocale, String> functions;

  /// Localized allergen, intolerance, and dietary risk explanation.
  final Map<AppLocale, String> riskSummaries;

  /// Matching rule IDs from `allergen_db.dart` (e.g. `egg`, `soy`, `sulfites`).
  final List<String> linkedRuleIds;

  /// Whether this additive is typically compatible with a vegan diet.
  final bool vegan;

  /// Whether this additive is typically compatible with a vegetarian diet.
  final bool vegetarian;

  /// Returns the localized additive name for [locale].
  String nameFor(AppLocale locale) =>
      names[locale] ?? names[AppLocale.en] ?? code;

  /// Returns the localized functional role for [locale].
  String functionFor(AppLocale locale) =>
      functions[locale] ?? functions[AppLocale.en] ?? '';

  /// Returns the localized allergen/intolerance risk summary for [locale].
  String riskSummaryFor(AppLocale locale) =>
      riskSummaries[locale] ?? riskSummaries[AppLocale.en] ?? '';
}

/// Offline deterministic catalog of critical E-numbers and regex extractor.
abstract final class ENumberCatalog {
  /// Matches standalone E-number tokens such as `E1105`, `E 224`, `E-621`, `e322`,
  /// or `E150d` while avoiding false matches inside ordinary words or 5-digit numbers.
  static final RegExp eNumberPattern = RegExp(
    r'(?<![A-Za-z0-9])[Ee][-\s]?(\d{3,4})([A-Za-z]?)(?![A-Za-z0-9])',
  );

  static final RegExp _exactCodePattern = RegExp(
    r'^[Ee][-\s]?(\d{3,4})([A-Za-z]?)$',
  );

  /// Normalizes a raw E-number token (e.g. `' e 1105 '` -> `'E1105'`,
  /// `'E-150D'` -> `'E150d'`), returning `null` if invalid.
  static String? normalizeCode(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final RegExpMatch? match = _exactCodePattern.firstMatch(trimmed);
    if (match == null) {
      return null;
    }
    final String digits = match.group(1)!;
    final String suffix = (match.group(2) ?? '').toLowerCase();
    return 'E$digits$suffix';
  }

  /// Extracts all unique normalized E-number codes present in [text]
  /// in order of first appearance.
  static List<String> extractCodes(String text) {
    if (text.trim().isEmpty) {
      return const <String>[];
    }
    final List<String> codes = <String>[];
    final Set<String> seen = <String>{};
    for (final RegExpMatch match in eNumberPattern.allMatches(text)) {
      final String digits = match.group(1)!;
      final String suffix = (match.group(2) ?? '').toLowerCase();
      final String canonical = 'E$digits$suffix';
      if (seen.add(canonical)) {
        codes.add(canonical);
      }
    }
    return List<String>.unmodifiable(codes);
  }

  /// Returns `true` when [text] contains at least one E-number token.
  static bool containsENumber(String text) => eNumberPattern.hasMatch(text);

  /// Looks up an [ENumberEntry] by raw or canonical [code] (case-insensitive).
  static ENumberEntry? lookup(String code) {
    final String? normalized = normalizeCode(code);
    if (normalized == null) {
      return null;
    }
    return entriesByCode[normalized];
  }

  /// Extracts all recognized [ENumberEntry] items referenced in [text]
  /// in order of first appearance.
  static List<ENumberEntry> extractEntries(String text) {
    final List<String> codes = extractCodes(text);
    if (codes.isEmpty) {
      return const <ENumberEntry>[];
    }
    final List<ENumberEntry> results = <ENumberEntry>[];
    for (final String code in codes) {
      final ENumberEntry? entry = entriesByCode[code];
      if (entry != null) {
        results.add(entry);
      }
    }
    return List<ENumberEntry>.unmodifiable(results);
  }

  /// Master curated catalog of 56 critical E-number additives in FR, EN, ES, DE.
  static const List<ENumberEntry> entries = <ENumberEntry>[
    // ── Critical Hidden Allergen Derivatives ────────────────────────────────
    ENumberEntry(
      code: 'E1105',
      origin: AdditiveOrigin.animal,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['egg'],
      vegan: false,
      vegetarian: true,
      names: <AppLocale, String>{
        AppLocale.fr: 'Lysozyme (blanc d’œuf)',
        AppLocale.en: 'Lysozyme (Egg White Protein)',
        AppLocale.es: 'Lisozima (clara de huevo)',
        AppLocale.de: 'Lysozym (Hühnereiweiß)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur antimicrobien',
        AppLocale.en: 'Antimicrobial Preservative',
        AppLocale.es: 'Conservante antimicrobiano',
        AppLocale.de: 'Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Extrait du blanc d’œuf de poule. Risque anaphylactique élevé en cas d’allergie à l’œuf (fromages affinés, vins, biscuits).',
        AppLocale.en:
            'Derived from hen egg white. High anaphylaxis risk for egg-allergic individuals (aged cheeses, wines, baked goods).',
        AppLocale.es:
            'Derivado de la clara de huevo. Riesgo elevado de anafilaxia en alérgicos al huevo (quesos curados, vinos, repostería).',
        AppLocale.de:
            'Aus Hühnereiweiß gewonnen. Hohes Anaphylaxierisiko bei Ei-Allergie (Hartkäse, Wein, Backwaren).',
      },
    ),
    ENumberEntry(
      code: 'E322',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['soy', 'egg'],
      vegan: true,
      vegetarian: true,
      names: <AppLocale, String>{
        AppLocale.fr: 'Lécithines (soja, tournesol ou œuf)',
        AppLocale.en: 'Lecithins (Soy, Sunflower, or Egg)',
        AppLocale.es: 'Lecitinas (soja, girasol o huevo)',
        AppLocale.de: 'Lecithine (Soja, Sonnenblume oder Ei)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Émulsifiant & antioxydant',
        AppLocale.en: 'Emulsifier & Antioxidant',
        AppLocale.es: 'Emulgente y antioxidante',
        AppLocale.de: 'Emulgator & Antioxidationsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Généralement issue du soja, parfois du jaune d’œuf ou du tournesol. Vérifiez la source botanique ou animale sur l’étiquette.',
        AppLocale.en:
            'Commonly derived from soy, occasionally from egg yolk or sunflower. Verify source species on packaging.',
        AppLocale.es:
            'Generalmente derivada de la soja, a veces de yema de huevo o girasol. Verifique el origen en la etiqueta.',
        AppLocale.de:
            'Meist aus Soja, teils aus Eigelb oder Sonnenblumen gewonnen. Herkunft auf der Verpackung prüfen.',
      },
    ),
    ENumberEntry(
      code: 'E306',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['soy'],
      vegan: true,
      vegetarian: true,
      names: <AppLocale, String>{
        AppLocale.fr: 'Extrait riche en tocophérols (Vitamine E)',
        AppLocale.en: 'Tocopherol-Rich Extract (Vitamin E)',
        AppLocale.es: 'Extracto rico en tocoferoles (Vitamina E)',
        AppLocale.de: 'Stark tocopherolhaltige Extrakte (Vitamin E)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Antioxydant naturel',
        AppLocale.en: 'Natural Antioxidant',
        AppLocale.es: 'Antioxidante natural',
        AppLocale.de: 'Antioxidationsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Souvent extrait d’huile de soja raffinée. Prudence en cas d’allergie sévère au soja non raffiné.',
        AppLocale.en:
            'Frequently extracted from soybean oil. Use caution if strictly avoiding all soy-derived fractions.',
        AppLocale.es:
            'Frecuentemente extraído del aceite de soja. Precaución en alergias severas a la soja.',
        AppLocale.de:
            'Häufig aus Sojaöl gewonnen. Vorsicht bei strenger Sojaallergie.',
      },
    ),
    ENumberEntry(
      code: 'E307',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['soy'],
      vegan: true,
      vegetarian: true,
      names: <AppLocale, String>{
        AppLocale.fr: 'Alpha-tocophérol',
        AppLocale.en: 'Alpha-Tocopherol',
        AppLocale.es: 'Alfa-tocoferol',
        AppLocale.de: 'Alpha-Tocopherol',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Antioxydant',
        AppLocale.en: 'Antioxidant',
        AppLocale.es: 'Antioxidante',
        AppLocale.de: 'Antioxidationsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Forme synthétique ou issue d’huiles végétales (dont soja). Généralement bien toléré sauf hypersensibilité au soja.',
        AppLocale.en:
            'Synthetic or vegetable-oil derived (including soy). Usually tolerated unless ultra-sensitive to soy.',
        AppLocale.es:
            'De síntesis o aceites vegetales (incluida la soja). Precaución solo en alergia extrema a la soja.',
        AppLocale.de:
            'Synthetisch oder aus Pflanzenölen (u. a. Soja). Bei extremer Sojaallergie prüfen.',
      },
    ),

    // ── Sulfites (EU-14 Allergen Group: E220–E228) ───────────────────────────
    ENumberEntry(
      code: 'E220',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Dioxyde de soufre (anhydride sulfureux)',
        AppLocale.en: 'Sulfur Dioxide',
        AppLocale.es: 'Dióxido de azufre',
        AppLocale.de: 'Schwefeldioxid',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur & antioxydant (sulfites)',
        AppLocale.en: 'Preservative & Antioxidant (Sulfite)',
        AppLocale.es: 'Conservante y antioxidante (sulfito)',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Allergène majeur à déclaration obligatoire (>10 mg/kg). Peut déclencher bronchospasme, asthme ou urticaire.',
        AppLocale.en:
            'Mandatory EU-14 allergen (>10 mg/kg). Can trigger asthma attacks, bronchospasm, or pseudo-allergic reactions.',
        AppLocale.es:
            'Alérgeno obligatorio (>10 mg/kg). Puede provocar crisis asmáticas o broncoespasmo en personas sensibles.',
        AppLocale.de:
            'Deklarationspflichtiges Allergen (>10 mg/kg). Kann Asthmaanfälle oder Unverträglichkeiten auslösen.',
      },
    ),
    ENumberEntry(
      code: 'E221',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Sulfite de sodium',
        AppLocale.en: 'Sodium Sulfite',
        AppLocale.es: 'Sulfito de sodio',
        AppLocale.de: 'Natriumsulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur (sulfites)',
        AppLocale.en: 'Preservative (Sulfite)',
        AppLocale.es: 'Conservante (sulfito)',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Sel de sulfite à éviter strictement en cas d’intolérance aux sulfites ou d’asthme sensible au SO₂.',
        AppLocale.en:
            'Sulfite salt; avoid strictly with sulfite sensitivity or sulfite-triggered asthma.',
        AppLocale.es:
            'Sal de sulfito; evitar estrictamente en caso de alergia o sensibilidad a los sulfitos.',
        AppLocale.de:
            'Sulfitsalz; bei Sulfitunverträglichkeit oder sulfitbedingtem Asthma strikt meiden.',
      },
    ),
    ENumberEntry(
      code: 'E222',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Bisulfite de sodium (hydrogénosulfite)',
        AppLocale.en: 'Sodium Bisulfite',
        AppLocale.es: 'Bisulfito de sodio',
        AppLocale.de: 'Natriumhydrogensulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur & agent de blanchiment',
        AppLocale.en: 'Preservative & Bleaching Agent',
        AppLocale.es: 'Conservante y blanqueante',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Libère du dioxyde de soufre ; dégrade la vitamine B1 et peut provoquer des crises respiratoires chez l’asthmatique.',
        AppLocale.en:
            'Sulfite compound releasing SO₂; degrades vitamin B1 and can provoke respiratory distress in sensitive individuals.',
        AppLocale.es:
            'Compuesto sulfito que libera SO₂ y puede desencadenar reacciones respiratorias graves.',
        AppLocale.de:
            'Setzt Schwefeldioxid frei; kann bei Empfindlichen Atemwegsreaktionen auslösen.',
      },
    ),
    ENumberEntry(
      code: 'E223',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Métabisulfite de sodium',
        AppLocale.en: 'Sodium Metabisulfite',
        AppLocale.es: 'Metabisulfito de sodio',
        AppLocale.de: 'Natriummetabisulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur & antioxydant (sulfites)',
        AppLocale.en: 'Preservative & Antioxidant (Sulfite)',
        AppLocale.es: 'Conservante y antioxidante (sulfito)',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Fréquent dans les crevettes, fruits secs, biscuits et vins. Risque élevé de réaction aux sulfites.',
        AppLocale.en:
            'Common in crustaceans, dried fruit, wines, and dough conditioners. High sulfite reaction risk.',
        AppLocale.es:
            'Frecuente en mariscos, frutas desecadas y vinos. Riesgo alto de reacción a sulfitos.',
        AppLocale.de:
            'Häufig in Krustentieren, Trockenfrüchten und Wein. Hohes Sulfit-Reaktionsrisiko.',
      },
    ),
    ENumberEntry(
      code: 'E224',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Métabisulfite de potassium',
        AppLocale.en: 'Potassium Metabisulfite',
        AppLocale.es: 'Metabisulfito de potasio',
        AppLocale.de: 'Kaliummetabisulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur œnologique (sulfites)',
        AppLocale.en: 'Preservative & Antioxidant (Sulfite)',
        AppLocale.es: 'Conservante enológico (sulfito)',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Sulfite très utilisé dans le vin, le vinaigre et les jus. À éviter en cas de sensibilité aux sulfites.',
        AppLocale.en:
            'Widely used in wine, vinegar, and concentrated juices. Avoid strictly for sulfite-sensitive individuals.',
        AppLocale.es:
            'Muy usado en vinos, vinagres y zumos. Evitar en caso de sensibilidad a los sulfitos.',
        AppLocale.de:
            'Häufig in Wein, Essig und Säften. Bei Sulfitunverträglichkeit strikt meiden.',
      },
    ),
    ENumberEntry(
      code: 'E225',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Sulfite de potassium',
        AppLocale.en: 'Potassium Sulfite',
        AppLocale.es: 'Sulfito de potasio',
        AppLocale.de: 'Kaliumsulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur (sulfites)',
        AppLocale.en: 'Preservative (Sulfite)',
        AppLocale.es: 'Conservante (sulfito)',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Appartient au groupe réglementé des sulfites (E220–E228). Peut provoquer asthme et céphalées.',
        AppLocale.en:
            'Part of the regulated sulfites group (E220–E228). May trigger asthma or intolerance symptoms.',
        AppLocale.es:
            'Pertenece al grupo regulado de sulfitos (E220–E228). Puede causar asma o intolerancia.',
        AppLocale.de:
            'Teil der regulierten Sulfitgruppe (E220–E228). Kann Asthma oder Unverträglichkeiten auslösen.',
      },
    ),
    ENumberEntry(
      code: 'E226',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Sulfite de calcium',
        AppLocale.en: 'Calcium Sulfite',
        AppLocale.es: 'Sulfito de calcio',
        AppLocale.de: 'Calciumsulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur & affermissant (sulfites)',
        AppLocale.en: 'Preservative & Firming Agent (Sulfite)',
        AppLocale.es: 'Conservante y endurecedor (sulfito)',
        AppLocale.de: 'Konservierungsstoff & Festigungsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Sulfite utilisé dans les cidres, bières et conserves végétales. Risque allergénique identique aux autres sulfites.',
        AppLocale.en:
            'Sulfite preservative used in cider, beer, and canned produce. Carries full sulfite allergen risk.',
        AppLocale.es:
            'Sulfito usado en sidras, cervezas y conservas. Mismo riesgo alergénico que el resto de sulfitos.',
        AppLocale.de:
            'Sulfit in Apfelwein, Bier und Konserven. Gleiches Allergierisiko wie andere Sulfite.',
      },
    ),
    ENumberEntry(
      code: 'E227',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Bisulfite de calcium',
        AppLocale.en: 'Calcium Hydrogen Sulfite',
        AppLocale.es: 'Bisulfito de calcio',
        AppLocale.de: 'Calciumhydrogensulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur (sulfites)',
        AppLocale.en: 'Preservative (Sulfite)',
        AppLocale.es: 'Conservante (sulfito)',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Agent conservateur soufré (E220–E228) à éviter chez les personnes sensibles aux sulfites.',
        AppLocale.en:
            'Sulfur-based preservative (E220–E228) to avoid with sulfite allergy or asthma.',
        AppLocale.es:
            'Conservante sulfurado (E220–E228) contraindicado en sensibilidad a sulfitos.',
        AppLocale.de:
            'Schwefelhaltiger Konservierungsstoff (E220–E228), bei Sulfitallergie meiden.',
      },
    ),
    ENumberEntry(
      code: 'E228',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Bisulfite de potassium',
        AppLocale.en: 'Potassium Hydrogen Sulfite',
        AppLocale.es: 'Bisulfito de potasio',
        AppLocale.de: 'Kaliumhydrogensulfit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur (sulfites)',
        AppLocale.en: 'Preservative (Sulfite)',
        AppLocale.es: 'Conservante (sulfito)',
        AppLocale.de: 'Konservierungsstoff (Sulfit)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Sulfite de potassium utilisé dans les vins et jus de raisin. Déclaration obligatoire dès 10 mg/kg.',
        AppLocale.en:
            'Potassium sulfite used in winemaking and grape juices. Mandatory allergen declaration >=10 mg/kg.',
        AppLocale.es:
            'Sulfito de potasio usado en vinos y zumos de uva. Declaración obligatoria >=10 mg/kg.',
        AppLocale.de:
            'Kaliumsulfit für Wein und Traubensaft. Kennzeichnungspflichtig ab 10 mg/kg.',
      },
    ),

    // ── Animal / Insect-Derived & Dietary Flags ─────────────────────────────
    ENumberEntry(
      code: 'E120',
      origin: AdditiveOrigin.animal,
      defaultRiskLevel: VerdictLevel.caution,
      vegan: false,
      vegetarian: false,
      names: <AppLocale, String>{
        AppLocale.fr: 'Cochenille / Acide carminique (Carmin)',
        AppLocale.en: 'Cochineal / Carminic Acid (Carmine)',
        AppLocale.es: 'Cochinilla / Ácido carmínico (Carmín)',
        AppLocale.de: 'Echtes Karmin / Karminsäure',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant rouge d’origine animale',
        AppLocale.en: 'Animal-Derived Red Colorant',
        AppLocale.es: 'Colorante rojo de origen animal',
        AppLocale.de: 'Roter Farbstoff tierischen Ursprungs',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Extrait de cochenilles. Non végan/végétarien ; de rares réactions anaphylactiques sévères et cas d’hyperactivité sont rapportés.',
        AppLocale.en:
            'Extracted from scale insects. Not vegan/vegetarian; rare severe IgE anaphylaxis and hypersensitivity reactions documented.',
        AppLocale.es:
            'Extraído de insectos cochinilla. No apto para veganos/vegetarianos; se han descrito reacciones alérgicas graves.',
        AppLocale.de:
            'Aus Schildläusen gewonnen. Nicht vegan/vegetarisch; seltene schwere allergische Reaktionen möglich.',
      },
    ),
    ENumberEntry(
      code: 'E904',
      origin: AdditiveOrigin.animal,
      defaultRiskLevel: VerdictLevel.caution,
      vegan: false,
      vegetarian: false,
      names: <AppLocale, String>{
        AppLocale.fr: 'Gomme-laque (Shellac)',
        AppLocale.en: 'Shellac',
        AppLocale.es: 'Goma laca',
        AppLocale.de: 'Schellack',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Agent d’enrobage / glaçage',
        AppLocale.en: 'Glazing & Coating Agent',
        AppLocale.es: 'Agente de recubrimiento',
        AppLocale.de: 'Überzugsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Résine sécrétée par l’insecte Kerria lacca (confiseries, agrumes, comprimés). Non végan ; rares sensibilisations de contact.',
        AppLocale.en:
            'Resin secreted by the lac insect (confectionery, citrus wax, tablet coatings). Not vegan; rare contact sensitivity.',
        AppLocale.es:
            'Resina secretada por insectos (confitería, cítricos, comprimidos). No vegano; rara sensibilidad de contacto.',
        AppLocale.de:
            'Harz aus Lackschildläusen (Süßwaren, Zitrusfrüchte, Tabletten). Nicht vegan; seltene Kontaktallergie.',
      },
    ),
    ENumberEntry(
      code: 'E441',
      origin: AdditiveOrigin.animal,
      defaultRiskLevel: VerdictLevel.caution,
      vegan: false,
      vegetarian: false,
      names: <AppLocale, String>{
        AppLocale.fr: 'Gélatine alimentaire',
        AppLocale.en: 'Gelatin',
        AppLocale.es: 'Gelatina',
        AppLocale.de: 'Speisegelatine',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Gélifiant & stabilisant',
        AppLocale.en: 'Gelling & Stabilizing Agent',
        AppLocale.es: 'Gelificante y estabilizante',
        AppLocale.de: 'Geliermittel & Stabilisator',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Issu de collagène animal (porc, bœuf ou poisson). Non compatible végan/végétarien ; vérifier l’espèce en cas d’allergie au poisson.',
        AppLocale.en:
            'Derived from animal collagen (porcine, bovine, or fish). Not vegan/vegetarian; check species if fish-allergic.',
        AppLocale.es:
            'Obtenida de colágeno animal (cerdo, vacuno o pescado). No apta para veganos; vigilar origen en alergia al pescado.',
        AppLocale.de:
            'Aus tierischem Kollagen (Schwein, Rind oder Fisch). Nicht vegan; bei Fischallergie Ursprung prüfen.',
      },
    ),
    ENumberEntry(
      code: 'E901',
      origin: AdditiveOrigin.animal,
      defaultRiskLevel: VerdictLevel.caution,
      vegan: false,
      vegetarian: true,
      names: <AppLocale, String>{
        AppLocale.fr: 'Cire d’abeille blanche et jaune',
        AppLocale.en: 'Beeswax (White & Yellow)',
        AppLocale.es: 'Cera de abejas blanca y amarilla',
        AppLocale.de: 'Bienenwachs, weiß und gelb',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Agent d’enrobage',
        AppLocale.en: 'Glazing Agent',
        AppLocale.es: 'Agente de recubrimiento',
        AppLocale.de: 'Überzugsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'D’origine apicole (non végan). Peut contenir des traces de pollen ou propolis chez les sujets très sensibles.',
        AppLocale.en:
            'Produced by honeybees (not vegan). May carry trace pollen/propolis sensitizers for highly reactive individuals.',
        AppLocale.es:
            'Origen apícola (no vegano). Puede contener trazas de polen o propóleo en personas sensibles.',
        AppLocale.de:
            'Von Bienen produziert (nicht vegan). Kann bei starker Pollen-/Propolis-Allergie relevant sein.',
      },
    ),
    ENumberEntry(
      code: 'E920',
      origin: AdditiveOrigin.animal,
      defaultRiskLevel: VerdictLevel.caution,
      vegan: false,
      vegetarian: false,
      names: <AppLocale, String>{
        AppLocale.fr: 'L-cystéine',
        AppLocale.en: 'L-Cysteine',
        AppLocale.es: 'L-cisteína',
        AppLocale.de: 'L-Cystein',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Agent de traitement des farines',
        AppLocale.en: 'Flour Treatment Agent',
        AppLocale.es: 'Agente de tratamiento de la harina',
        AppLocale.de: 'Mehlbehandlungsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Acide aminé souvent issu de plumes/soies animales ou de fermentation microbienne. Prudence pour régimes végans/halal/casher.',
        AppLocale.en:
            'Amino acid historically sourced from animal keratin/feathers or microbial fermentation; verify origin if vegan.',
        AppLocale.es:
            'Aminoácido obtenido a menudo de queratina animal o fermentación; verificar origen en dietas veganas.',
        AppLocale.de:
            'Aminosäure, häufig aus tierischem Keratin oder Fermentation; Herkunft für vegane Ernährung prüfen.',
      },
    ),

    // ── Flavor Enhancers & Hypertension Triggers ────────────────────────────
    ENumberEntry(
      code: 'E621',
      origin: AdditiveOrigin.microbial,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['hypertension'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Glutamate monosodique (GMS / MSG)',
        AppLocale.en: 'Monosodium Glutamate (MSG)',
        AppLocale.es: 'Glutamato monosódico (GMS)',
        AppLocale.de: 'Mononatriumglutamat (MNG)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Exhausteur de goût',
        AppLocale.en: 'Flavor Enhancer',
        AppLocale.es: 'Potenciador del sabor',
        AppLocale.de: 'Geschmacksverstärker',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Apporte du sodium (hypertension) et peut provoquer des symptômes d’hypersensibilité (céphalées, bouffées de chaleur).',
        AppLocale.en:
            'Adds sodium load (hypertension watch) and may trigger sensitivity symptoms (headache, flushing) in reactive consumers.',
        AppLocale.es:
            'Aporta sodio (vigilancia en hipertensión) y puede causar cefaleas o rubor en personas sensibles.',
        AppLocale.de:
            'Erhöht die Natriumzufuhr (Bluthochdruck) und kann bei Empfindlichen Kopfschmerzen oder Hitzegefühl auslösen.',
      },
    ),
    ENumberEntry(
      code: 'E627',
      origin: AdditiveOrigin.microbial,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Guanylate disodique',
        AppLocale.en: 'Disodium Guanylate',
        AppLocale.es: 'Guanilato disódico',
        AppLocale.de: 'Dinatriumguanylat',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Exhausteur de goût (purines)',
        AppLocale.en: 'Flavor Enhancer (Purine)',
        AppLocale.es: 'Potenciador del sabor',
        AppLocale.de: 'Geschmacksverstärker',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Souvent associé au E621. Déconseillé en cas de goutte ou d’hyperuricémie en raison de sa teneur en purines.',
        AppLocale.en:
            'Frequently paired with MSG (E621). Purine-rich additive discouraged for gout or hyperuricemia management.',
        AppLocale.es:
            'Suele combinarse con E621. Rico en purinas; evitar en caso de gota o ácido úrico elevado.',
        AppLocale.de:
            'Oft mit E621 kombiniert. Purinhaltig; bei Gicht oder Hyperurikämie meiden.',
      },
    ),
    ENumberEntry(
      code: 'E631',
      origin: AdditiveOrigin.animal,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['fish'],
      vegan: false,
      vegetarian: false,
      names: <AppLocale, String>{
        AppLocale.fr: 'Inosinate disodique',
        AppLocale.en: 'Disodium Inosinate',
        AppLocale.es: 'Inosinato disódico',
        AppLocale.de: 'Dinatriuminosinat',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Exhausteur de goût',
        AppLocale.en: 'Flavor Enhancer',
        AppLocale.es: 'Potenciador del sabor',
        AppLocale.de: 'Geschmacksverstärker',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Peut être produit à partir de poisson ou de viande (non végan) ou par fermentation. Déconseillé en cas de goutte.',
        AppLocale.en:
            'May be sourced from fish or meat (non-vegan) or fermentation. Avoid with gout and check source if fish-allergic.',
        AppLocale.es:
            'Puede proceder de pescado, carne o fermentación. Evitar en gota y comprobar origen si hay alergia al pescado.',
        AppLocale.de:
            'Kann aus Fisch/Fleisch oder Fermentation stammen. Bei Gicht meiden und bei Fischallergie Herkunft prüfen.',
      },
    ),

    // ── Azo Dyes & Critical Colorants (EU Hyperactivity Warning) ─────────────
    ENumberEntry(
      code: 'E102',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Tartrazine',
        AppLocale.en: 'Tartrazine (FD&C Yellow 5)',
        AppLocale.es: 'Tartrazina',
        AppLocale.de: 'Tartrazin',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant azoïque jaune',
        AppLocale.en: 'Synthetic Azo Yellow Colorant',
        AppLocale.es: 'Colorante azoico amarillo',
        AppLocale.de: 'Synthetischer Azofarbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Colorant azoïque (mention UE hyperactivité chez l’enfant). Peut déclencher urticaire ou asthme chez les sujets sensibles à l’aspirine.',
        AppLocale.en:
            'Azo dye carrying EU child-activity warning. Associated with pseudo-allergic urticaria and aspirin cross-sensitivity.',
        AppLocale.es:
            'Colorante azoico con advertencia UE infantil. Puede desencadenar urticaria o asma en sensibles a la aspirina.',
        AppLocale.de:
            'Azofarbstoff (EU-Warnhinweis für Kinder). Kann bei ASS-Unverträglichkeit Nesselsucht oder Asthma auslösen.',
      },
    ),
    ENumberEntry(
      code: 'E104',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Jaune de quinoléine',
        AppLocale.en: 'Quinoline Yellow',
        AppLocale.es: 'Amarillo de quinoleína',
        AppLocale.de: 'Chinolingelb',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant synthétique jaune',
        AppLocale.en: 'Synthetic Yellow Colorant',
        AppLocale.es: 'Colorante sintético amarillo',
        AppLocale.de: 'Synthetischer Farbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Fait partie des colorants à avertissement UE sur l’attention et l’activité chez l’enfant ; rare hypersensibilité cutanée.',
        AppLocale.en:
            'Carries EU warning on child attention and activity; occasional cutaneous hypersensitivity reported.',
        AppLocale.es:
            'Incluye advertencia UE sobre actividad y atención infantil; raras reacciones cutáneas.',
        AppLocale.de:
            'Trägt EU-Warnhinweis zu Aktivität und Aufmerksamkeit bei Kindern; seltene Hautreaktionen.',
      },
    ),
    ENumberEntry(
      code: 'E110',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Jaune orangé S (Sunset Yellow FCF)',
        AppLocale.en: 'Sunset Yellow FCF (FD&C Yellow 6)',
        AppLocale.es: 'Amarillo ocaso FCF',
        AppLocale.de: 'Gelborange S',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant azoïque orange',
        AppLocale.en: 'Synthetic Azo Orange Colorant',
        AppLocale.es: 'Colorante azoico naranja',
        AppLocale.de: 'Synthetischer Azofarbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Colorant azoïque (avertissement UE enfants). À éviter chez les enfants et les personnes intolérantes aux salicylates.',
        AppLocale.en:
            'Azo dye with EU child warning. Caution advised for children and salicylate-sensitive consumers.',
        AppLocale.es:
            'Colorante azoico con advertencia UE infantil. Precaución en niños e intolerantes a salicilatos.',
        AppLocale.de:
            'Azofarbstoff mit EU-Kinderhinweis. Vorsicht bei Salicylat-Unverträglichkeit.',
      },
    ),
    ENumberEntry(
      code: 'E122',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Azorubine / Carmoisine',
        AppLocale.en: 'Azorubine (Carmoisine)',
        AppLocale.es: 'Azorrubina / Carmoisina',
        AppLocale.de: 'Azorubin',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant azoïque rouge',
        AppLocale.en: 'Synthetic Azo Red Colorant',
        AppLocale.es: 'Colorante azoico rojo',
        AppLocale.de: 'Synthetischer Azofarbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Colorant azoïque soumis à l’avertissement UE d’hyperactivité infantile ; peut déclencher de l’urticaire.',
        AppLocale.en:
            'Azo colorant subject to EU child-activity warning; can provoke intolerance reactions in sensitive individuals.',
        AppLocale.es:
            'Colorante azoico sujeto a advertencia UE infantil; posibles reacciones de intolerancia.',
        AppLocale.de:
            'Azofarbstoff mit EU-Warnhinweis für Kinder; kann Unverträglichkeiten auslösen.',
      },
    ),
    ENumberEntry(
      code: 'E124',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Ponceau 4R (Rouge cochenille A)',
        AppLocale.en: 'Ponceau 4R (Cochineal Red A)',
        AppLocale.es: 'Ponceau 4R (Rojo cochinilla A)',
        AppLocale.de: 'Cochenillerot A (Ponceau 4R)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant azoïque rouge',
        AppLocale.en: 'Synthetic Azo Red Colorant',
        AppLocale.es: 'Colorante azoico rojo',
        AppLocale.de: 'Synthetischer Azofarbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Colorant synthétique (non issu d’insecte malgré son nom). Mention UE enfants ; risque d’histaminolibération.',
        AppLocale.en:
            'Synthetic azo dye (not insect-derived despite name). EU child warning; potential histamine-release reaction.',
        AppLocale.es:
            'Colorante azoico sintético (no animal). Advertencia UE infantil; posible liberación de histamina.',
        AppLocale.de:
            'Synthetischer Azofarbstoff (nicht tierisch). EU-Kinderhinweis; mögliche Pseudoallergie.',
      },
    ),
    ENumberEntry(
      code: 'E129',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Rouge Allura AC',
        AppLocale.en: 'Allura Red AC (FD&C Red 40)',
        AppLocale.es: 'Rojo Allura AC',
        AppLocale.de: 'Allurarot AC',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant azoïque rouge',
        AppLocale.en: 'Synthetic Azo Red Colorant',
        AppLocale.es: 'Colorante azoico rojo',
        AppLocale.de: 'Synthetischer Azofarbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Sixième colorant du groupe Southampton (avertissement UE hyperactivité infantile). Prudence chez les enfants.',
        AppLocale.en:
            'Southampton Six azo dye carrying EU child-attention warning. Caution advised for children.',
        AppLocale.es:
            'Colorante azoico con advertencia UE sobre hiperactividad infantil.',
        AppLocale.de:
            'Azofarbstoff mit EU-Warnhinweis zu Aufmerksamkeit und Aktivität bei Kindern.',
      },
    ),
    ENumberEntry(
      code: 'E133',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Bleu brillant FCF',
        AppLocale.en: 'Brilliant Blue FCF (FD&C Blue 1)',
        AppLocale.es: 'Azul brillante FCF',
        AppLocale.de: 'Brillantblau FCF',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant synthétique bleu',
        AppLocale.en: 'Synthetic Blue Colorant',
        AppLocale.es: 'Colorante sintético azul',
        AppLocale.de: 'Synthetischer blauer Farbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Colorant dérivé du pétrole faiblement absorbé, mais de rares réactions allergiques chez des personnes asthmatiques ont été décrites.',
        AppLocale.en:
            'Synthetic triarylmethane dye; poorly absorbed, though rare hypersensitivity in asthmatic patients is reported.',
        AppLocale.es:
            'Colorante sintético; baja absorción aunque se han descrito raras reacciones en asmáticos.',
        AppLocale.de:
            'Synthetischer Farbstoff; selten Unverträglichkeiten bei Asthmatikern beschrieben.',
      },
    ),
    ENumberEntry(
      code: 'E150d',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['sulfites'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Caramel au sulfite d’ammonium',
        AppLocale.en: 'Sulfite Ammonia Caramel',
        AppLocale.es: 'Caramelo de sulfito amónico',
        AppLocale.de: 'Ammonsulfit-Zuckerkulör',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant caramel (colas, sauces)',
        AppLocale.en: 'Caramel Colorant (Colas, Sauces)',
        AppLocale.es: 'Colorante caramelo',
        AppLocale.de: 'Zuckerkulör-Farbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Fabriqué avec des composés soufrés et ammoniacaux (traces potentielles de 4-MEI et sulfites résiduels).',
        AppLocale.en:
            'Produced with sulfite and ammonium compounds; watch for residual sulfite sensitivity and 4-MEI exposure.',
        AppLocale.es:
            'Elaborado con sulfitos y amonio; vigilar sensibilidad a sulfitos residuales.',
        AppLocale.de:
            'Mit Sulfit- und Ammoniumverbindungen hergestellt; auf Restsulfite achten.',
      },
    ),
    ENumberEntry(
      code: 'E160b',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Rocou / Bixine / Norbixine (Annatto)',
        AppLocale.en: 'Annatto / Bixin / Norbixin',
        AppLocale.es: 'Bija / Annatto / Bixina',
        AppLocale.de: 'Annatto / Bixin / Norbixin',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant naturel jaune-orangé',
        AppLocale.en: 'Natural Yellow-Orange Colorant',
        AppLocale.es: 'Colorante natural amarillo-naranja',
        AppLocale.de: 'Natürlicher Farbstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Colorant végétal issu de graines de Bixa orellana. Rare cause d’urticaire ou d’anaphylaxie alimentaire.',
        AppLocale.en:
            'Plant seed extract (fromages, butter, snacks). Uncommon but documented trigger of urticaria and food anaphylaxis.',
        AppLocale.es:
            'Extracto vegetal natural. Causa poco frecuente pero documentada de urticaria o anafilaxia.',
        AppLocale.de:
            'Pflanzlicher Farbstoff. Seltener Auslöser von Nesselsucht oder allergischen Reaktionen.',
      },
    ),
    ENumberEntry(
      code: 'E171',
      origin: AdditiveOrigin.mineral,
      defaultRiskLevel: VerdictLevel.danger,
      names: <AppLocale, String>{
        AppLocale.fr: 'Dioxyde de titane',
        AppLocale.en: 'Titanium Dioxide',
        AppLocale.es: 'Dióxido de titanio',
        AppLocale.de: 'Titandioxid',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Colorant blanc opacifiant (interdit UE alimentaire)',
        AppLocale.en: 'White Opacifier Colorant (EU Food Ban)',
        AppLocale.es: 'Colorante blanco opacificante (prohibido UE)',
        AppLocale.de: 'Weißes Pigment (EU-Lebensmittelverbot)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Interdit dans l’alimentation dans l’Union européenne depuis 2022 (inquiétudes génotoxiques sur nanoparticules).',
        AppLocale.en:
            'Banned as a food additive in the EU since 2022 due to nanoparticle genotoxicity concerns (still seen in some imports/cosmetics).',
        AppLocale.es:
            'Prohibido en alimentos en la UE desde 2022 por preocupación genotóxica de sus nanopartículas.',
        AppLocale.de:
            'Seit 2022 in der EU als Lebensmittelzusatzstoff verboten (Bedenken wegen Nanopartikeln).',
      },
    ),

    // ── Preservatives: Benzoates, Sorbates & Nitrites ───────────────────────
    ENumberEntry(
      code: 'E200',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Acide sorbique',
        AppLocale.en: 'Sorbic Acid',
        AppLocale.es: 'Ácido sórbico',
        AppLocale.de: 'Sorbinsäure',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur antifongique',
        AppLocale.en: 'Antifungal Preservative',
        AppLocale.es: 'Conservante antifúngico',
        AppLocale.de: 'Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Généralement bien toléré ; peut provoquer de légères irritations périorales chez les peaux atopiques sensibles.',
        AppLocale.en:
            'Generally low risk; may cause mild perioral contact irritation in sensitive or atopic skin.',
        AppLocale.es:
            'Generalmente bien tolerado; puede causar irritación leve de contacto en pieles atópicas.',
        AppLocale.de:
            'Meist gut verträglich; kann bei empfindlicher Haut leichte Reizungen verursachen.',
      },
    ),
    ENumberEntry(
      code: 'E202',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Sorbate de potassium',
        AppLocale.en: 'Potassium Sorbate',
        AppLocale.es: 'Sorbato de potasio',
        AppLocale.de: 'Kaliumsorbat',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur',
        AppLocale.en: 'Preservative',
        AppLocale.es: 'Conservante',
        AppLocale.de: 'Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Conservateur très courant ; rares réactions de pseudo-allergie ou dermite de contact.',
        AppLocale.en:
            'Widely used preservative; rare contact dermatitis or non-IgE hypersensitivity in reactive users.',
        AppLocale.es:
            'Conservante común; raras reacciones de dermatitis de contacto.',
        AppLocale.de:
            'Weit verbreiteter Konservierungsstoff; selten Kontaktdermatitis.',
      },
    ),
    ENumberEntry(
      code: 'E210',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Acide benzoïque',
        AppLocale.en: 'Benzoic Acid',
        AppLocale.es: 'Ácido benzoico',
        AppLocale.de: 'Benzoesäure',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur antimicrobien',
        AppLocale.en: 'Antimicrobial Preservative',
        AppLocale.es: 'Conservante antimicrobiano',
        AppLocale.de: 'Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Peut provoquer urticaire, asthme ou réactions croisées chez les personnes intolérantes aux salicylates (aspirine).',
        AppLocale.en:
            'Can trigger pseudo-allergic hives or asthma flares in salicylate/aspirin-sensitive individuals.',
        AppLocale.es:
            'Puede causar urticaria o asma en personas sensibles a los salicilatos (aspirina).',
        AppLocale.de:
            'Kann bei Salicylat-/Aspirin-Unverträglichkeit Nesselsucht oder Asthma auslösen.',
      },
    ),
    ENumberEntry(
      code: 'E211',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['hypertension'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Benzoate de sodium',
        AppLocale.en: 'Sodium Benzoate',
        AppLocale.es: 'Benzoato de sodio',
        AppLocale.de: 'Natriumbenzoat',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur (boissons, sauces)',
        AppLocale.en: 'Preservative (Beverages, Condiments)',
        AppLocale.es: 'Conservante (bebidas, salsas)',
        AppLocale.de: 'Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Surveillance sodium/hypertension ; peut libérer des traces de benzène en présence de vitamine C (E300) et irriter l’asthmatique.',
        AppLocale.en:
            'Sodium watch for hypertension; linked to mild pseudo-allergic flares and benzene trace risk when paired with ascorbic acid.',
        AppLocale.es:
            'Aporta sodio; puede provocar reacciones en asmáticos o sensibles a benzoatos.',
        AppLocale.de:
            'Natriumquelle (Bluthochdruck); mögliche Unverträglichkeit bei Asthmatikern.',
      },
    ),
    ENumberEntry(
      code: 'E249',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      names: <AppLocale, String>{
        AppLocale.fr: 'Nitrite de potassium',
        AppLocale.en: 'Potassium Nitrite',
        AppLocale.es: 'Nitrito de potasio',
        AppLocale.de: 'Kaliumnitrit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur des charcuteries',
        AppLocale.en: 'Curing Preservative',
        AppLocale.es: 'Conservante de embutidos',
        AppLocale.de: 'Pökelstoff / Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Sel nitrité (charcuteries) : favorise la formation de nitrosamines cancérogènes. À limiter strictement, notamment pendant la grossesse.',
        AppLocale.en:
            'Curing nitrite linked to carcinogenic nitrosamine formation during digestion or high-heat cooking. Avoid in pregnancy/pediatrics.',
        AppLocale.es:
            'Nitrito curante asociado a la formación de nitrosaminas. Limitar especialmente en embarazo y niños.',
        AppLocale.de:
            'Pökelstoff mit Risiko der Nitrosaminbildung. Besonders in der Schwangerschaft meiden.',
      },
    ),
    ENumberEntry(
      code: 'E250',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      names: <AppLocale, String>{
        AppLocale.fr: 'Nitrite de sodium',
        AppLocale.en: 'Sodium Nitrite',
        AppLocale.es: 'Nitrito de sodio',
        AppLocale.de: 'Natriumnitrit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur & fixateur de couleur (charcuterie)',
        AppLocale.en: 'Curing Preservative & Color Fixative',
        AppLocale.es: 'Conservante y fijador de color',
        AppLocale.de: 'Nitritpökelsalz',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Précurseur de nitrosamines classé à risque élevé pour le côlon ; fortement déconseillé chez l’enfant et la femme enceinte.',
        AppLocale.en:
            'Forms nitrosamines associated with colorectal cancer risk; strongly discouraged for infants and during pregnancy.',
        AppLocale.es:
            'Precursor de nitrosaminas asociado a riesgo digestivo; desaconsejado en embarazo e infancia.',
        AppLocale.de:
            'Vorstufe krebserregender Nitrosamine; für Schwangere und Kleinkinder nicht empfohlen.',
      },
    ),
    ENumberEntry(
      code: 'E251',
      origin: AdditiveOrigin.mineral,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Nitrate de sodium',
        AppLocale.en: 'Sodium Nitrate',
        AppLocale.es: 'Nitrato de sodio',
        AppLocale.de: 'Natriumnitrat',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur (viandes, fromages)',
        AppLocale.en: 'Preservative (Cured Meats, Cheese)',
        AppLocale.es: 'Conservante (carnes, quesos)',
        AppLocale.de: 'Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Se transforme partiellement en nitrites dans l’organisme. À modérer, surtout chez le nourrisson.',
        AppLocale.en:
            'Partially converts into nitrites in the body. Limit intake, particularly for infants and pregnancy.',
        AppLocale.es:
            'Se convierte parcialmente en nitritos en el organismo. Moderar su consumo.',
        AppLocale.de:
            'Wird im Körper teilweise in Nitrit umgewandelt. Zufuhr begrenzen.',
      },
    ),
    ENumberEntry(
      code: 'E252',
      origin: AdditiveOrigin.mineral,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Nitrate de potassium (salpêtre)',
        AppLocale.en: 'Potassium Nitrate (Saltpeter)',
        AppLocale.es: 'Nitrato de potasio',
        AppLocale.de: 'Kaliumnitrat',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Conservateur',
        AppLocale.en: 'Curing Preservative',
        AppLocale.es: 'Conservante',
        AppLocale.de: 'Konservierungsstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Peut être réduit en nitrites par la flore buccale/digestive. À limiter en grossesse et alimentation infantile.',
        AppLocale.en:
            'Can reduce to nitrites in saliva/gut; restrict during pregnancy and infant feeding.',
        AppLocale.es:
            'Puede reducirse a nitritos en el organismo; limitar en embarazo y niños.',
        AppLocale.de:
            'Kann zu Nitrit reduziert werden; in Schwangerschaft und bei Kindern einschränken.',
      },
    ),

    // ── Synthetic & Natural Antioxidants ────────────────────────────────────
    ENumberEntry(
      code: 'E300',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.safe,
      names: <AppLocale, String>{
        AppLocale.fr: 'Acide ascorbique (Vitamine C)',
        AppLocale.en: 'Ascorbic Acid (Vitamin C)',
        AppLocale.es: 'Ácido ascórbico (Vitamina C)',
        AppLocale.de: 'Ascorbinsäure (Vitamin C)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Antioxydant & correcteur d’acidité',
        AppLocale.en: 'Antioxidant & Acidity Regulator',
        AppLocale.es: 'Antioxidante y regulador de acidez',
        AppLocale.de: 'Antioxidationsmittel (Vitamin C)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Vitamine C hydrosoluble reconnue sûre sans potentiel allergène connu aux doses alimentaires.',
        AppLocale.en:
            'Water-soluble Vitamin C; broadly safe with no known allergenicity at food-grade levels.',
        AppLocale.es:
            'Vitamina C segura sin potencial alergénico conocido en dosis alimentarias.',
        AppLocale.de:
            'Wasserlösliches Vitamin C; unbedenklich ohne bekanntes Allergiepotenzial.',
      },
    ),
    ENumberEntry(
      code: 'E319',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Butylhydroquinone tertiaire (TBHQ)',
        AppLocale.en: 'Tertiary Butylhydroquinone (TBHQ)',
        AppLocale.es: 'Terbutilhidroquinona (TBHQ)',
        AppLocale.de: 'Tertiär-Butylhydrochinon (TBHQ)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Antioxydant synthétique des graisses',
        AppLocale.en: 'Synthetic Lipid Antioxidant',
        AppLocale.es: 'Antioxidante sintético para grasas',
        AppLocale.de: 'Synthetisches Antioxidationsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Antioxydant pétrochimique controversé pour l’immunité et les réactions de sensibilité cutanée à forte dose.',
        AppLocale.en:
            'Synthetic phenolic antioxidant flagged for potential immune/cellular stress concerns at high cumulative intake.',
        AppLocale.es:
            'Antioxidante sintético bajo vigilancia por posible impacto inmunitario en ingestas elevadas.',
        AppLocale.de:
            'Synthetisches Antioxidans; bei hoher Gesamtaufnahme umstritten.',
      },
    ),
    ENumberEntry(
      code: 'E320',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      names: <AppLocale, String>{
        AppLocale.fr: 'Butylhydroxyanisol (BHA)',
        AppLocale.en: 'Butylated Hydroxyanisole (BHA)',
        AppLocale.es: 'Butilhidroxianisol (BHA)',
        AppLocale.de: 'Butylhydroxyanisol (BHA)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Antioxydant synthétique',
        AppLocale.en: 'Synthetic Antioxidant',
        AppLocale.es: 'Antioxidante sintético',
        AppLocale.de: 'Synthetisches Antioxidationsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Perturbateur endocrinien suspecté et cancérogène possible (CIRC 2B). À éviter, notamment durant la grossesse.',
        AppLocale.en:
            'Suspected endocrine disruptor and IARC Group 2B possible carcinogen. Avoid especially during pregnancy.',
        AppLocale.es:
            'Sospechoso de disruptor endocrino y posible carcinógeno (IARC 2B). Evitar en embarazo.',
        AppLocale.de:
            'Verdacht auf endokrine Disruption und IARC 2B-Einstufung. In der Schwangerschaft meiden.',
      },
    ),
    ENumberEntry(
      code: 'E321',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Butylhydroxytoluène (BHT)',
        AppLocale.en: 'Butylated Hydroxytoluene (BHT)',
        AppLocale.es: 'Butilhidroxitolueno (BHT)',
        AppLocale.de: 'Butylhydroxytoluol (BHT)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Antioxydant synthétique',
        AppLocale.en: 'Synthetic Antioxidant',
        AppLocale.es: 'Antioxidante sintético',
        AppLocale.de: 'Synthetisches Antioxidationsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Suspecté de perturbation endocrinienne et de sensibilisation cutanée ; privilégier les tocophérols naturels sans soja.',
        AppLocale.en:
            'Suspected endocrine-active synthetic antioxidant and occasional skin sensitizer.',
        AppLocale.es:
            'Antioxidante sintético bajo sospecha de disrupción endocrina y sensibilización cutánea.',
        AppLocale.de:
            'Synthetisches Antioxidans mit Verdacht auf hormonelle Aktivität.',
      },
    ),
    ENumberEntry(
      code: 'E330',
      origin: AdditiveOrigin.microbial,
      defaultRiskLevel: VerdictLevel.safe,
      names: <AppLocale, String>{
        AppLocale.fr: 'Acide citrique',
        AppLocale.en: 'Citric Acid',
        AppLocale.es: 'Ácido cítrico',
        AppLocale.de: 'Citronensäure',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Acidifiant & antioxydant',
        AppLocale.en: 'Acidulant & Antioxidant',
        AppLocale.es: 'Acidulante y antioxidante',
        AppLocale.de: 'Säuerungsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Sûr pour la quasi-totalité des profils (sans lien avec l’allergie aux agrumes car produit par fermentation).',
        AppLocale.en:
            'Generally safe; produced via microbial fermentation and does not contain citrus fruit proteins.',
        AppLocale.es:
            'Seguro para la mayoría de perfiles; producido por fermentación sin proteínas de cítricos.',
        AppLocale.de:
            'Unbedenklich; durch Fermentation hergestellt, enthält keine Zitrusproteine.',
      },
    ),

    // ── Thickeners, Gums & Emulsifiers ──────────────────────────────────────
    ENumberEntry(
      code: 'E407',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Carraghénanes',
        AppLocale.en: 'Carrageenan',
        AppLocale.es: 'Carragenanos',
        AppLocale.de: 'Carrageen',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Épaississant & gélifiant (algues rouges)',
        AppLocale.en: 'Red-Seaweed Thickener & Gelling Agent',
        AppLocale.es: 'Espesante y gelificante (algas rojas)',
        AppLocale.de: 'Verdickungs- & Geliermittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Extrait d’algues rouges. Peut provoquer inconfort intestinal ou inflammation digestive chez les profils sensibles.',
        AppLocale.en:
            'Red seaweed hydrocolloid; linked to gastrointestinal irritation in sensitive digestive profiles.',
        AppLocale.es:
            'Extracto de algas rojas; puede causar molestias digestivas en personas sensibles.',
        AppLocale.de:
            'Rotalgen-Extrakt; kann bei empfindlichem Darm Verdauungsbeschwerden fördern.',
      },
    ),
    ENumberEntry(
      code: 'E412',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Gomme de guar',
        AppLocale.en: 'Guar Gum',
        AppLocale.es: 'Goma guar',
        AppLocale.de: 'Guarkernmehl',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Épaississant végétal (légumineuse)',
        AppLocale.en: 'Legume-Derived Thickener',
        AppLocale.es: 'Espesante vegetal (leguminosa)',
        AppLocale.de: 'Pflanzliches Verdickungsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Issue de graine de légumineuse (Cyamopsis). Rares réactions croisées possibles avec l’arachide ou le soja.',
        AppLocale.en:
            'Derived from guar legume seeds. Rare cross-reactivity possible in severe legume/peanut/soy allergy.',
        AppLocale.es:
            'Derivada de semilla leguminosa; rara reactividad cruzada en alérgicos severos a legumbres.',
        AppLocale.de:
            'Aus Hülsenfrucht-Samen; seltene Kreuzreaktion bei starker Hülsenfrucht-Allergie möglich.',
      },
    ),
    ENumberEntry(
      code: 'E414',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.safe,
      names: <AppLocale, String>{
        AppLocale.fr: 'Gomme d’acacia (gomme arabique)',
        AppLocale.en: 'Acacia Gum (Gum Arabic)',
        AppLocale.es: 'Goma arábiga (goma de acacia)',
        AppLocale.de: 'Gummi arabicum',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Épaississant & stabilisant naturel',
        AppLocale.en: 'Natural Thickener & Stabilizer',
        AppLocale.es: 'Espesante y estabilizante natural',
        AppLocale.de: 'Natürliches Verdickungsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Fibre soluble d’acacia bien tolérée ; rares allergies professionnelles par inhalation de poudre brute.',
        AppLocale.en:
            'Soluble tree-sap fiber well tolerated orally; rare occupational dust sensitivity only.',
        AppLocale.es:
            'Fibra soluble bien tolerada por vía oral; alergia alimentaria muy rara.',
        AppLocale.de:
            'Lösliches Pflanzenharz, oral sehr gut verträglich.',
      },
    ),
    ENumberEntry(
      code: 'E415',
      origin: AdditiveOrigin.microbial,
      defaultRiskLevel: VerdictLevel.safe,
      names: <AppLocale, String>{
        AppLocale.fr: 'Gomme xanthane',
        AppLocale.en: 'Xanthan Gum',
        AppLocale.es: 'Goma xantana',
        AppLocale.de: 'Xanthan',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Épaississant & stabilisant',
        AppLocale.en: 'Thickener & Stabilizer',
        AppLocale.es: 'Espesante y estabilizante',
        AppLocale.de: 'Verdickungsmittel',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Polysaccharide fermenté sans gluten ; de rares traces du milieu de culture (maïs/soja/blé) sont possibles chez les allergiques extrêmes.',
        AppLocale.en:
            'Gluten-free fermented polysaccharide; check manufacturer if ultra-sensitive to corn/soy/wheat fermentation media.',
        AppLocale.es:
            'Polisacárido sin gluten; verificar en alergias extremas a sustratos de maíz o soja.',
        AppLocale.de:
            'Glutenfreies Verdickungsmittel; bei extremer Mais-/Sojaallergie Nährmedium prüfen.',
      },
    ),
    ENumberEntry(
      code: 'E433',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Polysorbate 80',
        AppLocale.en: 'Polysorbate 80',
        AppLocale.es: 'Polisorbato 80',
        AppLocale.de: 'Polysorbat 80',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Émulsifiant synthétique',
        AppLocale.en: 'Synthetic Emulsifier',
        AppLocale.es: 'Emulgente sintético',
        AppLocale.de: 'Synthetischer Emulgator',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Émulsifiant synthétique susceptible d’altérer la barrière muqueuse intestinale à forte exposition ; rares réactions d’hypersensibilité.',
        AppLocale.en:
            'Synthetic emulsifier under review for gut-barrier impact; rare non-IgE hypersensitivity reactions reported.',
        AppLocale.es:
            'Emulgente sintético bajo estudio por su impacto en la barrera intestinal.',
        AppLocale.de:
            'Synthetischer Emulgator; möglicher Einfluss auf die Darmbarriere bei hoher Zufuhr.',
      },
    ),
    ENumberEntry(
      code: 'E471',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      vegan: false,
      vegetarian: false,
      names: <AppLocale, String>{
        AppLocale.fr: 'Mono- et diglycérides d’acides gras',
        AppLocale.en: 'Mono- and Diglycerides of Fatty Acids',
        AppLocale.es: 'Monoglicéridos y diglicéridos de ácidos grasos',
        AppLocale.de: 'Mono- und Diglyceride von Speisefettsäuren',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Émulsifiant',
        AppLocale.en: 'Emulsifier',
        AppLocale.es: 'Emulgente',
        AppLocale.de: 'Emulgator',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Origine végétale (palme, colza) ou animale (suif/porc) rarement précisée. Vérifiez la certification végane/halal.',
        AppLocale.en:
            'Can be produced from plant oils or animal fats; origin is often undisclosed without vegan/halal certification.',
        AppLocale.es:
            'Puede proceder de aceites vegetales o grasas animales; verificar certificación vegana.',
        AppLocale.de:
            'Pflanzlichen oder tierischen Ursprungs; ohne Kennzeichnung für Veganer unklar.',
      },
    ),
    ENumberEntry(
      code: 'E472e',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['soy'],
      vegan: false,
      vegetarian: false,
      names: <AppLocale, String>{
        AppLocale.fr: 'Esters mono- et diacétyltartriques (DATEM)',
        AppLocale.en: 'DATEM (Diacetyl Tartaric Acid Esters)',
        AppLocale.es: 'Ésteres diacetiltartáricos (DATEM)',
        AppLocale.de: 'Diacetylweinsäureester (DATEM)',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Émulsifiant boulanger',
        AppLocale.en: 'Bakery Emulsifier',
        AppLocale.es: 'Emulgente de panadería',
        AppLocale.de: 'Back-Emulgator',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Fréquent dans les pains industriels ; peut dériver d’huile de soja ou de graisses animales non précisées.',
        AppLocale.en:
            'Common dough conditioner; fatty-acid source may derive from soy oil or animal fats.',
        AppLocale.es:
            'Emulgente habitual en panadería; puede proceder de aceite de soja o grasas animales.',
        AppLocale.de:
            'Back-Emulgator; Fettsäuren können aus Sojaöl oder tierischen Fetten stammen.',
      },
    ),

    // ── Sweeteners & Polyols ────────────────────────────────────────────────
    ENumberEntry(
      code: 'E950',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Acésulfame-K (acésulfame potassium)',
        AppLocale.en: 'Acesulfame Potassium (Ace-K)',
        AppLocale.es: 'Acesulfamo K',
        AppLocale.de: 'Acesulfam K',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Édulcorant intense',
        AppLocale.en: 'Artificial High-Intensity Sweetener',
        AppLocale.es: 'Edulcorante intenso',
        AppLocale.de: 'Süßstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Édulcorant de synthèse sans allergène majeur, mais déconseillé à forte dose chez le jeune enfant et la femme enceinte.',
        AppLocale.en:
            'Zero-calorie synthetic sweetener; no major allergen link, though moderation is advised in pregnancy and pediatrics.',
        AppLocale.es:
            'Edulcorante sintético sin alérgenos mayores; moderar en embarazo e infancia.',
        AppLocale.de:
            'Synthetischer Süßstoff; in Schwangerschaft und bei Kindern zurückhaltend konsumieren.',
      },
    ),
    ENumberEntry(
      code: 'E951',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.danger,
      names: <AppLocale, String>{
        AppLocale.fr: 'Aspartame',
        AppLocale.en: 'Aspartame',
        AppLocale.es: 'Aspartamo',
        AppLocale.de: 'Aspartam',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Édulcorant intense (source de phénylalanine)',
        AppLocale.en: 'Artificial Sweetener (Phenylalanine Source)',
        AppLocale.es: 'Edulcorante intenso (fuente de fenilalanina)',
        AppLocale.de: 'Süßstoff (enthält Phenylalanin)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Contre-indiqué en cas de phénylcétonurie (PCU) ; classé IARC 2B et déconseillé durant la grossesse.',
        AppLocale.en:
            'Contraindicated for phenylketonuria (PKU); IARC Group 2B review and discouraged during pregnancy.',
        AppLocale.es:
            'Contraindicado en fenilcetonuria (FCU); desaconsejado en embarazo.',
        AppLocale.de:
            'Kontraindiziert bei Phenylketonurie (PKU); in der Schwangerschaft nicht empfohlen.',
      },
    ),
    ENumberEntry(
      code: 'E954',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Saccharine et sels',
        AppLocale.en: 'Saccharin & Its Salts',
        AppLocale.es: 'Sacarina y sus sales',
        AppLocale.de: 'Saccharin und seine Salze',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Édulcorant de synthèse',
        AppLocale.en: 'Synthetic Sweetener',
        AppLocale.es: 'Edulcorante sintético',
        AppLocale.de: 'Süßstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Dérivé sulfonamide ; rares réactions croisées possibles en cas d’allergie sévère aux sulfamides et traversée placentaire.',
        AppLocale.en:
            'Sulfonamide derivative; rare cross-reaction with sulfa-drug allergy and crosses placenta during pregnancy.',
        AppLocale.es:
            'Derivado sulfonamida; rara reacción cruzada con sulfamidas y atraviesa la placenta.',
        AppLocale.de:
            'Sulfonamid-Derivat; plazentagängig und bei Sulfonamidallergie mit Vorsicht zu genießen.',
      },
    ),
    ENumberEntry(
      code: 'E955',
      origin: AdditiveOrigin.synthetic,
      defaultRiskLevel: VerdictLevel.caution,
      names: <AppLocale, String>{
        AppLocale.fr: 'Sucralose',
        AppLocale.en: 'Sucralose',
        AppLocale.es: 'Sucralosa',
        AppLocale.de: 'Sucralose',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Édulcorant chloré intense',
        AppLocale.en: 'Chlorinated Artificial Sweetener',
        AppLocale.es: 'Edulcorante clorado intenso',
        AppLocale.de: 'Synthetischer Süßstoff',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Ne pas chauffer à haute température (formation possible de chloropropanols) ; impact potentiel sur le microbiote.',
        AppLocale.en:
            'Avoid high-heat baking (may form chloropropanols); potential gut microbiome sensitivity.',
        AppLocale.es:
            'Evitar horneado a alta temperatura; posible impacto en la microbiota intestinal.',
        AppLocale.de:
            'Nicht stark erhitzen; möglicher Einfluss auf das Darmmikrobiom.',
      },
    ),
    ENumberEntry(
      code: 'E965',
      origin: AdditiveOrigin.plant,
      defaultRiskLevel: VerdictLevel.caution,
      linkedRuleIds: <String>['diabetes'],
      names: <AppLocale, String>{
        AppLocale.fr: 'Maltitol',
        AppLocale.en: 'Maltitol',
        AppLocale.es: 'Maltitol',
        AppLocale.de: 'Maltit',
      },
      functions: <AppLocale, String>{
        AppLocale.fr: 'Édulcorant de charge (polyol)',
        AppLocale.en: 'Sugar Alcohol Sweetener (Polyol)',
        AppLocale.es: 'Polialcohol edulcorante',
        AppLocale.de: 'Zuckeraustauschstoff (Polyol)',
      },
      riskSummaries: <AppLocale, String>{
        AppLocale.fr:
            'Polyol issu d’amidon (blé ou maïs, sans gluten résiduel). Index glycémique modéré (~35) et effet laxatif à forte dose.',
        AppLocale.en:
            'Starch-derived polyol; carries moderate glycemic impact (~35 GI) and osmotic laxative effect in excess.',
        AppLocale.es:
            'Poliol con índice glucémico moderado (~35) y efecto laxante en exceso.',
        AppLocale.de:
            'Zuckeralkohol mit moderatem glykämischem Index (~35); kann abführend wirken.',
      },
    ),
  ];

  /// O(1) lookup table indexed by canonical code (e.g. `E1105`, `E150d`).
  static final Map<String, ENumberEntry> entriesByCode =
      Map<String, ENumberEntry>.unmodifiable(<String, ENumberEntry>{
    for (final ENumberEntry entry in entries) entry.code: entry,
  });
}
