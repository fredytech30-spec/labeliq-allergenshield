/// Deterministic parser and per-dish safety evaluator for [ScanMode.menu] scans.
library;

import 'package:flutter/foundation.dart' show immutable;

import '../models/labeliq_models.dart';
import 'safety_engine.dart';

/// Structured intermediate representation of a single dish extracted from raw
/// menu OCR or pasted restaurant menu text.
@immutable
class ParsedMenuDish {
  const ParsedMenuDish({
    required this.dishName,
    required this.rawText,
    this.translatedText,
  });

  final String dishName;
  final String rawText;
  final String? translatedText;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ParsedMenuDish &&
        other.dishName == dishName &&
        other.rawText == rawText &&
        other.translatedText == translatedText;
  }

  @override
  int get hashCode => Object.hash(dishName, rawText, translatedText);
}

class _SegmentedDish {
  const _SegmentedDish({
    required this.dishName,
    required this.rawText,
    required this.hasExplicitDishName,
  });

  final String dishName;
  final String rawText;
  final bool hasExplicitDishName;

  _SegmentedDish appendNotice(String notice) {
    final String separator = rawText.trim().endsWith('.') ? ' ' : '. ';
    return _SegmentedDish(
      dishName: dishName,
      rawText: '$rawText$separator$notice',
      hasExplicitDishName: hasExplicitDishName,
    );
  }
}

/// Deterministic, offline-first menu parser that splits multi-dish menu text
/// into individual dishes and evaluates each dish via [LabelIqSafetyEngine].
abstract final class MenuDishParser {
  static final RegExp _leadingBulletRegex = RegExp(
    r'^\s*(?:[-•·*▪▸]|\d{1,2}[.)](?!\d))\s+',
  );

  static final RegExp _genericLabelPrefixRegex = RegExp(
    r'^(?:ingredients?|composition|contains|contient|allergens?|allerg[eè]nes?|zutaten|inhaltsstoffe|ingredientes)$',
    caseSensitive: false,
  );

  static final RegExp _standaloneNoticeRegex = RegExp(
    r'^(?:may contain(?:\s+traces\s+of)?|peut contenir(?:\s+des\s+traces\s+de)?|traces(?:\s+of|\s+de|\s+[eé]ventuelles\s+de)?|manufactured in a facility|produced in a facility|allergen(?:\s+notice|\s+warning|s)?|allerg[eè]nes?|avertissement allerg[eè]nes?|アレルゲン注意|特定原材料)\s*[:：]',
    caseSensitive: false,
  );

  static final RegExp _nonLatinScriptRegex = RegExp(
    r'[\u0400-\u04FF\u0600-\u06FF\u3040-\u30FF\u3400-\u9FFF\uAC00-\uD7AF]',
  );

