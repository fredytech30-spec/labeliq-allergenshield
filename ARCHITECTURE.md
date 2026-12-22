# LabelIQ (AllergenShield) Flutter — Principal Architecture & Design Charter

## 1. Target Feature-First Clean Architecture (Zero External Pub Dependencies)
- `lib/core/theme/`: `LabelIqPalette` (`ThemeExtension`) Porcelain Light + Obsidian Dark (`AAA ≥ 7:1` texte principal, `≥ 4.5:1` badges).
- `lib/core/l10n/`: `enum AppLocale { fr, en, es, de }` + dictionnaire typé `AppL10n`.
- `lib/core/state/`: `LabelIqController (ChangeNotifier)` + `LabelIqScope (InheritedNotifier)` supprimant tout prop-drilling.
- `lib/core/domain/`: Modèles immuables avec `toJson`/`fromJson` (`HealthProfile`, `CustomRule`, `ScanResult`, `MenuDishVerdict`, `PantryItem`, `RecallAlert`).
- `lib/core/engine/`: Moteur 100 % déterministe Fail-Safe couvrant EU-14 + FDA-9 + CosIng INCI (4 groupes) + CYP450/Médicaments (6 groupes) + Custom Blacklist + `ENumberCatalog` (35+ additifs) + `MenuDishParser`.
- `lib/core/persistence/`: `ProfileBackupCodec` (JSON `schemaVersion: 1` export/import validé).
- `lib/features/{onboarding,scanner,verdict,family,pantry,settings}/`: Écrans découplés et testés via `flutter test --no-pub`.

## 2. Charte de Perfection Visuelle, Accessibilité & Haptique (Aesop × Apple Health)
1. **Contraste AAA & Daltonisme-Safe** : Double encodage systématique (Bouclier Vert / Triangle Ambre / Octogone Rouge), zéro couleur hardcodée (`context.liq.*`), gris secondaires `≥ 6.0:1`.
2. **Cibles Tactiles & Lisibilité** : Minimum `48×48dp` sur tous contrôles, texte `≥ 12px`, `FontFeature.tabularFigures()` sur scores/compteurs.
3. **Chorégraphie & Haptique** : Animations `< 220–420ms` respectant `MediaQuery.disableAnimationsOf(context)`, `HapticFeedback.heavyImpact()` sur `DANGER`, `mediumImpact()` sur `CAUTION/SAFE`, `selectionClick()` sur onglets/filtres.
4. **États Vides & Télémétrie** : CustomPaint minimalistes + CTA actionnables + Weekly Serenity Telemetry 7 jours.
