/// Core immutable domain models for LabelIQ (AllergenShield).
library;

import 'package:flutter/foundation.dart' show immutable;

/// Four-state deterministic safety verdict.
///
/// The engine never returns [VerdictLevel.safe] when OCR confidence is below
/// the fail-safe threshold (0.85) or when no ingredients can be verified.
enum VerdictLevel {
  safe,
  caution,
  danger,
  unverified;

  /// Serializes this verdict level to its canonical string identifier.
  String toJson() => name;

  /// Parses a serialized [VerdictLevel], failing safe to [fallback].
  static VerdictLevel fromJson(
    Object? raw, {
    VerdictLevel fallback = VerdictLevel.unverified,
  }) {
    final String? normalized = _normalizeEnumToken(raw);
    if (normalized == null) {
      return fallback;
    }
    for (final VerdictLevel value in VerdictLevel.values) {
      if (value.name == normalized) {
        return value;
      }
    }
    return fallback;
  }
}

/// Supported input scan modalities.
enum ScanMode {
  barcode,
  label,
  menu;

  /// Serializes this scan mode to its canonical string identifier.
  String toJson() => name;

  /// Parses a serialized [ScanMode], defaulting to [fallback].
  static ScanMode fromJson(
    Object? raw, {
    ScanMode fallback = ScanMode.label,
  }) {
    final String? normalized = _normalizeEnumToken(raw);
    if (normalized == null) {
      return fallback;
    }
    for (final ScanMode value in ScanMode.values) {
      if (value.name == normalized) {
        return value;
      }
    }
    return fallback;
  }
}

/// Classification of a triggered safety rule.
enum TriggerCategory {
  allergen,
  trace,
  cosmetic,
  medication,
  condition,
  custom;

  /// Serializes this trigger category to its canonical string identifier.
  String toJson() => name;

  /// Parses a serialized [TriggerCategory], defaulting to [fallback].
  static TriggerCategory fromJson(
    Object? raw, {
    TriggerCategory fallback = TriggerCategory.allergen,
  }) {
    final String? normalized = _normalizeEnumToken(raw);
    if (normalized == null) {
      return fallback;
    }
    for (final TriggerCategory value in TriggerCategory.values) {
      if (value.name == normalized) {
        return value;
      }
    }
    return fallback;
  }
}

/// Severity assigned to a user-defined [CustomRule] blacklist entry.
enum CustomRuleSeverity {
  danger,
  caution;

  /// Whether matching this rule triggers a hard [VerdictLevel.danger].
  bool get isDanger => this == CustomRuleSeverity.danger;

  /// Serializes this severity to its canonical string identifier.
  String toJson() => name;

  /// Parses a serialized [CustomRuleSeverity], failing safe to [fallback].
  static CustomRuleSeverity fromJson(
    Object? raw, {
    CustomRuleSeverity fallback = CustomRuleSeverity.danger,
  }) {
    final String? normalized = _normalizeEnumToken(raw);
    if (normalized == null) {
      return fallback;
    }
    for (final CustomRuleSeverity value in CustomRuleSeverity.values) {
      if (value.name == normalized) {
        return value;
      }
    }
    return fallback;
  }
}

/// User-defined ingredient or additive blacklist rule attached to a profile.
@immutable
class CustomRule {
  const CustomRule({
    required this.id,
    required this.keyword,
    this.severity = CustomRuleSeverity.danger,
    this.note,
    this.enabled = true,
  });

  /// Deserializes a [CustomRule] from JSON.
  factory CustomRule.fromJson(Map<String, dynamic> json) {
    final String keyword = _readRequiredString(json, 'keyword');
    final String id = _readOptionalString(
      json,
      'id',
      fallback: 'custom_${keyword.toLowerCase()}',
    );
    return CustomRule(
      id: id,
      keyword: keyword,
      severity: CustomRuleSeverity.fromJson(json['severity']),
      note: _readNullableString(json, 'note'),
      enabled: _readBool(json, 'enabled', fallback: true),
    );
  }

  final String id;
  final String keyword;
  final CustomRuleSeverity severity;
  final String? note;
  final bool enabled;

