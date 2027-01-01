/// 100% deterministic, offline-first Fail-Safe safety evaluation engine.
library;

import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import 'menu_dish_parser.dart';

/// Structured output of [LabelIqSafetyEngine.parseIngredientList].
class ParsedIngredients {
  const ParsedIngredients({
    required this.ingredients,
    required this.mayContain,
  });

  final List<String> ingredients;
  final List<String> mayContain;
}

/// Deterministic clinical & allergen matching engine enforcing the 4-state
/// Fail-Safe verdict protocol.
abstract final class LabelIqSafetyEngine {
  /// Minimum OCR confidence required before a scan can ever be declared
  /// [VerdictLevel.safe]. Below this threshold, clean scans become
  /// [VerdictLevel.unverified].
  static const double minSafeOcrConfidence = 0.85;

  static final RegExp _traceSectionRegex = RegExp(
    r'(may contain traces of|may contain|peut contenir des traces de|peut contenir|traces of|traces de|traces eventuelles de|manufactured in a facility that processes|produced in a facility that handles)\s*:?',
    caseSensitive: false,
  );

  static final RegExp _leadingLabelPrefixRegex = RegExp(
    r'^(ingredients|ingredient|composition|contains|contient|allergens|allergenes)\s*:\s*',
    caseSensitive: false,
  );

  /// Counts total unique monitored substance keywords actively guarded across
  /// all active [HealthProfile]s (built-in rules + enabled custom blacklist rules).
  static int countMonitoredSubstances(List<HealthProfile> profiles) {
    final Set<String> activeKeywords = <String>{};
    for (final HealthProfile profile in profiles) {
      if (!profile.active) {
        continue;
      }
      final Iterable<String> ruleIds = <String>[
        ...profile.allergens,
        ...profile.conditions,
        ...profile.skinSensitivities,
        ...profile.medications,
      ];
      for (final String ruleId in ruleIds) {
        final RuleDefinition? rule = ruleDefinitionById[ruleId];
        if (rule != null) {
          activeKeywords.addAll(rule.keywords);
        }
      }
      for (final CustomRule customRule in profile.customRules) {
        if (!customRule.enabled) {
          continue;
        }
        final String normalizedKeyword = _normalize(customRule.keyword);
        if (normalizedKeyword.isNotEmpty) {
          activeKeywords.add(normalizedKeyword);
        }
      }
    }
    return activeKeywords.length;
  }

  /// Counts unique active rule IDs enabled across active [profiles]
  /// (including enabled per-profile custom blacklist rules).
  static int countActiveRules(List<HealthProfile> profiles) {
    final Set<String> ruleIds = <String>{};
    for (final HealthProfile profile in profiles) {
      if (!profile.active) {
        continue;
      }
      ruleIds
        ..addAll(profile.allergens)
        ..addAll(profile.conditions)
        ..addAll(profile.skinSensitivities)
        ..addAll(profile.medications);
      for (final CustomRule customRule in profile.customRules) {
        if (!customRule.enabled) {
          continue;
        }
        final String normalizedKeyword = _normalize(customRule.keyword);
        if (normalizedKeyword.isNotEmpty) {
          ruleIds.add('custom:$normalizedKeyword');
        }
      }
    }
    return ruleIds.length;
  }

  /// Parses raw OCR or barcode text into primary [ParsedIngredients.ingredients]
  /// and cross-contamination [ParsedIngredients.mayContain] lists.
  static ParsedIngredients parseIngredientList(String rawText) {
    final String trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return const ParsedIngredients(
        ingredients: <String>[],
        mayContain: <String>[],
      );
    }

    final String normalizedForSplit = _stripDiacriticsSameLength(trimmed);
    final RegExpMatch? traceMatch =
        _traceSectionRegex.firstMatch(normalizedForSplit);

    String mainPart = trimmed;
    String tracePart = '';

    if (traceMatch != null) {
      mainPart = trimmed.substring(0, traceMatch.start);
      tracePart = trimmed.substring(traceMatch.end);
    }

    final List<String> ingredients = _tokenize(mainPart);
    final List<String> mayContain = _tokenize(tracePart);

