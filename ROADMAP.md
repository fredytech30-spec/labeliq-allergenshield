# LabelIQ (AllergenShield) Flutter — Engineering Roadmap

Each item is a real, verifiable feature or quality upgrade. Mark `[x]` only after `flutter test --no-pub` passes 100%.

- [ ] Add Custom Ingredient Blacklist Rules (let users add any custom ingredient or E-number like `palm oil` or `E621` per profile)
- [ ] Add Safe Pantry (Favorites) tab & filter so families can bookmark verified GREEN products and share their list
- [ ] Expand `allergen_db.dart` with full EU 14 + FDA 9 allergens (add Mustard, Celery, Lupin, Sulfites, Molluscs) + unit tests
- [ ] Add Dark Mode (Obsidian `#0E1110` / Ivory `#F4F5F2`) toggle with persisted preference and AAA contrast check
- [ ] Add Product Recall & Reformulation Alert banner widget for previously scanned items
- [ ] Add Spanish (`ES`) and German (`DE`) full UI localization alongside `FR` and `EN`
- [ ] Add Ingredient E-Number Quick Lookup sheet (tap any `E1105`, `E322`, `E306` chip to inspect origin and allergen status)
- [ ] Add Multi-Language Menu Dish-by-Dish Breakdown card in `verdict_sheet.dart`
- [ ] Add Export / Import Family Profiles as JSON for backup or sharing with a partner/nanny
- [ ] Add comprehensive Widget Tests covering Onboarding step-by-step completion, Allergy Card language switch, and Paywall sheet
- [ ] Add GitHub Actions CI workflow (`.github/workflows/ci.yml`) running `flutter test`
- [ ] Add Weekly Serenity Summary card ("X risky ingredients avoided this week for your family")