  /// Returns an updated copy of this [CustomRule].
  CustomRule copyWith({
    String? id,
    String? keyword,
    CustomRuleSeverity? severity,
    String? note,
    bool clearNote = false,
    bool? enabled,
  }) {
    return CustomRule(
      id: id ?? this.id,
      keyword: keyword ?? this.keyword,
      severity: severity ?? this.severity,
      note: clearNote ? null : (note ?? this.note),
      enabled: enabled ?? this.enabled,
    );
  }

  /// Serializes this [CustomRule] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'keyword': keyword,
      'severity': severity.toJson(),
      if (note != null) 'note': note,
      'enabled': enabled,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CustomRule &&
        other.id == id &&
        other.keyword == keyword &&
        other.severity == severity &&
        other.note == note &&
        other.enabled == enabled;
  }

  @override
  int get hashCode => Object.hash(id, keyword, severity, note, enabled);
}

/// Individual family member health & safety profile.
@immutable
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
    this.customRules = const <CustomRule>[],
  });

  /// Deserializes a [HealthProfile] from JSON.
  factory HealthProfile.fromJson(Map<String, dynamic> json) {
    return HealthProfile(
      id: _readRequiredString(json, 'id'),
      name: _readRequiredString(json, 'name'),
      relation: _readOptionalString(json, 'relation'),
      active: _readBool(json, 'active', fallback: true),
      allergens: _readStringList(json, 'allergens'),
      strictTraces: _readBool(json, 'strictTraces', fallback: false),
      conditions: _readStringList(json, 'conditions'),
      skinSensitivities: _readStringList(json, 'skinSensitivities'),
      medications: _readStringList(json, 'medications'),
      customRules: _readObjectList<CustomRule>(
        json,
        'customRules',
        CustomRule.fromJson,
      ),
    );
  }

  final String id;
  final String name;
  final String relation;
  final bool active;
  final List<String> allergens;
  final bool strictTraces;
  final List<String> conditions;
  final List<String> skinSensitivities;
  final List<String> medications;
  final List<CustomRule> customRules;

  /// Returns an updated copy of this [HealthProfile].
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
    List<CustomRule>? customRules,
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
      customRules: customRules ?? this.customRules,
    );
  }

  /// Serializes this [HealthProfile] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'relation': relation,
      'active': active,
      'allergens': List<String>.unmodifiable(allergens),
      'strictTraces': strictTraces,
      'conditions': List<String>.unmodifiable(conditions),
      'skinSensitivities': List<String>.unmodifiable(skinSensitivities),
      'medications': List<String>.unmodifiable(medications),
      'customRules': customRules
          .map((CustomRule rule) => rule.toJson())
          .toList(growable: false),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is HealthProfile &&
        other.id == id &&
        other.name == name &&
        other.relation == relation &&
        other.active == active &&
        _listEquals(other.allergens, allergens) &&
        other.strictTraces == strictTraces &&
        _listEquals(other.conditions, conditions) &&
        _listEquals(other.skinSensitivities, skinSensitivities) &&
        _listEquals(other.medications, medications) &&
        _listEquals(other.customRules, customRules);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        relation,
        active,
        _listHash(allergens),
        strictTraces,
        _listHash(conditions),
        _listHash(skinSensitivities),
        _listHash(medications),
        _listHash(customRules),
      );
}

/// Specific deterministic rule match found in an ingredient or trace list.
@immutable
class TriggeredRule {
  const TriggeredRule({
    required this.ruleId,
    required this.category,
    required this.matchedIngredient,
    required this.label,
    required this.explanation,
    required this.isDanger,
  });

  /// Deserializes a [TriggeredRule] from JSON.
  factory TriggeredRule.fromJson(Map<String, dynamic> json) {
    return TriggeredRule(
      ruleId: _readRequiredString(json, 'ruleId'),
      category: TriggerCategory.fromJson(json['category']),
      matchedIngredient: _readRequiredString(json, 'matchedIngredient'),
      label: _readRequiredString(json, 'label'),
      explanation: _readOptionalString(json, 'explanation'),
      isDanger: _readBool(json, 'isDanger', fallback: true),
    );
  }