    return ParsedIngredients(
      ingredients: List<String>.unmodifiable(ingredients),
      mayContain: List<String>.unmodifiable(mayContain),
    );
  }

  /// Deterministically evaluates a product's ingredient text against every
  /// active [HealthProfile] and enforces the strict 4-state Fail-Safe rule:
  /// - Any danger trigger -> [VerdictLevel.danger]
  /// - Any non-danger trigger (e.g. non-strict trace / caution) -> [VerdictLevel.caution]
  /// - `ocrConfidence < 0.85` or empty ingredient list -> [VerdictLevel.unverified] (NEVER safe)
  /// - Otherwise -> [VerdictLevel.safe]
  static ScanResult evaluateIngredients({
    String? id,
    DateTime? timestamp,
    ScanMode mode = ScanMode.label,
    required String productName,
    String brand = 'Unknown Brand',
    String category = 'General',
    String detectedLang = 'EN',
    required String rawText,
    String? translatedText,
    double ocrConfidence = 1.0,
    required List<HealthProfile> profiles,
    List<SafeAlternative> alternatives = const <SafeAlternative>[],
    List<MenuDishVerdict>? menuDishes,
    String source = 'On-Device Deterministic Engine',
  }) {
    final DateTime resolvedTimestamp = timestamp ?? DateTime.now();
    final String resolvedId =
        id ?? 'scan_${resolvedTimestamp.microsecondsSinceEpoch}';

    final List<MenuDishVerdict> resolvedMenuDishes;
    final List<String> ingredients;
    final List<String> mayContain;

    if (mode == ScanMode.menu && menuDishes == null) {
      final List<ParsedMenuDish> parsedMenu = MenuDishParser.parseDishes(
        rawText: rawText,
        translatedText: translatedText,
        fallbackDishName: productName,
      );
      resolvedMenuDishes = MenuDishParser.evaluateDishes(
        dishes: parsedMenu,
        profiles: profiles,
        ocrConfidence: ocrConfidence,
        brand: brand,
        category: category,
        detectedLang: detectedLang,
        source: source,
      );

      if (parsedMenu.length > 1) {
        final List<String> combinedIngredients = <String>[];
        final List<String> combinedTraces = <String>[];
        for (final ParsedMenuDish dish in parsedMenu) {
          final ParsedIngredients dishParsed = _parseAndMergeText(
            dish.rawText,
            dish.translatedText,
          );
          combinedIngredients.addAll(dishParsed.ingredients);
          combinedTraces.addAll(dishParsed.mayContain);
        }
        ingredients = _mergeUnique(combinedIngredients);
        mayContain = _mergeUnique(combinedTraces);
      } else {
        final ParsedIngredients merged = _parseAndMergeText(
          rawText,
          translatedText,
        );
        ingredients = merged.ingredients;
        mayContain = merged.mayContain;
      }
    } else {
      resolvedMenuDishes = menuDishes == null
          ? const <MenuDishVerdict>[]
          : List<MenuDishVerdict>.unmodifiable(menuDishes);

      final ParsedIngredients merged = _parseAndMergeText(
        rawText,
        translatedText,
      );
      ingredients = merged.ingredients;
      mayContain = merged.mayContain;
    }

    final bool lowConfidence = ocrConfidence < minSafeOcrConfidence;
    final bool noVerifiableIngredients =
        ingredients.isEmpty && mayContain.isEmpty;

    final List<ProfileVerdict> profileVerdicts = <ProfileVerdict>[];

    for (final HealthProfile profile in profiles) {
      if (!profile.active) {
        continue;
      }

      final List<TriggeredRule> triggers = <TriggeredRule>[];
      final Set<String> seenKeys = <String>{};

      final List<String> directRuleIds = <String>[
        ...profile.allergens,
        ...profile.conditions,
        ...profile.skinSensitivities,
        ...profile.medications,
      ];

      // 1. Evaluate direct ingredients against all active profile rules.
      for (final String ruleId in directRuleIds) {
        final RuleDefinition? rule = ruleDefinitionById[ruleId];
        if (rule == null) {
          continue;
        }
        for (final String ingredient in ingredients) {
          if (_tokenMatchesRule(ingredient, rule)) {
            final String dedupeKey = 'direct:${rule.id}:${_normalize(ingredient)}';
            if (seenKeys.add(dedupeKey)) {
              triggers.add(
                TriggeredRule(
                  ruleId: rule.id,
                  category: rule.category,
                  matchedIngredient: ingredient,
                  label: rule.label,
                  explanation: rule.explanation,
                  isDanger: rule.isDangerByDefault,
                ),
              );
            }
          }
        }
      }

      // 2. Evaluate cross-contamination / "may contain" traces for allergens.
      for (final String allergenId in profile.allergens) {
        final RuleDefinition? rule = ruleDefinitionById[allergenId];
        if (rule == null) {
          continue;
        }
        for (final String traceItem in mayContain) {
          if (_tokenMatchesRule(traceItem, rule)) {
            final String dedupeKey = 'trace:${rule.id}:${_normalize(traceItem)}';
            if (seenKeys.add(dedupeKey)) {
              triggers.add(
                TriggeredRule(
                  ruleId: rule.id,
                  category: TriggerCategory.trace,
                  matchedIngredient: traceItem,
                  label: '${rule.label} (May Contain)',
                  explanation: profile.strictTraces
                      ? 'Strict trace mode enabled for ${profile.name}: cross-contamination traces are treated as DANGER.'
                      : 'Cross-contamination trace detected. Exercise caution based on ${profile.name}\'s sensitivity threshold.',
                  isDanger: profile.strictTraces,
                ),
              );
            }
          }
        }
      }

      // 3. Evaluate enabled per-profile Custom Blacklist Rules.
      _evaluateCustomRules(
        profile: profile,
        ingredients: ingredients,
        mayContain: mayContain,
        seenKeys: seenKeys,
        triggers: triggers,
      );

      final VerdictLevel profileVerdict = _resolveVerdict(
        triggers: triggers,
        lowConfidence: lowConfidence,
        noVerifiableIngredients: noVerifiableIngredients,
      );

      profileVerdicts.add(
        ProfileVerdict(
          profileId: profile.id,
          profileName: profile.name,
          verdict: profileVerdict,
          triggers: List<TriggeredRule>.unmodifiable(triggers),
        ),
      );
    }

    final VerdictLevel overallVerdict = _resolveOverallVerdict(
      profileVerdicts: profileVerdicts,
      lowConfidence: lowConfidence,
      noVerifiableIngredients: noVerifiableIngredients,
    );

    return ScanResult(
      id: resolvedId,
      timestamp: resolvedTimestamp,
      mode: mode,
      productName: productName,
      brand: brand,
      category: category,
      detectedLang: detectedLang,
      rawText: rawText,
      translatedText: translatedText,
      ingredients: List<String>.unmodifiable(ingredients),
      mayContain: List<String>.unmodifiable(mayContain),
      ocrConfidence: ocrConfidence,
      overallVerdict: overallVerdict,
      profileVerdicts: List<ProfileVerdict>.unmodifiable(profileVerdicts),
      alternatives: List<SafeAlternative>.unmodifiable(alternatives),
      source: source,
      menuDishes: List<MenuDishVerdict>.unmodifiable(resolvedMenuDishes),
    );
  }

  static ParsedIngredients _parseAndMergeText(
    String rawText,
    String? translatedText,
  ) {
    final ParsedIngredients parsedRaw = parseIngredientList(rawText);
    final ParsedIngredients parsedTranslated =
        (translatedText != null && translatedText.trim().isNotEmpty)
            ? parseIngredientList(translatedText)
            : const ParsedIngredients(
                ingredients: <String>[],
                mayContain: <String>[],
              );

    // Combine tokens from raw & translated text (preferring translated when
    // raw text is non-Latin, while keeping both for complete matching).
    return ParsedIngredients(
      ingredients: List<String>.unmodifiable(
        _mergeUnique(<String>[
          ...parsedTranslated.ingredients,
          ...parsedRaw.ingredients,
        ]),
      ),
      mayContain: List<String>.unmodifiable(
        _mergeUnique(<String>[
          ...parsedTranslated.mayContain,
          ...parsedRaw.mayContain,
        ]),
      ),
    );
  }

  static VerdictLevel _resolveVerdict({
    required List<TriggeredRule> triggers,
    required bool lowConfidence,
    required bool noVerifiableIngredients,
  }) {
    if (triggers.any((TriggeredRule t) => t.isDanger)) {
      return VerdictLevel.danger;
    }
    if (triggers.isNotEmpty) {
      return VerdictLevel.caution;
    }
    if (lowConfidence || noVerifiableIngredients) {
      return VerdictLevel.unverified;
    }
    return VerdictLevel.safe;
  }

  static VerdictLevel _resolveOverallVerdict({
    required List<ProfileVerdict> profileVerdicts,
    required bool lowConfidence,
    required bool noVerifiableIngredients,
  }) {
    if (profileVerdicts
        .any((ProfileVerdict p) => p.verdict == VerdictLevel.danger)) {
      return VerdictLevel.danger;
    }
    if (profileVerdicts
        .any((ProfileVerdict p) => p.verdict == VerdictLevel.caution)) {
      return VerdictLevel.caution;
    }
    if (lowConfidence ||
        noVerifiableIngredients ||
        profileVerdicts
            .any((ProfileVerdict p) => p.verdict == VerdictLevel.unverified)) {
      return VerdictLevel.unverified;
    }
    return VerdictLevel.safe;
  }

  static void _evaluateCustomRules({
    required HealthProfile profile,
    required List<String> ingredients,
    required List<String> mayContain,
    required Set<String> seenKeys,
    required List<TriggeredRule> triggers,
  }) {
    for (final CustomRule customRule in profile.customRules) {
      if (!customRule.enabled) {
        continue;
      }
      final String normalizedKeyword = _normalize(customRule.keyword);
      if (normalizedKeyword.isEmpty) {
        continue;
      }
      final String displayKeyword = customRule.keyword.trim();
      final String? customNote = customRule.note?.trim();
      final String explanation = (customNote != null && customNote.isNotEmpty)
          ? customNote
          : (customRule.severity.isDanger
              ? 'Personal blacklist rule ($displayKeyword) marked as DANGER for ${profile.name}.'
              : 'Personal blacklist rule ($displayKeyword) marked as CAUTION for ${profile.name}.');

      for (final String ingredient in ingredients) {
        final String normalizedToken = _normalize(ingredient);
        if (_normalizedTokenMatchesKeyword(normalizedToken, normalizedKeyword)) {
          final String dedupeKey = 'custom:${customRule.id}:$normalizedToken';
          if (seenKeys.add(dedupeKey)) {
            triggers.add(
              TriggeredRule(
                ruleId: customRule.id,
                category: TriggerCategory.custom,
                matchedIngredient: ingredient,
                label: 'Custom Rule · $displayKeyword',
                explanation: explanation,
                isDanger: customRule.severity.isDanger,
              ),
            );
          }
        }
      }

      for (final String traceItem in mayContain) {
        final String normalizedToken = _normalize(traceItem);
        if (_normalizedTokenMatchesKeyword(normalizedToken, normalizedKeyword)) {
          final String dedupeKey =
              'custom_trace:${customRule.id}:$normalizedToken';
          if (seenKeys.add(dedupeKey)) {
            final bool traceIsDanger =
                profile.strictTraces && customRule.severity.isDanger;
            triggers.add(
              TriggeredRule(
                ruleId: customRule.id,
                category: TriggerCategory.trace,
                matchedIngredient: traceItem,
                label: 'Custom Rule · $displayKeyword (May Contain)',
                explanation: traceIsDanger
                    ? 'Strict trace mode enabled for ${profile.name}: cross-contamination trace matches blacklisted "$displayKeyword".'
                    : 'Cross-contamination trace matches blacklisted "$displayKeyword" for ${profile.name}.',
                isDanger: traceIsDanger,
              ),
            );
          }
        }
      }
    }
  }

  static bool _tokenMatchesRule(String ingredientToken, RuleDefinition rule) {
    final String normalizedToken = _normalize(ingredientToken);
    if (normalizedToken.isEmpty) {
      return false;
    }
    for (final String keyword in rule.keywords) {
      final String normalizedKeyword = _normalize(keyword);
      if (_normalizedTokenMatchesKeyword(normalizedToken, normalizedKeyword)) {
        return true;
      }
    }
    return false;
  }

  static bool _normalizedTokenMatchesKeyword(
    String normalizedToken,
    String normalizedKeyword,
  ) {
    if (normalizedToken.isEmpty || normalizedKeyword.isEmpty) {
      return false;
    }
    final RegExp pattern = RegExp(
      '(^|[^a-z0-9])${RegExp.escape(normalizedKeyword)}(\$|[^a-z0-9])',
    );
    return pattern.hasMatch(normalizedToken);
  }

  static List<String> _tokenize(String input) {
    final String cleaned = input
        .trim()
        .replaceFirst(_leadingLabelPrefixRegex, '')
        .replaceAll('\r', '\n');
    if (cleaned.isEmpty) {
      return <String>[];
    }

    // Split by comma, semicolon, newline, or Japanese comma outside parentheses.
    final List<String> tokens = <String>[];
    final StringBuffer current = StringBuffer();
    int parenDepth = 0;

    for (int i = 0; i < cleaned.length; i++) {
      final String ch = cleaned[i];
      if (ch == '(' || ch == '（') {
        parenDepth++;
        current.write(ch);
      } else if (ch == ')' || ch == '）') {
        if (parenDepth > 0) {
          parenDepth--;
        }
        current.write(ch);
      } else if (parenDepth == 0 &&
          (ch == ',' ||
              ch == ';' ||
              ch == '\n' ||
              ch == '•' ||
              ch == '·' ||
              ch == '、')) {
        _flushToken(current, tokens);
      } else {
        current.write(ch);
      }
    }
    _flushToken(current, tokens);

    // Also split simple "X and Y" trace phrases (e.g. "peanuts and tree nuts")
    // while keeping normal compound ingredient names intact.
    final List<String> expanded = <String>[];
    for (final String token in tokens) {
      final List<String> parts = token.split(
        RegExp(r'\s+(?:and|et)\s+', caseSensitive: false),
      );
      for (final String part in parts) {
        final String trimmedPart =
            part.trim().replaceAll(RegExp(r'^[\.\-\s]+|[\.\-\s]+$'), '');
        if (trimmedPart.isNotEmpty) {
          expanded.add(trimmedPart);
        }
      }
    }

    return expanded;
  }

  static void _flushToken(StringBuffer buffer, List<String> target) {
    final String raw = buffer.toString().trim();
    buffer.clear();
    if (raw.isEmpty) {
      return;
    }
    final String cleaned = raw
        .replaceFirst(_leadingLabelPrefixRegex, '')
        .replaceAll(RegExp(r'^[\.\-\s]+|[\.\-\s]+$'), '')
        .trim();
    if (cleaned.isNotEmpty) {
      target.add(cleaned);
    }
  }

  static List<String> _mergeUnique(List<String> items) {
    final List<String> result = <String>[];
    final Set<String> seen = <String>{};
    for (final String item in items) {
      final String key = _normalize(item);
      if (key.isEmpty) {
        if (seen.add(item)) {
          result.add(item);
        }
      } else if (seen.add(key)) {
        result.add(item);
      }
    }
    return result;
  }

  static String _normalize(String input) {
    final String stripped = _stripDiacriticsForMatch(input);
    return stripped
        .replaceAll("'", ' ')
        .replaceAll('’', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// 1:1 length-preserving diacritic stripper so regex match offsets map
  /// identically back onto the original string.
  static String _stripDiacriticsSameLength(String input) {
    final String lower = input.toLowerCase();
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < lower.length; i++) {
      final String ch = lower[i];
      switch (ch) {
        case 'à':
        case 'á':
        case 'â':
        case 'ä':
        case 'ã':
          out.write('a');
        case 'è':
        case 'é':
        case 'ê':
        case 'ë':
          out.write('e');
        case 'ì':
        case 'í':
        case 'î':
        case 'ï':
          out.write('i');
        case 'ò':
        case 'ó':
        case 'ô':
        case 'ö':
        case 'õ':
          out.write('o');
        case 'ù':
        case 'ú':
        case 'û':
        case 'ü':
          out.write('u');
        case 'ç':
          out.write('c');
        case 'ñ':
          out.write('n');
        default:
          out.write(ch);
      }
    }
    return out.toString();
  }

  static String _stripDiacriticsForMatch(String input) {
    final String lower = input.toLowerCase();
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < lower.length; i++) {
      final String ch = lower[i];
      switch (ch) {
        case 'à':
        case 'á':
        case 'â':
        case 'ä':
        case 'ã':
          out.write('a');
        case 'è':
        case 'é':
        case 'ê':
        case 'ë':
          out.write('e');
        case 'ì':
        case 'í':
        case 'î':
        case 'ï':
          out.write('i');
        case 'ò':
        case 'ó':
        case 'ô':
        case 'ö':
        case 'õ':
          out.write('o');
        case 'ù':
        case 'ú':
        case 'û':
        case 'ü':
          out.write('u');
        case 'ç':
          out.write('c');
        case 'ñ':
          out.write('n');
        case 'ß':
          out.write('ss');
        case 'œ':
          out.write('oe');
        case 'æ':
          out.write('ae');
        default:
          out.write(ch);
      }
    }
    return out.toString();
  }
}
