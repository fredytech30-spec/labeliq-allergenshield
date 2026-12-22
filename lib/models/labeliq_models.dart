/// Core immutable domain models for LabelIQ (AllergenShield).
library;

/// Four-state deterministic safety verdict.
///
/// The engine never returns [VerdictLevel.safe] when OCR confidence is below
/// the fail-safe threshold (0.85) or when no ingredients can be verified.
enum VerdictLevel {
  safe,
  caution,
  danger,
  unverified,
}

/// Supported input scan modalities.
enum ScanMode {
  barcode,
  label,
  menu,
}

/// Classification of a triggered safety rule.
enum TriggerCategory {
  allergen,
  trace,
  cosmetic,
  medication,
  condition,
}

/// Individual family member health & safety profile.
class HealthProfile {
  const HealthProfile({
    required this.id,
    required this.name,
    required this.relation,
    this.active = true,
    this.allergens = const <String>[],
    this.strictTraces = false,
    this.conditions = const <String>[],
    this.skinSensitivities = const <String>[],
    this.medications = const <String>[],
  });

  final String id;
  final String name;
  final String relation;
  final bool active;
  final List<String> allergens;
  final bool strictTraces;
  final List<String> conditions;
  final List<String> skinSensitivities;
  final List<String> medications;

  HealthProfile copyWith({
    String? id,
    String? name,
    String? relation,
    bool? active,
    List<String>? allergens,
    bool? strictTraces,
    List<String>? conditions,
    List<String>? skinSensitivities,
    List<String>? medications,
  }) {
    return HealthProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      active: active ?? this.active,
      allergens: allergens ?? this.allergens,
      strictTraces: strictTraces ?? this.strictTraces,
      conditions: conditions ?? this.conditions,
      skinSensitivities: skinSensitivities ?? this.skinSensitivities,
      medications: medications ?? this.medications,
    );
  }
}

/// Specific deterministic rule match found in an ingredient or trace list.
class TriggeredRule {
  const TriggeredRule({
    required this.ruleId,
    required this.category,
    required this.matchedIngredient,
    required this.label,
    required this.explanation,
    required this.isDanger,
  });

  final String ruleId;
  final TriggerCategory category;
  final String matchedIngredient;
  final String label;
  final String explanation;
  final bool isDanger;
}

/// Evaluated safety verdict for a single [HealthProfile].
class ProfileVerdict {
  const ProfileVerdict({
    required this.profileId,
    required this.profileName,
    required this.verdict,
    required this.triggers,
  });

  final String profileId;
  final String profileName;
  final VerdictLevel verdict;
  final List<TriggeredRule> triggers;
}

/// Curated safer product recommendation when a scan triggers a warning.
class SafeAlternative {
  const SafeAlternative({
    required this.name,
    required this.brand,
    required this.reason,
  });

  final String name;
  final String brand;
  final String reason;
}

/// Complete immutable output of a LabelIQ scan evaluation.
class ScanResult {
  const ScanResult({
    required this.id,
    required this.timestamp,
    required this.mode,
    required this.productName,
    required this.brand,
    required this.category,
    required this.detectedLang,
    required this.rawText,
    this.translatedText,
    required this.ingredients,
    required this.mayContain,
    required this.ocrConfidence,
    required this.overallVerdict,
    required this.profileVerdicts,
    required this.alternatives,
    required this.source,
  });

  final String id;
  final DateTime timestamp;
  final ScanMode mode;
  final String productName;
  final String brand;
  final String category;
  final String detectedLang;
  final String rawText;
  final String? translatedText;
  final List<String> ingredients;
  final List<String> mayContain;
  final double ocrConfidence;
  final VerdictLevel overallVerdict;
  final List<ProfileVerdict> profileVerdicts;
  final List<SafeAlternative> alternatives;
  final String source;
}