  final String ruleId;
  final TriggerCategory category;
  final String matchedIngredient;
  final String label;
  final String explanation;
  final bool isDanger;

  /// Returns an updated copy of this [TriggeredRule].
  TriggeredRule copyWith({
    String? ruleId,
    TriggerCategory? category,
    String? matchedIngredient,
    String? label,
    String? explanation,
    bool? isDanger,
  }) {
    return TriggeredRule(
      ruleId: ruleId ?? this.ruleId,
      category: category ?? this.category,
      matchedIngredient: matchedIngredient ?? this.matchedIngredient,
      label: label ?? this.label,
      explanation: explanation ?? this.explanation,
      isDanger: isDanger ?? this.isDanger,
    );
  }

  /// Serializes this [TriggeredRule] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'ruleId': ruleId,
      'category': category.toJson(),
      'matchedIngredient': matchedIngredient,
      'label': label,
      'explanation': explanation,
      'isDanger': isDanger,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is TriggeredRule &&
        other.ruleId == ruleId &&
        other.category == category &&
        other.matchedIngredient == matchedIngredient &&
        other.label == label &&
        other.explanation == explanation &&
        other.isDanger == isDanger;
  }

  @override
  int get hashCode => Object.hash(
        ruleId,
        category,
        matchedIngredient,
        label,
        explanation,
        isDanger,
      );
}

/// Evaluated safety verdict for a single [HealthProfile].
@immutable
class ProfileVerdict {
  const ProfileVerdict({
    required this.profileId,
    required this.profileName,
    required this.verdict,
    required this.triggers,
  });

  /// Deserializes a [ProfileVerdict] from JSON.
  factory ProfileVerdict.fromJson(Map<String, dynamic> json) {
    return ProfileVerdict(
      profileId: _readRequiredString(json, 'profileId'),
      profileName: _readRequiredString(json, 'profileName'),
      verdict: VerdictLevel.fromJson(json['verdict']),
      triggers: _readObjectList<TriggeredRule>(
        json,
        'triggers',
        TriggeredRule.fromJson,
      ),
    );
  }

  final String profileId;
  final String profileName;
  final VerdictLevel verdict;
  final List<TriggeredRule> triggers;

  /// Returns an updated copy of this [ProfileVerdict].
  ProfileVerdict copyWith({
    String? profileId,
    String? profileName,
    VerdictLevel? verdict,
    List<TriggeredRule>? triggers,
  }) {
    return ProfileVerdict(
      profileId: profileId ?? this.profileId,
      profileName: profileName ?? this.profileName,
      verdict: verdict ?? this.verdict,
      triggers: triggers ?? this.triggers,
    );
  }

  /// Serializes this [ProfileVerdict] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'profileId': profileId,
      'profileName': profileName,
      'verdict': verdict.toJson(),
      'triggers': triggers
          .map((TriggeredRule rule) => rule.toJson())
          .toList(growable: false),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ProfileVerdict &&
        other.profileId == profileId &&
        other.profileName == profileName &&
        other.verdict == verdict &&
        _listEquals(other.triggers, triggers);
  }

  @override
  int get hashCode => Object.hash(
        profileId,
        profileName,
        verdict,
        _listHash(triggers),
      );
}

/// Curated safer product recommendation when a scan triggers a warning.
@immutable
class SafeAlternative {
  const SafeAlternative({
    required this.name,
    required this.brand,
    required this.reason,
  });

  /// Deserializes a [SafeAlternative] from JSON.
  factory SafeAlternative.fromJson(Map<String, dynamic> json) {
    return SafeAlternative(
      name: _readRequiredString(json, 'name'),
      brand: _readOptionalString(json, 'brand'),
      reason: _readOptionalString(json, 'reason'),
    );
  }

  final String name;
  final String brand;
  final String reason;

  /// Returns an updated copy of this [SafeAlternative].
  SafeAlternative copyWith({
    String? name,
    String? brand,
    String? reason,
  }) {
    return SafeAlternative(
      name: name ?? this.name,
      brand: brand ?? this.brand,
      reason: reason ?? this.reason,
    );
  }

