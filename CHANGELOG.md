# Changelog

All notable changes to this project are documented in this file (Keep a Changelog format).

## [Unreleased]
- Added animated verdict reveal choreography (`<= 210ms` respecting `MediaQuery.disableAnimationsOf`), colorblind-safe geometric badge painters (`ShieldBadgePainter`, `TriangleBadgePainter`, `OctagonBadgePainter`), `OcrConfidenceGauge` (`OcrGaugePainter` 270° arc + 85% Fail-Safe marker with `tabularFigures`), differentiated `HapticFeedback` (`heavyImpact` on `DANGER`, `mediumImpact` on `CAUTION`/`UNVERIFIED`/`SAFE`), and full `LabelIqPalette` (`context.liq`) migration with `>= 48dp` touch targets and `>= 12px` typography in `verdict_sheet.dart`, backed by widget tests (`lib/screens/verdict_sheet.dart`, `test/verdict_sheet_test.dart`).
- Enriched immutable domain models (`CustomRule`, `CustomRuleSeverity`, `MenuDishVerdict`, `PantryItem`, `RecallAlert`), added `toJson`/`fromJson`, `copyWith`, and value equality across all models/enums, and added JSON round-trip & validation unit tests (`lib/models/labeliq_models.dart`, `test/models_test.dart`).
- Added `AppLocale { fr, en, es, de }` enum and strongly-typed `AppL10n` localization dictionary covering all 4 languages with parameterized helpers and automated key-parity / zero-empty-string unit tests (`lib/core/l10n/app_l10n.dart`, `test/l10n_test.dart`).
- Added `LabelIqPalette` (`ThemeExtension`) with Porcelain Light and Obsidian Dark AAA palettes, `context.liq` accessor, `48×48dp` minimum touch targets, `tabularFigures` numeric typography (`>= 12px`), and automated `computeLuminance()` contrast unit tests (`lib/core/theme/labeliq_theme.dart`, `test/theme_contrast_test.dart`).
- Added Principal-grade ARCHITECTURE.md and 20+ task ROADMAP.md for autonomous 6x/day continuous delivery.
