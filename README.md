# LabelIQ (AllergenShield) — Flutter

**Deterministic Fail-Safe Food, Cosmetics INCI & Foreign Menu Safety Scanner** — built with **Flutter 3 & Dart** (Mobile & Web, zero external dependencies, 100% offline-capable).

## Architecture Highlights
- **100% Deterministic Fail-Safe Safety Engine**: Allergen, hidden derivative (`E1105`, `sodium caseinate`, `E322`), pregnancy/INCI (`Retinyl Palmitate`, `Linalool`), and drug-food interaction (`grapefruit + Statins`) rules run deterministically on-device — never delegated to free-text LLM output.
- **Colorblind-Safe Verdicts**: Double-encoded `SAFE` (Shield+Check), `CAUTION` (Triangle+!), `DANGER` (Octagon+X), and `UNVERIFIED` fail-safe states.
- **Multi-Profile Family Mode & 5-Language Restaurant Allergy Card** (`FR`, `EN`, `JA`, `ES`, `DE`).

## Quick Start & Tests
```bash
flutter pub get
flutter test
flutter run
```