  /// Serializes this [SafeAlternative] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'brand': brand,
      'reason': reason,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SafeAlternative &&
        other.name == name &&
        other.brand == brand &&
        other.reason == reason;
  }

  @override
  int get hashCode => Object.hash(name, brand, reason);
}

/// Safety evaluation for an individual dish within a [ScanMode.menu] scan.
@immutable
class MenuDishVerdict {
  const MenuDishVerdict({
    required this.dishName,
    this.rawText = '',
    this.translatedText,
    this.ingredients = const <String>[],
    required this.verdict,
    this.profileVerdicts = const <ProfileVerdict>[],
  });

  /// Deserializes a [MenuDishVerdict] from JSON.
  factory MenuDishVerdict.fromJson(Map<String, dynamic> json) {
    return MenuDishVerdict(
      dishName: _readRequiredString(json, 'dishName'),
      rawText: _readOptionalString(json, 'rawText'),
      translatedText: _readNullableString(json, 'translatedText'),
      ingredients: _readStringList(json, 'ingredients'),
      verdict: VerdictLevel.fromJson(json['verdict']),
      profileVerdicts: _readObjectList<ProfileVerdict>(
        json,
        'profileVerdicts',
        ProfileVerdict.fromJson,
      ),
    );
  }

  final String dishName;
  final String rawText;
  final String? translatedText;
  final List<String> ingredients;
  final VerdictLevel verdict;
  final List<ProfileVerdict> profileVerdicts;

  /// Flattened list of all [TriggeredRule]s across [profileVerdicts].
  List<TriggeredRule> get triggers => List<TriggeredRule>.unmodifiable(
        profileVerdicts.expand((ProfileVerdict pv) => pv.triggers),
      );

  /// Returns an updated copy of this [MenuDishVerdict].
  MenuDishVerdict copyWith({
    String? dishName,
    String? rawText,
    String? translatedText,
    bool clearTranslatedText = false,
    List<String>? ingredients,
    VerdictLevel? verdict,
    List<ProfileVerdict>? profileVerdicts,
  }) {
    return MenuDishVerdict(
      dishName: dishName ?? this.dishName,
      rawText: rawText ?? this.rawText,
      translatedText: clearTranslatedText
          ? null
          : (translatedText ?? this.translatedText),
      ingredients: ingredients ?? this.ingredients,
      verdict: verdict ?? this.verdict,
      profileVerdicts: profileVerdicts ?? this.profileVerdicts,
    );
  }

  /// Serializes this [MenuDishVerdict] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'dishName': dishName,
      'rawText': rawText,
      if (translatedText != null) 'translatedText': translatedText,
      'ingredients': List<String>.unmodifiable(ingredients),
      'verdict': verdict.toJson(),
      'profileVerdicts': profileVerdicts
          .map((ProfileVerdict pv) => pv.toJson())
          .toList(growable: false),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MenuDishVerdict &&
        other.dishName == dishName &&
        other.rawText == rawText &&
        other.translatedText == translatedText &&
        _listEquals(other.ingredients, ingredients) &&
        other.verdict == verdict &&
        _listEquals(other.profileVerdicts, profileVerdicts);
  }

  @override
  int get hashCode => Object.hash(
        dishName,
        rawText,
        translatedText,
        _listHash(ingredients),
        verdict,
        _listHash(profileVerdicts),
      );
}

