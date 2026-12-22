# LabelIQ (AllergenShield) Flutter — Principal Engineering Roadmap (20 Tasks)

> Every task must satisfy `ARCHITECTURE.md` and pass `flutter test --no-pub` 100% before checking `[x]` and pushing.

- [ ] [P1-Arch] Créer `LabelIqPalette` (`ThemeExtension`) Porcelain Light + Obsidian Dark AAA et test unitaire de contraste `computeLuminance()` — `lib/core/theme/labeliq_theme.dart`, `test/theme_contrast_test.dart`
- [ ] [P1-Arch] Créer `AppLocale { fr, en, es, de }` et dictionnaire typé `AppL10n` (4 langues complètes + test zéro clé vide) — `lib/core/l10n/app_l10n.dart`, `test/l10n_test.dart`
- [ ] [P1-Arch] Enrichir les modèles immuables (`CustomRule`, `MenuDishVerdict`, `PantryItem`, `RecallAlert`, `toJson`/`fromJson`) + tests round-trip — `lib/models/labeliq_models.dart`, `test/models_test.dart`
- [ ] [P1-Arch] Créer `LabelIqController` (`ChangeNotifier`) + `LabelIqScope` (`InheritedNotifier`) et tests unitaires d'état — `lib/core/state/labeliq_controller.dart`, `test/controller_test.dart`
- [ ] [P1-Arch] Brancher `lib/main.dart` et les écrans sur `LabelIqScope` et `ThemeExtension` (suppression prop-drilling `isEn`) — `lib/main.dart`, `lib/screens/*.dart`
- [ ] [P2-Engine] Compléter `allergen_db.dart` avec les 6 allergènes EU-14/FDA-9 manquants (`fish`, `celery`, `mustard`, `lupin`, `sulfites`, `molluscs`) + synonymes multilingues & tests — `lib/data/allergen_db.dart`, `test/safety_engine_test.dart`
- [ ] [P2-Engine] Étendre `allergen_db.dart` avec 3 groupes CosIng INCI (`fragrance_26_eu`, `endocrine_disruptors`, `acne_comedogenic`) et 3 groupes CYP450 (`levothyroxine`, `calcium_blockers`, `tetracyclines`) + tests — `lib/data/allergen_db.dart`, `test/safety_engine_test.dart`
- [ ] [P2-Engine] Implémenter les **Custom Blacklist Rules** par profil dans `safety_engine.dart` (matching normalisé word-boundary, sévérité `danger`/`caution`) + tests — `lib/services/safety_engine.dart`, `test/safety_engine_test.dart`
- [ ] [P2-Engine] Créer `e_number_catalog.dart` (35+ additifs critiques `E1105`, `E322`, `E306`, `E621`, `E220–E228`, `E120`, `E904` en 4 langues) + extracteur regex & tests — `lib/services/e_number_catalog.dart`, `test/e_number_catalog_test.dart`
- [ ] [P2-Engine] Créer `menu_dish_parser.dart` pour l'évaluation plat par plat (`List<MenuDishVerdict>`) sur `ScanMode.menu` + tests — `lib/services/menu_dish_parser.dart`, `lib/services/safety_engine.dart`, `test/menu_dish_parser_test.dart`
- [ ] [P2-Engine] Créer `profile_backup_codec.dart` (Export/Import JSON `schemaVersion: 1` validé) + tests erreurs/round-trip — `lib/services/profile_backup_codec.dart`, `test/profile_backup_codec_test.dart`
- [ ] [P3-UX] Ajouter la chorégraphie d'animation (reveal badge + jauge OCR `CustomPainter`) et `HapticFeedback` différencié dans `verdict_sheet.dart` — `lib/screens/verdict_sheet.dart`
- [ ] [P3-UX] Ajouter la carte **Menu Dish-by-Dish Breakdown** dans `verdict_sheet.dart` et enrichir le preset Tokyo Menu (4 plats : 2 sûrs, 2 à risque) — `lib/screens/verdict_sheet.dart`, `lib/data/sample_scans.dart`
- [ ] [P3-UX] Ajouter le bottom sheet interactif **E-Number Quick Lookup** au tap sur toute puce `E\d{3,4}` — `lib/widgets/e_number_inspector_sheet.dart`, `lib/screens/verdict_sheet.dart`
- [ ] [P3-UX] Construire l'onglet **Safe Pantry** (favoris VERTS vérifiés, réévaluation dynamique si un profil change, partage presse-papiers) — `lib/screens/pantry_screen.dart`, `lib/main.dart`, `lib/screens/verdict_sheet.dart`
- [ ] [P3-UX] Ajouter l'éditeur de **Custom Blacklist Rules** par membre dans `family_screen.dart` — `lib/widgets/custom_blacklist_sheet.dart`, `lib/screens/family_screen.dart`
- [ ] [P3-UX] Ajouter la carte **Weekly Serenity Telemetry** (`CustomPainter` 7 jours) et le bandeau **Recall & Reformulation Alert** — `lib/widgets/weekly_serenity_card.dart`, `lib/widgets/recall_alert_banner.dart`, `lib/screens/family_screen.dart`, `lib/screens/scanner_screen.dart`
- [ ] [P3-UX] Enrichir l'onglet **Réglages & Pro** : switch Obsidian Dark / Porcelain Light, sélecteur 4 langues (`FR/EN/ES/DE`), modale Export/Import JSON — `lib/screens/settings_screen.dart`, `lib/main.dart`
- [ ] [P4-QA] Ajouter les Widget Tests E2E complets (Onboarding 3 étapes, Dark Mode, 4 langues, E-Number sheet, Safe Pantry, Allergy Card) — `test/e2e_flows_test.dart`
- [ ] [P4-QA] Ajouter `.github/workflows/ci.yml` (`flutter analyze` + `flutter test`) et finaliser `CHANGELOG.md` — `.github/workflows/ci.yml`, `CHANGELOG.md`