  /// Parses raw and optional translated menu text into a deterministic list of
  /// [ParsedMenuDish] entries.
  ///
  /// Supports multi-line menus, pipe-separated entries (`|`), numbered or
  /// bulleted items, `Dish: ingredients` / `Dish：ingredients` / `Dish — ingredients`
  /// / `Dish (ingredients...)` syntax, and standalone menu-wide `May contain:`
  /// footer lines propagated across all dishes on the menu.
  static List<ParsedMenuDish> parseDishes({
    required String rawText,
    String? translatedText,
    String? fallbackDishName,
  }) {
    final String trimmedRaw = rawText.trim();
    final String trimmedTranslated = (translatedText ?? '').trim();

    if (trimmedRaw.isEmpty && trimmedTranslated.isEmpty) {
      return const <ParsedMenuDish>[];
    }

    if (trimmedRaw.isEmpty) {
      final List<_SegmentedDish> translatedOnly = _parseSegments(
        trimmedTranslated,
        fallbackDishName: fallbackDishName,
      );
      return List<ParsedMenuDish>.unmodifiable(
        translatedOnly.map(
          (_SegmentedDish item) => ParsedMenuDish(
            dishName: item.dishName,
            rawText: item.rawText,
            translatedText: item.rawText,
          ),
        ),
      );
    }

    final List<_SegmentedDish> rawSegments = _parseSegments(
      trimmedRaw,
      fallbackDishName: fallbackDishName,
    );

    if (trimmedTranslated.isEmpty) {
      return List<ParsedMenuDish>.unmodifiable(
        rawSegments.map(
          (_SegmentedDish item) => ParsedMenuDish(
            dishName: item.dishName,
            rawText: item.rawText,
          ),
        ),
      );
    }

    final List<_SegmentedDish> translatedSegments = _parseSegments(
      trimmedTranslated,
      fallbackDishName: fallbackDishName,
    );

    if (rawSegments.length == translatedSegments.length &&
        rawSegments.isNotEmpty) {
      final List<ParsedMenuDish> paired = <ParsedMenuDish>[];
      for (int i = 0; i < rawSegments.length; i++) {
        final _SegmentedDish rawItem = rawSegments[i];
        final _SegmentedDish trItem = translatedSegments[i];
        final String resolvedName = _pickPairedDishName(rawItem, trItem);
        paired.add(
          ParsedMenuDish(
            dishName: resolvedName,
            rawText: rawItem.rawText,
            translatedText: trItem.rawText,
          ),
        );
      }
      return List<ParsedMenuDish>.unmodifiable(paired);
    }

    // If rawText was a single undifferentiated block while translatedText
    // resolved into multiple structured dishes, preserve the multi-dish split.
    if (rawSegments.length == 1 &&
        translatedSegments.length > 1 &&
        !rawSegments.single.hasExplicitDishName) {
      return List<ParsedMenuDish>.unmodifiable(
        translatedSegments.map(
          (_SegmentedDish item) => ParsedMenuDish(
            dishName: item.dishName,
            rawText: item.rawText,
            translatedText: item.rawText,
          ),
        ),
      );
    }

    return List<ParsedMenuDish>.unmodifiable(
      rawSegments.asMap().entries.map((MapEntry<int, _SegmentedDish> entry) {
        final _SegmentedDish item = entry.value;
        return ParsedMenuDish(
          dishName: item.dishName,
          rawText: item.rawText,
          translatedText:
              rawSegments.length == 1 ? trimmedTranslated : null,
        );
      }),
    );
  }