/// Complete immutable output of a LabelIQ scan evaluation.
@immutable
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
    this.menuDishes = const <MenuDishVerdict>[],
  });

  /// Deserializes a [ScanResult] from JSON.
  factory ScanResult.fromJson(Map<String, dynamic> json) {
    return ScanResult(
      id: _readRequiredString(json, 'id'),
      timestamp: _readDateTime(json, 'timestamp'),
      mode: ScanMode.fromJson(json['mode']),
      productName: _readRequiredString(json, 'productName'),
      brand: _readOptionalString(json, 'brand'),
      category: _readOptionalString(json, 'category'),
      detectedLang: _readOptionalString(json, 'detectedLang', fallback: 'EN'),
      rawText: _readOptionalString(json, 'rawText'),
      translatedText: _readNullableString(json, 'translatedText'),
      ingredients: _readStringList(json, 'ingredients'),
      mayContain: _readStringList(json, 'mayContain'),
      ocrConfidence: _readConfidence(json, 'ocrConfidence', fallback: 0.0),
      overallVerdict: VerdictLevel.fromJson(json['overallVerdict']),
      profileVerdicts: _readObjectList<ProfileVerdict>(
        json,
        'profileVerdicts',
        ProfileVerdict.fromJson,
      ),
      alternatives: _readObjectList<SafeAlternative>(
        json,
        'alternatives',
        SafeAlternative.fromJson,
      ),
      source: _readOptionalString(json, 'source'),
      menuDishes: _readObjectList<MenuDishVerdict>(
        json,
        'menuDishes',
        MenuDishVerdict.fromJson,
      ),
    );
  }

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
  final List<MenuDishVerdict> menuDishes;

  /// Returns an updated copy of this [ScanResult].
  ScanResult copyWith({
    String? id,
    DateTime? timestamp,
    ScanMode? mode,
    String? productName,
    String? brand,
    String? category,
    String? detectedLang,
    String? rawText,
    String? translatedText,
    bool clearTranslatedText = false,
    List<String>? ingredients,
    List<String>? mayContain,
    double? ocrConfidence,
    VerdictLevel? overallVerdict,
    List<ProfileVerdict>? profileVerdicts,
    List<SafeAlternative>? alternatives,
    String? source,
    List<MenuDishVerdict>? menuDishes,
  }) {
    return ScanResult(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      mode: mode ?? this.mode,
      productName: productName ?? this.productName,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      detectedLang: detectedLang ?? this.detectedLang,
      rawText: rawText ?? this.rawText,
      translatedText: clearTranslatedText
          ? null
          : (translatedText ?? this.translatedText),
      ingredients: ingredients ?? this.ingredients,
      mayContain: mayContain ?? this.mayContain,
      ocrConfidence: ocrConfidence ?? this.ocrConfidence,
      overallVerdict: overallVerdict ?? this.overallVerdict,
      profileVerdicts: profileVerdicts ?? this.profileVerdicts,
      alternatives: alternatives ?? this.alternatives,
      source: source ?? this.source,
      menuDishes: menuDishes ?? this.menuDishes,
    );
  }

  /// Serializes this [ScanResult] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'mode': mode.toJson(),
      'productName': productName,
      'brand': brand,
      'category': category,
      'detectedLang': detectedLang,
      'rawText': rawText,
      if (translatedText != null) 'translatedText': translatedText,
      'ingredients': List<String>.unmodifiable(ingredients),
      'mayContain': List<String>.unmodifiable(mayContain),
      'ocrConfidence': ocrConfidence,
      'overallVerdict': overallVerdict.toJson(),
      'profileVerdicts': profileVerdicts
          .map((ProfileVerdict pv) => pv.toJson())
          .toList(growable: false),
      'alternatives': alternatives
          .map((SafeAlternative alt) => alt.toJson())
          .toList(growable: false),
      'source': source,
      'menuDishes': menuDishes
          .map((MenuDishVerdict dish) => dish.toJson())
          .toList(growable: false),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ScanResult &&
        other.id == id &&
        other.timestamp.toUtc() == timestamp.toUtc() &&
        other.mode == mode &&
        other.productName == productName &&
        other.brand == brand &&
        other.category == category &&
        other.detectedLang == detectedLang &&
        other.rawText == rawText &&
        other.translatedText == translatedText &&
        _listEquals(other.ingredients, ingredients) &&
        _listEquals(other.mayContain, mayContain) &&
        other.ocrConfidence == ocrConfidence &&
        other.overallVerdict == overallVerdict &&
        _listEquals(other.profileVerdicts, profileVerdicts) &&
        _listEquals(other.alternatives, alternatives) &&
        other.source == source &&
        _listEquals(other.menuDishes, menuDishes);
  }

  @override
  int get hashCode => Object.hash(
        id,
        timestamp.toUtc(),
        mode,
        productName,
        brand,
        category,
        detectedLang,
        rawText,
        translatedText,
        _listHash(ingredients),
        _listHash(mayContain),
        ocrConfidence,
        overallVerdict,
        _listHash(profileVerdicts),
        _listHash(alternatives),
        source,
        _listHash(menuDishes),
      );
}

/// Verified safe product saved in the household's Safe Pantry for dynamic
/// re-evaluation whenever family profiles or custom rules change.
@immutable
class PantryItem {
  const PantryItem({
    required this.id,
    required this.productName,
    required this.brand,
    required this.category,
    required this.rawText,
    this.translatedText,
    this.ingredients = const <String>[],
    this.mayContain = const <String>[],
    this.ocrConfidence = 1.0,
    required this.savedAt,
    this.initialVerdict = VerdictLevel.safe,
    this.currentVerdict = VerdictLevel.safe,
    this.source = 'On-Device Deterministic Engine',
    this.note,
  });

  /// Creates a [PantryItem] from an evaluated [ScanResult].
  factory PantryItem.fromScanResult(
    ScanResult scan, {
    DateTime? savedAt,
    String? note,
  }) {
    return PantryItem(
      id: scan.id,
      productName: scan.productName,
      brand: scan.brand,
      category: scan.category,
      rawText: scan.rawText,
      translatedText: scan.translatedText,
      ingredients: List<String>.unmodifiable(scan.ingredients),
      mayContain: List<String>.unmodifiable(scan.mayContain),
      ocrConfidence: scan.ocrConfidence,
      savedAt: savedAt ?? scan.timestamp,
      initialVerdict: scan.overallVerdict,
      currentVerdict: scan.overallVerdict,
      source: scan.source,
      note: note,
    );
  }

  /// Deserializes a [PantryItem] from JSON.
  factory PantryItem.fromJson(Map<String, dynamic> json) {
    final VerdictLevel initial = VerdictLevel.fromJson(
      json['initialVerdict'],
      fallback: VerdictLevel.safe,
    );
    return PantryItem(
      id: _readRequiredString(json, 'id'),
      productName: _readRequiredString(json, 'productName'),
      brand: _readOptionalString(json, 'brand'),
      category: _readOptionalString(json, 'category'),
      rawText: _readOptionalString(json, 'rawText'),
      translatedText: _readNullableString(json, 'translatedText'),
      ingredients: _readStringList(json, 'ingredients'),
      mayContain: _readStringList(json, 'mayContain'),
      ocrConfidence: _readConfidence(json, 'ocrConfidence', fallback: 1.0),
      savedAt: _readDateTime(json, 'savedAt'),
      initialVerdict: initial,
      currentVerdict: VerdictLevel.fromJson(
        json['currentVerdict'],
        fallback: initial,
      ),
      source: _readOptionalString(json, 'source'),
      note: _readNullableString(json, 'note'),
    );
  }

  final String id;
  final String productName;
  final String brand;
  final String category;
  final String rawText;
  final String? translatedText;
  final List<String> ingredients;
  final List<String> mayContain;
  final double ocrConfidence;
  final DateTime savedAt;
  final VerdictLevel initialVerdict;
  final VerdictLevel currentVerdict;
  final String source;
  final String? note;

  /// Whether re-evaluation against current family profiles altered the verdict.
  bool get hasVerdictChanged => initialVerdict != currentVerdict;