  /// Evaluates a single [ParsedMenuDish] against [profiles] and [ocrConfidence],
  /// returning a deterministic Fail-Safe [MenuDishVerdict].
  static MenuDishVerdict evaluateDish({
    required ParsedMenuDish dish,
    required List<HealthProfile> profiles,
    double ocrConfidence = 1.0,
    String brand = 'Menu Scan',
    String category = 'Restaurant Menu',
    String detectedLang = 'AUTO',
    String source = 'On-Device Menu Parser',
  }) {
    final ScanResult dishScan = LabelIqSafetyEngine.evaluateIngredients(
      mode: ScanMode.label,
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
  }

  /// Evaluates a pre-parsed list of [dishes] against [profiles].
  static List<MenuDishVerdict> evaluateDishes({
    required List<ParsedMenuDish> dishes,
    required List<HealthProfile> profiles,
    double ocrConfidence = 1.0,
    String brand = 'Menu Scan',
    String category = 'Restaurant Menu',
    String detectedLang = 'AUTO',
    String source = 'On-Device Menu Parser',
  }) {
    if (dishes.isEmpty) {
      return const <MenuDishVerdict>[];
    }
    return List<MenuDishVerdict>.unmodifiable(
      dishes.map(
        (ParsedMenuDish dish) => evaluateDish(
          dish: dish,
          profiles: profiles,
          ocrConfidence: ocrConfidence,
          brand: brand,
          category: category,
          detectedLang: detectedLang,
          source: source,
        ),
      ),
    );
  }

  /// Parses raw and optional translated menu text and evaluates every dish
  /// deterministically against active [profiles].
  static List<MenuDishVerdict> evaluateMenuText({
    required String rawText,
    String? translatedText,
    String? fallbackDishName,
    required List<HealthProfile> profiles,
    double ocrConfidence = 1.0,
    String brand = 'Menu Scan',
    String category = 'Restaurant Menu',
    String detectedLang = 'AUTO',
    String source = 'On-Device Menu Parser',
  }) {
    final List<ParsedMenuDish> parsed = parseDishes(
      rawText: rawText,
      translatedText: translatedText,
      fallbackDishName: fallbackDishName,
    );
    return evaluateDishes(
      dishes: parsed,
      profiles: profiles,
      ocrConfidence: ocrConfidence,
      brand: brand,
      category: category,
      detectedLang: detectedLang,
      source: source,
    );
  }

  static String _pickPairedDishName(
    _SegmentedDish rawItem,
    _SegmentedDish translatedItem,
  ) {
    final bool rawHasNonLatin = _nonLatinScriptRegex.hasMatch(rawItem.dishName);
    if (translatedItem.hasExplicitDishName &&
        (rawHasNonLatin || !rawItem.hasExplicitDishName)) {
      return translatedItem.dishName;
    }
    return rawItem.dishName;
  }

  static List<_SegmentedDish> _parseSegments(
    String input, {
    String? fallbackDishName,
  }) {
    final List<String> lines = input
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n');

    final List<String> candidateSegments = <String>[];
    for (final String line in lines) {
      final List<String> pipeParts = _splitOutsideParentheses(line, '|');
      for (final String part in pipeParts) {
        final String cleaned = part.replaceFirst(_leadingBulletRegex, '').trim();
        if (cleaned.isNotEmpty) {
          candidateSegments.add(cleaned);
        }
      }
    }

    if (candidateSegments.isEmpty) {
      return const <_SegmentedDish>[];
    }

    final List<String> dishSegments = <String>[];
    final List<String> menuNotices = <String>[];

    for (final String segment in candidateSegments) {
      if (_standaloneNoticeRegex.hasMatch(segment)) {
        menuNotices.add(segment);
      } else {
        dishSegments.add(segment);
      }
    }

    // If the entire text was a single allergen/trace notice with no other lines,
    // keep it as a single segment so Fail-Safe evaluation still checks it.
    if (dishSegments.isEmpty) {
      dishSegments.addAll(menuNotices);
      menuNotices.clear();
    }

    final int totalDishes = dishSegments.length;
    final List<_SegmentedDish> parsed = <_SegmentedDish>[];
    for (int i = 0; i < totalDishes; i++) {
      _SegmentedDish dish = _parseSingleDishSegment(
        dishSegments[i],
        index: i,
        totalCount: totalDishes,
        fallbackDishName: fallbackDishName,
      );
      for (final String notice in menuNotices) {
        dish = dish.appendNotice(notice);
      }
      parsed.add(dish);
    }

    return parsed;
  }

  static _SegmentedDish _parseSingleDishSegment(
    String segment, {
    required int index,
    required int totalCount,
    String? fallbackDishName,
  }) {
    // 1. Colon delimiter outside parentheses (`Dish Name: ingredients...` or `料理：食材`).
    final int colonIdx = _findFirstDelimiterOutsideParens(
      segment,
      const <String>[':', '：'],
    );
    if (colonIdx > 0) {
      final String left = segment.substring(0, colonIdx).trim();
      final String right = segment.substring(colonIdx + 1).trim();
      if (_genericLabelPrefixRegex.hasMatch(left) && right.isNotEmpty) {
        return _SegmentedDish(
          dishName: _resolveFallbackDishName(
            fallbackDishName,
            index: index,
            totalCount: totalCount,
          ),
          rawText: right,
          hasExplicitDishName: false,
        );
      }
      if (!_looksLikeIngredientList(left) && right.isNotEmpty) {
        return _SegmentedDish(
          dishName: left,
          rawText: right,
          hasExplicitDishName: true,
        );
      }
    }

    // 2. Dash delimiter outside parentheses (`Dish Name — ingredients` / ` - `).
    final ({int start, int end})? dashRange = _findDashDelimiterOutsideParens(
      segment,
    );
    if (dashRange != null) {
      final String left = segment.substring(0, dashRange.start).trim();
      final String right = segment.substring(dashRange.end).trim();
      if (left.isNotEmpty &&
          !_looksLikeIngredientList(left) &&
          right.isNotEmpty) {
        return _SegmentedDish(
          dishName: left,
          rawText: right,
          hasExplicitDishName: true,
        );
      }
    }

    // 3. Trailing parenthetical ingredient list (`Dish Name (ing1, ing2)`).
    final _SegmentedDish? parenDish = _tryParseTrailingParenIngredients(segment);
    if (parenDish != null) {
      return parenDish;
    }

    // 4. Undelimited line: either a dish title in a multi-line menu or an
    // ingredient list for a single dish.
    if (totalCount > 1 && !_looksLikeIngredientList(segment)) {
      return _SegmentedDish(
        dishName: segment,
        rawText: segment,
        hasExplicitDishName: true,
      );
    }

    return _SegmentedDish(
      dishName: _resolveFallbackDishName(
        fallbackDishName,
        index: index,
        totalCount: totalCount,
      ),
      rawText: segment,
      hasExplicitDishName: false,
    );
  }

  static _SegmentedDish? _tryParseTrailingParenIngredients(String segment) {
    final String trimmed = segment.trim();
    if (!trimmed.endsWith(')') && !trimmed.endsWith('）')) {
      return null;
    }

    final int openIdx = _findMatchingOpenParenIndex(trimmed);
    if (openIdx <= 0) {
      return null;
    }

    final String dishName = trimmed.substring(0, openIdx).trim();
    final String inner = trimmed
        .substring(openIdx + 1, trimmed.length - 1)
        .trim();

    if (dishName.isEmpty ||
        _looksLikeIngredientList(dishName) ||
        inner.isEmpty ||
        !_looksLikeIngredientList(inner)) {
      return null;
    }

    return _SegmentedDish(
      dishName: dishName,
      rawText: inner,
      hasExplicitDishName: true,
    );
  }

  static int _findMatchingOpenParenIndex(String text) {
    int depth = 0;
    for (int i = text.length - 1; i >= 0; i--) {
      final String ch = text[i];
      if (ch == ')' || ch == '）') {
        depth++;
      } else if (ch == '(' || ch == '（') {
        depth--;
        if (depth == 0) {
          return i;
        }
      }
    }
    return -1;
  }

  static bool _looksLikeIngredientList(String text) {
    return text.contains(',') || text.contains(';') || text.contains('、');
  }

  static String _resolveFallbackDishName(
    String? fallbackDishName, {
    required int index,
    required int totalCount,
  }) {
    final String trimmedFallback = (fallbackDishName ?? '').trim();
    if (trimmedFallback.isNotEmpty) {
      return totalCount == 1
          ? trimmedFallback
          : '$trimmedFallback #${index + 1}';
    }
    return 'Dish ${index + 1}';
  }

  static List<String> _splitOutsideParentheses(String input, String delimiter) {
    final List<String> parts = <String>[];
    final StringBuffer current = StringBuffer();
    int parenDepth = 0;

    for (int i = 0; i < input.length; i++) {
      final String ch = input[i];
      if (ch == '(' || ch == '（') {
        parenDepth++;
        current.write(ch);
      } else if (ch == ')' || ch == '）') {
        if (parenDepth > 0) {
          parenDepth--;
        }
        current.write(ch);
      } else if (parenDepth == 0 && ch == delimiter) {
        parts.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    parts.add(current.toString());
    return parts;
  }

  static int _findFirstDelimiterOutsideParens(
    String input,
    List<String> delimiters,
  ) {
    int parenDepth = 0;
    for (int i = 0; i < input.length; i++) {
      final String ch = input[i];
      if (ch == '(' || ch == '（') {
        parenDepth++;
      } else if (ch == ')' || ch == '）') {
        if (parenDepth > 0) {
          parenDepth--;
        }
      } else if (parenDepth == 0 && delimiters.contains(ch)) {
        return i;
      }
    }
    return -1;
  }

  static ({int start, int end})? _findDashDelimiterOutsideParens(String input) {
    int parenDepth = 0;
    for (int i = 0; i < input.length; i++) {
      final String ch = input[i];
      if (ch == '(' || ch == '（') {
        parenDepth++;
      } else if (ch == ')' || ch == '）') {
        if (parenDepth > 0) {
          parenDepth--;
        }
      } else if (parenDepth == 0) {
        if (ch == '—' || ch == '–') {
          return (start: i, end: i + 1);
        }
        if (ch == '-' &&
            i > 0 &&
            i + 1 < input.length &&
            input[i - 1] == ' ' &&
            input[i + 1] == ' ') {
          return (start: i - 1, end: i + 2);
        }
      }
    }
    return null;
  }
}