  /// Returns an updated copy of this [PantryItem].
  PantryItem copyWith({
    String? id,
    String? productName,
    String? brand,
    String? category,
    String? rawText,
    String? translatedText,
    bool clearTranslatedText = false,
    List<String>? ingredients,
    List<String>? mayContain,
    double? ocrConfidence,
    DateTime? savedAt,
    VerdictLevel? initialVerdict,
    VerdictLevel? currentVerdict,
    String? source,
    String? note,
    bool clearNote = false,
  }) {
    return PantryItem(
      id: id ?? this.id,
      productName: productName ?? this.productName,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      rawText: rawText ?? this.rawText,
      translatedText: clearTranslatedText
          ? null
          : (translatedText ?? this.translatedText),
      ingredients: ingredients ?? this.ingredients,
      mayContain: mayContain ?? this.mayContain,
      ocrConfidence: ocrConfidence ?? this.ocrConfidence,
      savedAt: savedAt ?? this.savedAt,
      initialVerdict: initialVerdict ?? this.initialVerdict,
      currentVerdict: currentVerdict ?? this.currentVerdict,
      source: source ?? this.source,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  /// Serializes this [PantryItem] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'productName': productName,
      'brand': brand,
      'category': category,
      'rawText': rawText,
      if (translatedText != null) 'translatedText': translatedText,
      'ingredients': List<String>.unmodifiable(ingredients),
      'mayContain': List<String>.unmodifiable(mayContain),
      'ocrConfidence': ocrConfidence,
      'savedAt': savedAt.toUtc().toIso8601String(),
      'initialVerdict': initialVerdict.toJson(),
      'currentVerdict': currentVerdict.toJson(),
      'source': source,
      if (note != null) 'note': note,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PantryItem &&
        other.id == id &&
        other.productName == productName &&
        other.brand == brand &&
        other.category == category &&
        other.rawText == rawText &&
        other.translatedText == translatedText &&
        _listEquals(other.ingredients, ingredients) &&
        _listEquals(other.mayContain, mayContain) &&
        other.ocrConfidence == ocrConfidence &&
        other.savedAt.toUtc() == savedAt.toUtc() &&
        other.initialVerdict == initialVerdict &&
        other.currentVerdict == currentVerdict &&
        other.source == source &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(
        id,
        productName,
        brand,
        category,
        rawText,
        translatedText,
        _listHash(ingredients),
        _listHash(mayContain),
        ocrConfidence,
        savedAt.toUtc(),
        initialVerdict,
        currentVerdict,
        source,
        note,
      );
}

/// Product recall or ingredient reformulation alert surfaced to the user.
@immutable
class RecallAlert {
  const RecallAlert({
    required this.id,
    required this.productName,
    required this.brand,
    required this.reason,
    this.affectedLot = '',
    this.affectedRuleIds = const <String>[],
    this.severity = VerdictLevel.danger,
    required this.issuedAt,
    this.isReformulation = false,
    this.dismissed = false,
    this.source = 'RappelConso / FDA Alert Feed',
  });

  /// Deserializes a [RecallAlert] from JSON.
  factory RecallAlert.fromJson(Map<String, dynamic> json) {
    return RecallAlert(
      id: _readRequiredString(json, 'id'),
      productName: _readRequiredString(json, 'productName'),
      brand: _readOptionalString(json, 'brand'),
      reason: _readRequiredString(json, 'reason'),
      affectedLot: _readOptionalString(json, 'affectedLot'),
      affectedRuleIds: _readStringList(json, 'affectedRuleIds'),
      severity: VerdictLevel.fromJson(
        json['severity'],
        fallback: VerdictLevel.danger,
      ),
      issuedAt: _readDateTime(json, 'issuedAt'),
      isReformulation: _readBool(json, 'isReformulation', fallback: false),
      dismissed: _readBool(json, 'dismissed', fallback: false),
      source: _readOptionalString(
        json,
        'source',
        fallback: 'RappelConso / FDA Alert Feed',
      ),
    );
  }

  final String id;
  final String productName;
  final String brand;
  final String reason;
  final String affectedLot;
  final List<String> affectedRuleIds;
  final VerdictLevel severity;
  final DateTime issuedAt;
  final bool isReformulation;
  final bool dismissed;
  final String source;

  /// Returns an updated copy of this [RecallAlert].
  RecallAlert copyWith({
    String? id,
    String? productName,
    String? brand,
    String? reason,
    String? affectedLot,
    List<String>? affectedRuleIds,
    VerdictLevel? severity,
    DateTime? issuedAt,
    bool? isReformulation,
    bool? dismissed,
    String? source,
  }) {
    return RecallAlert(
      id: id ?? this.id,
      productName: productName ?? this.productName,
      brand: brand ?? this.brand,
      reason: reason ?? this.reason,
      affectedLot: affectedLot ?? this.affectedLot,
      affectedRuleIds: affectedRuleIds ?? this.affectedRuleIds,
      severity: severity ?? this.severity,
      issuedAt: issuedAt ?? this.issuedAt,
      isReformulation: isReformulation ?? this.isReformulation,
      dismissed: dismissed ?? this.dismissed,
      source: source ?? this.source,
    );
  }

  /// Serializes this [RecallAlert] to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'productName': productName,
      'brand': brand,
      'reason': reason,
      'affectedLot': affectedLot,
      'affectedRuleIds': List<String>.unmodifiable(affectedRuleIds),
      'severity': severity.toJson(),
      'issuedAt': issuedAt.toUtc().toIso8601String(),
      'isReformulation': isReformulation,
      'dismissed': dismissed,
      'source': source,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RecallAlert &&
        other.id == id &&
        other.productName == productName &&
        other.brand == brand &&
        other.reason == reason &&
        other.affectedLot == affectedLot &&
        _listEquals(other.affectedRuleIds, affectedRuleIds) &&
        other.severity == severity &&
        other.issuedAt.toUtc() == issuedAt.toUtc() &&
        other.isReformulation == isReformulation &&
        other.dismissed == dismissed &&
        other.source == source;
  }

  @override
  int get hashCode => Object.hash(
        id,
        productName,
        brand,
        reason,
        affectedLot,
        _listHash(affectedRuleIds),
        severity,
        issuedAt.toUtc(),
        isReformulation,
        dismissed,
        source,
      );
}

String? _normalizeEnumToken(Object? raw) {
  if (raw is! String) {
    return null;
  }
  final String normalized = raw.trim().toLowerCase();
  return normalized.isEmpty ? null : normalized;
}

String _readRequiredString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing or invalid required string field "$key".');
  }
  return value.trim();
}

String _readOptionalString(
  Map<String, dynamic> json,
  String key, {
  String fallback = '',
}) {
  final Object? value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is! String) {
    throw FormatException('Invalid string field "$key".');
  }
  return value;
}

String? _readNullableString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw FormatException('Invalid nullable string field "$key".');
  }
  final String trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

bool _readBool(
  Map<String, dynamic> json,
  String key, {
  required bool fallback,
}) {
  final Object? value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is! bool) {
    throw FormatException('Invalid boolean field "$key".');
  }
  return value;
}

double _readConfidence(
  Map<String, dynamic> json,
  String key, {
  required double fallback,
}) {
  final Object? value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is! num) {
    throw FormatException('Invalid numeric field "$key".');
  }
  return value.toDouble().clamp(0.0, 1.0);
}

DateTime _readDateTime(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing or invalid ISO-8601 date field "$key".');
  }
  try {
    return DateTime.parse(value.trim()).toUtc();
  } on FormatException {
    throw FormatException('Malformed ISO-8601 date field "$key": "$value".');
  }
}

List<String> _readStringList(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) {
    return const <String>[];
  }
  if (value is! List<dynamic>) {
    throw FormatException('Invalid string list field "$key".');
  }
  final List<String> items = <String>[];
  for (final Object? entry in value) {
    if (entry is! String) {
      throw FormatException('Non-string element in "$key".');
    }
    items.add(entry);
  }
  return List<String>.unmodifiable(items);
}

List<T> _readObjectList<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic> item) fromJson,
) {
  final Object? value = json[key];
  if (value == null) {
    return List<T>.unmodifiable(<T>[]);
  }
  if (value is! List<dynamic>) {
    throw FormatException('Invalid object list field "$key".');
  }
  final List<T> items = <T>[];
  for (final Object? entry in value) {
    if (entry is! Map<String, dynamic>) {
      if (entry is Map) {
        items.add(fromJson(Map<String, dynamic>.from(entry)));
        continue;
      }
      throw FormatException('Invalid object element in "$key".');
    }
    items.add(fromJson(entry));
  }
  return List<T>.unmodifiable(items);
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

int _listHash<T>(List<T> items) => Object.hashAll(items);
