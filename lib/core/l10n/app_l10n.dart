import 'package:flutter/widgets.dart';

/// Supported UI languages for LabelIQ (AllergenShield).
enum AppLocale {
  fr(code: 'fr', upperCode: 'FR', nativeName: 'Français'),
  en(code: 'en', upperCode: 'EN', nativeName: 'English'),
  es(code: 'es', upperCode: 'ES', nativeName: 'Español'),
  de(code: 'de', upperCode: 'DE', nativeName: 'Deutsch');

  const AppLocale({
    required this.code,
    required this.upperCode,
    required this.nativeName,
  });

  final String code;
  final String upperCode;
  final String nativeName;

  Locale get flutterLocale => Locale(code);

  /// Cycles sequentially through FR -> EN -> ES -> DE -> FR.
  AppLocale get next {
    const List<AppLocale> all = AppLocale.values;
    return all[(index + 1) % all.length];
  }

  /// Resolves a language tag (e.g. `'en'`, `'EN'`, `'es-ES'`, `'de_DE'`),
  /// safely defaulting to [AppLocale.fr] for null or unrecognized inputs.
  static AppLocale fromCode(String? rawCode) {
    if (rawCode == null || rawCode.trim().isEmpty) {
      return AppLocale.fr;
    }
    final String normalized =
        rawCode.trim().toLowerCase().split(RegExp(r'[-_]')).first;
    for (final AppLocale locale in AppLocale.values) {
      if (locale.code == normalized) {
        return locale;
      }
    }
    return AppLocale.fr;
  }
}

/// Typed, immutable localization dictionary covering FR, EN, ES, and DE.
///
/// Every static field is registered in [toMap] so automated tests guarantee
/// zero empty strings and 100% key parity across all 4 supported languages.
@immutable
class AppL10n {
  const AppL10n({
    required this.locale,
    // App & Shell
    required this.appTitle,
    required this.appSubtitle,
    required this.navScanner,
    required this.navFamily,
    required this.navPantry,
    required this.navSettings,
    required this.trialBadge,
    required this.proBadge,
    required this.offlineOn,
    required this.offlineOff,
    // Onboarding
    required this.onboardingStep1Label,
    required this.onboardingStep2Label,
    required this.onboardingStep3Label,
    required this.onboardingHeadlineStep1,
    required this.onboardingSubtitleStep1,
    required this.onboardingHeadlineStep2,
    required this.onboardingSubtitleStep2,
    required this.onboardingHeadlineStep3,
    required this.onboardingSubtitleStep3,
    required this.familyDemoCta,
    required this.profileNameLabel,
    required this.profileNameHint,
    required this.defaultProfileName,
    required this.defaultProfileRelation,
    required this.foodAllergensEyebrow,
    required this.strictTraceTitle,
    required this.strictTraceSubtitle,
    required this.healthConditionsEyebrow,
    required this.skinInciEyebrow,
    required this.medicationsEyebrow,
    required this.passportEyebrow,
    required this.passportSubtitle,
    required this.monitoredSubstancesLabel,
    required this.activeRuleGroupsLabel,
    required this.backCta,
    required this.continueCta,
    required this.activateShieldCta,
    // Scanner
    required this.scannerHeadline,
    required this.noActiveProfile,
    required this.modeBarcode,
    required this.modeLabel,
    required this.modeMenu,
    required this.liveInspectorTitle,
    required this.failSafeBadge,
    required this.productNameHint,
    required this.hintBarcode,
    required this.hintLabel,
    required this.hintMenu,
    required this.testLowOcrLabel,
    required this.analyzeCta,
    required this.scenariosEyebrow,
    required this.manualScanBrand,
    required this.defaultProductBarcode,
    required this.defaultProductLabel,
    required this.defaultProductMenu,
    required this.sourceOffline,
    required this.sourceHybrid,
    required this.recallAlertBannerTitle,
    required this.recallAlertDismissCta,
    // Verdict Sheet & E-Numbers & Menu Breakdown
    required this.verdictSafeTitle,
    required this.verdictSafeSubtitle,
    required this.verdictSafeTag,
    required this.verdictCautionTitle,
    required this.verdictCautionSubtitle,
    required this.verdictCautionTag,
    required this.verdictDangerTitle,
    required this.verdictDangerSubtitle,
    required this.verdictDangerTag,
    required this.verdictUnverifiedTitle,
    required this.verdictUnverifiedSubtitle,
    required this.verdictUnverifiedTag,
    required this.sourceLabel,
    required this.familyBreakdownEyebrow,
    required this.detectedTriggersEyebrow,
    required this.matchedLabel,
    required this.translatedTextEyebrow,
    required this.saferAlternativesEyebrow,
    required this.menuDishesEyebrow,
    required this.eNumberLookupTitle,
    required this.eNumberOriginLabel,
    required this.eNumberRiskLabel,
    required this.shareAlertCta,
    required this.allergyCardCta,
    required this.clipboardAlertCopied,
    required this.medicalDisclaimer,
    // Family & Blacklist & Telemetry
    required this.familyTitle,
    required this.addCta,
    required this.addMemberTitle,
    required this.memberNameLabel,
    required this.memberNameHint,
    required this.memberRelationLabel,
    required this.memberRelationHint,
    required this.defaultMemberRelation,
    required this.allergensLabel,
    required this.conditionsLabel,
    required this.strictTraceModeLabel,
    required this.cancelCta,
    required this.saveCta,
    required this.strictTracesBadge,
    required this.allergyCardBannerTitle,
    required this.allergyCardBannerSubtitle,
    required this.openCta,
    required this.scanHistoryEyebrow,
    required this.filterAll,
    required this.filterDanger,
    required this.filterCaution,
    required this.filterSafe,
    required this.emptyHistoryFiltered,
    required this.customBlacklistTitle,
    required this.customBlacklistSubtitle,
    required this.customBlacklistHint,
    required this.customBlacklistNoteHint,
    required this.customBlacklistEmpty,
    required this.customBlacklistDuplicateError,
    required this.customBlacklistDeleteLabel,
    required this.customBlacklistSeverityLabel,
    required this.weeklySerenityTitle,
    required this.weeklySerenitySubtitle,
    // Safe Pantry
    required this.pantryTitle,
    required this.pantrySubtitle,
    required this.pantryEmptyTitle,
    required this.pantryEmptySubtitle,
    required this.pantrySaveCta,
    required this.pantrySavedBadge,
    required this.pantryRemoveCta,
    required this.pantryShareCta,
    required this.pantryShareCopied,
    required this.pantryReevaluatedBadge,
    // Settings, Paywall & Backup
    required this.settingsTitle,
    required this.proCardActiveTitle,
    required this.proCardUnlockTitle,
    required this.proCardSubtitle,
    required this.viewTrialCta,
    required this.languageLabel,
    required this.languageSubtitle,
    required this.darkModeLabel,
    required this.darkModeSubtitle,
    required this.offlineModeLabel,
    required this.offlineModeSubtitle,
    required this.allergyCardSubtitle,
    required this.rerunOnboardingTitle,
    required this.backupExportTitle,
    required this.backupExportSubtitle,
    required this.backupImportTitle,
    required this.backupImportSubtitle,
    required this.backupInvalidJsonError,
    required this.paywallEyebrow,
    required this.paywallHeadline,
    required this.paywallDay0Title,
    required this.paywallDay0Subtitle,
    required this.paywallDay5Title,
    required this.paywallDay5Subtitle,
    required this.paywallDay7Title,
    required this.paywallDay7Subtitle,
    required this.paywallTrialActiveCta,
    required this.paywallStartTrialCta,
    required this.paywallTrialActivatedToast,
    required this.paywallFootnote,
  });

  final AppLocale locale;

  // App & Shell
  final String appTitle;
  final String appSubtitle;
  final String navScanner;
  final String navFamily;
  final String navPantry;
  final String navSettings;
  final String trialBadge;
  final String proBadge;
  final String offlineOn;
  final String offlineOff;

  // Onboarding
  final String onboardingStep1Label;
  final String onboardingStep2Label;
  final String onboardingStep3Label;
  final String onboardingHeadlineStep1;
  final String onboardingSubtitleStep1;
  final String onboardingHeadlineStep2;
  final String onboardingSubtitleStep2;
  final String onboardingHeadlineStep3;
  final String onboardingSubtitleStep3;
  final String familyDemoCta;
  final String profileNameLabel;
  final String profileNameHint;
  final String defaultProfileName;
  final String defaultProfileRelation;
  final String foodAllergensEyebrow;
  final String strictTraceTitle;
  final String strictTraceSubtitle;
  final String healthConditionsEyebrow;
  final String skinInciEyebrow;
  final String medicationsEyebrow;
  final String passportEyebrow;
  final String passportSubtitle;
  final String monitoredSubstancesLabel;
  final String activeRuleGroupsLabel;
  final String backCta;
  final String continueCta;
  final String activateShieldCta;

  // Scanner
  final String scannerHeadline;
  final String noActiveProfile;
  final String modeBarcode;
  final String modeLabel;
  final String modeMenu;
  final String liveInspectorTitle;
  final String failSafeBadge;
  final String productNameHint;
  final String hintBarcode;
  final String hintLabel;
  final String hintMenu;
  final String testLowOcrLabel;
  final String analyzeCta;
  final String scenariosEyebrow;
  final String manualScanBrand;
  final String defaultProductBarcode;
  final String defaultProductLabel;
  final String defaultProductMenu;
  final String sourceOffline;
  final String sourceHybrid;
  final String recallAlertBannerTitle;
  final String recallAlertDismissCta;

  // Verdict Sheet & E-Numbers & Menu Breakdown
  final String verdictSafeTitle;
  final String verdictSafeSubtitle;
  final String verdictSafeTag;
  final String verdictCautionTitle;
  final String verdictCautionSubtitle;
  final String verdictCautionTag;
  final String verdictDangerTitle;
  final String verdictDangerSubtitle;
  final String verdictDangerTag;
  final String verdictUnverifiedTitle;
  final String verdictUnverifiedSubtitle;
  final String verdictUnverifiedTag;
  final String sourceLabel;
  final String familyBreakdownEyebrow;
  final String detectedTriggersEyebrow;
  final String matchedLabel;
  final String translatedTextEyebrow;
  final String saferAlternativesEyebrow;
  final String menuDishesEyebrow;
  final String eNumberLookupTitle;
  final String eNumberOriginLabel;
  final String eNumberRiskLabel;
  final String shareAlertCta;
  final String allergyCardCta;
  final String clipboardAlertCopied;
  final String medicalDisclaimer;

  // Family & Blacklist & Telemetry
  final String familyTitle;
  final String addCta;
  final String addMemberTitle;
  final String memberNameLabel;
  final String memberNameHint;
  final String memberRelationLabel;
  final String memberRelationHint;
  final String defaultMemberRelation;
  final String allergensLabel;
  final String conditionsLabel;
  final String strictTraceModeLabel;
  final String cancelCta;
  final String saveCta;
  final String strictTracesBadge;
  final String allergyCardBannerTitle;
  final String allergyCardBannerSubtitle;
  final String openCta;
  final String scanHistoryEyebrow;
  final String filterAll;
  final String filterDanger;
  final String filterCaution;
  final String filterSafe;
  final String emptyHistoryFiltered;
  final String customBlacklistTitle;
  final String customBlacklistSubtitle;
  final String customBlacklistHint;
  final String customBlacklistNoteHint;
  final String customBlacklistEmpty;
  final String customBlacklistDuplicateError;
  final String customBlacklistDeleteLabel;
  final String customBlacklistSeverityLabel;
  final String weeklySerenityTitle;
  final String weeklySerenitySubtitle;

  // Safe Pantry
  final String pantryTitle;
  final String pantrySubtitle;
  final String pantryEmptyTitle;
  final String pantryEmptySubtitle;
  final String pantrySaveCta;
  final String pantrySavedBadge;
  final String pantryRemoveCta;
  final String pantryShareCta;
  final String pantryShareCopied;
  final String pantryReevaluatedBadge;

  // Settings, Paywall & Backup
  final String settingsTitle;
  final String proCardActiveTitle;
  final String proCardUnlockTitle;
  final String proCardSubtitle;
  final String viewTrialCta;
  final String languageLabel;
  final String languageSubtitle;
  final String darkModeLabel;
  final String darkModeSubtitle;
  final String offlineModeLabel;
  final String offlineModeSubtitle;
  final String allergyCardSubtitle;
  final String rerunOnboardingTitle;
  final String backupExportTitle;
  final String backupExportSubtitle;
  final String backupImportTitle;
  final String backupImportSubtitle;
  final String backupInvalidJsonError;
  final String paywallEyebrow;
  final String paywallHeadline;
  final String paywallDay0Title;
  final String paywallDay0Subtitle;
  final String paywallDay5Title;
  final String paywallDay5Subtitle;
  final String paywallDay7Title;
  final String paywallDay7Subtitle;
  final String paywallTrialActiveCta;
  final String paywallStartTrialCta;
  final String paywallTrialActivatedToast;
  final String paywallFootnote;

  // Parameterized helpers
  String presetsCountLabel(int count) {
    switch (locale) {
      case AppLocale.fr:
        return '$count démos';
      case AppLocale.en:
        return '$count presets';
      case AppLocale.es:
        return '$count ejemplos';
      case AppLocale.de:
        return '$count Vorlagen';
    }
  }

  String ocrConfidenceLabel(int percent) {
    return 'OCR $percent%';
  }

  String monitoredCountLabel(int count) {
    switch (locale) {
      case AppLocale.fr:
        return '$count substances surveillées simultanément.';
      case AppLocale.en:
        return '$count monitored substances evaluated simultaneously.';
      case AppLocale.es:
        return '$count sustancias evaluadas simultáneamente.';
      case AppLocale.de:
        return '$count überwachte Stoffe gleichzeitig geprüft.';
    }
  }

  String monitoredSummary(int substances, int rules) {
    switch (locale) {
      case AppLocale.fr:
        return '$substances substances surveillées · $rules groupes actifs';
      case AppLocale.en:
        return '$substances monitored substances · $rules active rule groups';
      case AppLocale.es:
        return '$substances sustancias vigiladas · $rules grupos activos';
      case AppLocale.de:
        return '$substances überwachte Stoffe · $rules aktive Gruppen';
    }
  }

  String allergyCardCopiedLabel(String langCode) {
    switch (locale) {
      case AppLocale.fr:
        return 'Carte allergies ($langCode) copiée.';
      case AppLocale.en:
        return 'Allergy card ($langCode) copied.';
      case AppLocale.es:
        return 'Tarjeta de alergias ($langCode) copiada.';
      case AppLocale.de:
        return 'Allergiekarte ($langCode) kopiert.';
    }
  }

  String pantryAlertSummary(int count) {
    switch (locale) {
      case AppLocale.fr:
        return count == 1 ? '1 alerte profil' : '$count alertes profil';
      case AppLocale.en:
        return count == 1 ? '1 profile alert' : '$count profile alerts';
      case AppLocale.es:
        return count == 1 ? '1 alerta de perfil' : '$count alertas de perfil';
      case AppLocale.de:
        return count == 1 ? '1 Profil-Warnung' : '$count Profil-Warnungen';
    }
  }

  /// Localized short weekday label for ISO weekday `1` (Mon) .. `7` (Sun).
  String weekdayInitial(int weekday) {
    final int idx = (weekday - 1).clamp(0, 6);
    switch (locale) {
      case AppLocale.fr:
        return const <String>['L', 'M', 'M', 'J', 'V', 'S', 'D'][idx];
      case AppLocale.en:
        return const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'][idx];
      case AppLocale.es:
        return const <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'][idx];
      case AppLocale.de:
        return const <String>['M', 'D', 'M', 'D', 'F', 'S', 'S'][idx];
    }
  }

  /// Localized badge label distinguishing product recalls from reformulations.
  String recallKindBadge(bool isReformulation) {
    switch (locale) {
      case AppLocale.fr:
        return isReformulation ? 'Reformulation' : 'Rappel';
      case AppLocale.en:
        return isReformulation ? 'Reformulation' : 'Recall';
      case AppLocale.es:
        return isReformulation ? 'Reformulación' : 'Retirada';
      case AppLocale.de:
        return isReformulation ? 'Rezeptur' : 'Rückruf';
    }
  }

  /// Localized lot number pill label.
  String recallLotLabel(String lot) {
    switch (locale) {
      case AppLocale.fr:
        return 'Lot $lot';
      case AppLocale.en:
        return 'Lot $lot';
      case AppLocale.es:
        return 'Lote $lot';
      case AppLocale.de:
        return 'Charge $lot';
    }
  }

  /// Localized confirmation toast shown when a recall alert is dismissed.
  String recallDismissedToast(String productName) {
    switch (locale) {
      case AppLocale.fr:
        return 'Alerte marquée comme lue : $productName.';
      case AppLocale.en:
        return 'Alert marked as read: $productName.';
      case AppLocale.es:
        return 'Alerta marcada como leída: $productName.';
      case AppLocale.de:
        return 'Warnung als gelesen markiert: $productName.';
    }
  }

  /// Localized 7-day telemetry scan count summary (`total` scans).
  String weeklyScansTotalLabel(int total) {
    switch (locale) {
      case AppLocale.fr:
        return total == 1 ? '1 scan / 7j' : '$total scans / 7j';
      case AppLocale.en:
        return total == 1 ? '1 scan / 7d' : '$total scans / 7d';
      case AppLocale.es:
        return total == 1 ? '1 escaneo / 7d' : '$total escaneos / 7d';
      case AppLocale.de:
        return total == 1 ? '1 Scan / 7T' : '$total Scans / 7T';
    }
  }

  String get eNumberSectionEyebrow {
    switch (locale) {
      case AppLocale.fr:
        return 'ADDITIFS E-NUMBER DÉTECTÉS';
      case AppLocale.en:
        return 'DETECTED E-NUMBER ADDITIVES';
      case AppLocale.es:
        return 'ADITIVOS E-NUMBER DETECTADOS';
      case AppLocale.de:
        return 'ERKANNTE E-NUMMER-ZUSATZSTOFFE';
    }
  }

  String get eNumberTapHint {
    switch (locale) {
      case AppLocale.fr:
        return 'Appuyez sur une puce pour inspecter l’origine et les risques.';
      case AppLocale.en:
        return 'Tap any chip to inspect origin & allergen risk.';
      case AppLocale.es:
        return 'Toca una ficha para ver origen y riesgo alérgico.';
      case AppLocale.de:
        return 'Tippen für Herkunft & Allergierisiko.';
    }
  }

  String get eNumberFunctionLabel {
    switch (locale) {
      case AppLocale.fr:
        return 'Fonction';
      case AppLocale.en:
        return 'Function';
      case AppLocale.es:
        return 'Función';
      case AppLocale.de:
        return 'Funktion';
    }
  }

  String get eNumberDietaryLabel {
    switch (locale) {
      case AppLocale.fr:
        return 'Compatibilité alimentaire';
      case AppLocale.en:
        return 'Dietary compatibility';
      case AppLocale.es:
        return 'Compatibilidad alimentaria';
      case AppLocale.de:
        return 'Ernährungshinweise';
    }
  }

  String eNumberVeganStatus(bool isVegan) {
    switch (locale) {
      case AppLocale.fr:
        return isVegan ? 'Végan' : 'Non végan';
      case AppLocale.en:
        return isVegan ? 'Vegan' : 'Not vegan';
      case AppLocale.es:
        return isVegan ? 'Vegano' : 'No vegano';
      case AppLocale.de:
        return isVegan ? 'Vegan' : 'Nicht vegan';
    }
  }

  String eNumberVegetarianStatus(bool isVegetarian) {
    switch (locale) {
      case AppLocale.fr:
        return isVegetarian ? 'Végétarien' : 'Non végétarien';
      case AppLocale.en:
        return isVegetarian ? 'Vegetarian' : 'Not vegetarian';
      case AppLocale.es:
        return isVegetarian ? 'Vegetariano' : 'No vegetariano';
      case AppLocale.de:
        return isVegetarian ? 'Vegetarisch' : 'Nicht vegetarisch';
    }
  }

  String get eNumberLinkedRulesLabel {
    switch (locale) {
      case AppLocale.fr:
        return 'Règles allergènes liées';
      case AppLocale.en:
        return 'Linked allergen rules';
      case AppLocale.es:
        return 'Reglas de alérgenos vinculadas';
      case AppLocale.de:
        return 'Verknüpfte Allergenregeln';
    }
  }

  String get eNumberUnknownTitle {
    switch (locale) {
      case AppLocale.fr:
        return 'Additif hors catalogue prioritaire';
      case AppLocale.en:
        return 'Additive not in critical catalog';
      case AppLocale.es:
        return 'Aditivo fuera del catálogo crítico';
      case AppLocale.de:
        return 'Zusatzstoff nicht im Kritisch-Katalog';
    }
  }

  String get eNumberUnknownSubtitle {
    switch (locale) {
      case AppLocale.fr:
        return 'Ce code E-number ne figure pas parmi les dérivés allergènes critiques. Par principe Fail-Safe, vérifiez l’emballage physique et l’origine exacte auprès du fabricant.';
      case AppLocale.en:
        return 'This E-number is not listed among critical allergen derivatives. Under Fail-Safe policy, verify the physical packaging and source origin with the manufacturer.';
      case AppLocale.es:
        return 'Este código E-number no figura en el catálogo de alérgenos críticos. Por principio Fail-Safe, verifica el envase físico y el origen con el fabricante.';
      case AppLocale.de:
        return 'Diese E-Nummer ist nicht im Katalog kritischer Allergen-Derivate gelistet. Prüfen Sie nach dem Fail-Safe-Prinzip stets Verpackung und Herkunft.';
    }
  }

  String get eNumberCopySummaryCta {
    switch (locale) {
      case AppLocale.fr:
        return 'Copier la fiche';
      case AppLocale.en:
        return 'Copy Summary';
      case AppLocale.es:
        return 'Copiar ficha';
      case AppLocale.de:
        return 'Kurzinfo kopieren';
    }
  }

  String eNumberSummaryCopied(String code) {
    switch (locale) {
      case AppLocale.fr:
        return 'Fiche $code copiée dans le presse-papiers.';
      case AppLocale.en:
        return '$code summary copied to clipboard.';
      case AppLocale.es:
        return 'Ficha de $code copiada al portapapeles.';
      case AppLocale.de:
        return 'Info zu $code in die Zwischenablage kopiert.';
    }
  }

  /// Exposes all static localized keys for exhaustive automated verification.
  Map<String, String> toMap() => <String, String>{
        'appTitle': appTitle,
        'appSubtitle': appSubtitle,
        'navScanner': navScanner,
        'navFamily': navFamily,
        'navPantry': navPantry,
        'navSettings': navSettings,
        'trialBadge': trialBadge,
        'proBadge': proBadge,
        'offlineOn': offlineOn,
        'offlineOff': offlineOff,
        'onboardingStep1Label': onboardingStep1Label,
        'onboardingStep2Label': onboardingStep2Label,
        'onboardingStep3Label': onboardingStep3Label,
        'onboardingHeadlineStep1': onboardingHeadlineStep1,
        'onboardingSubtitleStep1': onboardingSubtitleStep1,
        'onboardingHeadlineStep2': onboardingHeadlineStep2,
        'onboardingSubtitleStep2': onboardingSubtitleStep2,
        'onboardingHeadlineStep3': onboardingHeadlineStep3,
        'onboardingSubtitleStep3': onboardingSubtitleStep3,
        'familyDemoCta': familyDemoCta,
        'profileNameLabel': profileNameLabel,
        'profileNameHint': profileNameHint,
        'defaultProfileName': defaultProfileName,
        'defaultProfileRelation': defaultProfileRelation,
        'foodAllergensEyebrow': foodAllergensEyebrow,
        'strictTraceTitle': strictTraceTitle,
        'strictTraceSubtitle': strictTraceSubtitle,
        'healthConditionsEyebrow': healthConditionsEyebrow,
        'skinInciEyebrow': skinInciEyebrow,
        'medicationsEyebrow': medicationsEyebrow,
        'passportEyebrow': passportEyebrow,
        'passportSubtitle': passportSubtitle,
        'monitoredSubstancesLabel': monitoredSubstancesLabel,
        'activeRuleGroupsLabel': activeRuleGroupsLabel,
        'backCta': backCta,
        'continueCta': continueCta,
        'activateShieldCta': activateShieldCta,
        'scannerHeadline': scannerHeadline,
        'noActiveProfile': noActiveProfile,
        'modeBarcode': modeBarcode,
        'modeLabel': modeLabel,
        'modeMenu': modeMenu,
        'liveInspectorTitle': liveInspectorTitle,
        'failSafeBadge': failSafeBadge,
        'productNameHint': productNameHint,
        'hintBarcode': hintBarcode,
        'hintLabel': hintLabel,
        'hintMenu': hintMenu,
        'testLowOcrLabel': testLowOcrLabel,
        'analyzeCta': analyzeCta,
        'scenariosEyebrow': scenariosEyebrow,
        'manualScanBrand': manualScanBrand,
        'defaultProductBarcode': defaultProductBarcode,
        'defaultProductLabel': defaultProductLabel,
        'defaultProductMenu': defaultProductMenu,
        'sourceOffline': sourceOffline,
        'sourceHybrid': sourceHybrid,
        'recallAlertBannerTitle': recallAlertBannerTitle,
        'recallAlertDismissCta': recallAlertDismissCta,
        'verdictSafeTitle': verdictSafeTitle,
        'verdictSafeSubtitle': verdictSafeSubtitle,
        'verdictSafeTag': verdictSafeTag,
        'verdictCautionTitle': verdictCautionTitle,
        'verdictCautionSubtitle': verdictCautionSubtitle,
        'verdictCautionTag': verdictCautionTag,
        'verdictDangerTitle': verdictDangerTitle,
        'verdictDangerSubtitle': verdictDangerSubtitle,
        'verdictDangerTag': verdictDangerTag,
        'verdictUnverifiedTitle': verdictUnverifiedTitle,
        'verdictUnverifiedSubtitle': verdictUnverifiedSubtitle,
        'verdictUnverifiedTag': verdictUnverifiedTag,
        'sourceLabel': sourceLabel,
        'familyBreakdownEyebrow': familyBreakdownEyebrow,
        'detectedTriggersEyebrow': detectedTriggersEyebrow,
        'matchedLabel': matchedLabel,
        'translatedTextEyebrow': translatedTextEyebrow,
        'saferAlternativesEyebrow': saferAlternativesEyebrow,
        'menuDishesEyebrow': menuDishesEyebrow,
        'eNumberLookupTitle': eNumberLookupTitle,
        'eNumberOriginLabel': eNumberOriginLabel,
        'eNumberRiskLabel': eNumberRiskLabel,
        'shareAlertCta': shareAlertCta,
        'allergyCardCta': allergyCardCta,
        'clipboardAlertCopied': clipboardAlertCopied,
        'medicalDisclaimer': medicalDisclaimer,
        'familyTitle': familyTitle,
        'addCta': addCta,
        'addMemberTitle': addMemberTitle,
        'memberNameLabel': memberNameLabel,
        'memberNameHint': memberNameHint,
        'memberRelationLabel': memberRelationLabel,
        'memberRelationHint': memberRelationHint,
        'defaultMemberRelation': defaultMemberRelation,
        'allergensLabel': allergensLabel,
        'conditionsLabel': conditionsLabel,
        'strictTraceModeLabel': strictTraceModeLabel,
        'cancelCta': cancelCta,
        'saveCta': saveCta,
        'strictTracesBadge': strictTracesBadge,
        'allergyCardBannerTitle': allergyCardBannerTitle,
        'allergyCardBannerSubtitle': allergyCardBannerSubtitle,
        'openCta': openCta,
        'scanHistoryEyebrow': scanHistoryEyebrow,
        'filterAll': filterAll,
        'filterDanger': filterDanger,
        'filterCaution': filterCaution,
        'filterSafe': filterSafe,
        'emptyHistoryFiltered': emptyHistoryFiltered,
        'customBlacklistTitle': customBlacklistTitle,
        'customBlacklistSubtitle': customBlacklistSubtitle,
        'customBlacklistHint': customBlacklistHint,
        'customBlacklistNoteHint': customBlacklistNoteHint,
        'customBlacklistEmpty': customBlacklistEmpty,
        'customBlacklistDuplicateError': customBlacklistDuplicateError,
        'customBlacklistDeleteLabel': customBlacklistDeleteLabel,
        'customBlacklistSeverityLabel': customBlacklistSeverityLabel,
        'weeklySerenityTitle': weeklySerenityTitle,
        'weeklySerenitySubtitle': weeklySerenitySubtitle,
        'pantryTitle': pantryTitle,
        'pantrySubtitle': pantrySubtitle,
        'pantryEmptyTitle': pantryEmptyTitle,
        'pantryEmptySubtitle': pantryEmptySubtitle,
        'pantrySaveCta': pantrySaveCta,
        'pantrySavedBadge': pantrySavedBadge,
        'pantryRemoveCta': pantryRemoveCta,
        'pantryShareCta': pantryShareCta,
        'pantryShareCopied': pantryShareCopied,
        'pantryReevaluatedBadge': pantryReevaluatedBadge,
        'settingsTitle': settingsTitle,
        'proCardActiveTitle': proCardActiveTitle,
        'proCardUnlockTitle': proCardUnlockTitle,
        'proCardSubtitle': proCardSubtitle,
        'viewTrialCta': viewTrialCta,
        'languageLabel': languageLabel,
        'languageSubtitle': languageSubtitle,
        'darkModeLabel': darkModeLabel,
        'darkModeSubtitle': darkModeSubtitle,
        'offlineModeLabel': offlineModeLabel,
        'offlineModeSubtitle': offlineModeSubtitle,
        'allergyCardSubtitle': allergyCardSubtitle,
        'rerunOnboardingTitle': rerunOnboardingTitle,
        'backupExportTitle': backupExportTitle,
        'backupExportSubtitle': backupExportSubtitle,
        'backupImportTitle': backupImportTitle,
        'backupImportSubtitle': backupImportSubtitle,
        'backupInvalidJsonError': backupInvalidJsonError,
        'paywallEyebrow': paywallEyebrow,
        'paywallHeadline': paywallHeadline,
        'paywallDay0Title': paywallDay0Title,
        'paywallDay0Subtitle': paywallDay0Subtitle,
        'paywallDay5Title': paywallDay5Title,
        'paywallDay5Subtitle': paywallDay5Subtitle,
        'paywallDay7Title': paywallDay7Title,
        'paywallDay7Subtitle': paywallDay7Subtitle,
        'paywallTrialActiveCta': paywallTrialActiveCta,
        'paywallStartTrialCta': paywallStartTrialCta,
        'paywallTrialActivatedToast': paywallTrialActivatedToast,
        'paywallFootnote': paywallFootnote,
      };

  static const AppL10n fr = AppL10n(
    locale: AppLocale.fr,
    appTitle: 'LabelIQ',
    appSubtitle: 'Bouclier Allergènes',
    navScanner: 'Scanner',
    navFamily: 'Famille',
    navPantry: 'Garde-manger',
    navSettings: 'Réglages & Pro',
    trialBadge: 'Essai 7j',
    proBadge: 'PRO',
    offlineOn: 'Hors-ligne',
    offlineOff: 'En ligne',
    onboardingStep1Label: '1. Allergies',
    onboardingStep2Label: '2. Santé',
    onboardingStep3Label: '3. Peau & Trait.',
    onboardingHeadlineStep1: 'Configurez votre bouclier\nde sécurité déterministe.',
    onboardingSubtitleStep1:
        'Sélectionnez les allergènes, dérivés cachés (E1105, E322) et la tolérance aux traces.',
    onboardingHeadlineStep2: 'Grossesse & conditions\ncliniques.',
    onboardingSubtitleStep2:
        'Surveillez les rétinoïdes, laits crus, sirops glycémiques ou facteurs d’hypertension.',
    onboardingHeadlineStep3:
        'Sensibilités cutanées &\ninteractions médicamenteuses.',
    onboardingSubtitleStep3:
        'Détectez les allergènes INCI et interactions médicament-aliment (pamplemousse + statines).',
    familyDemoCta: 'Démo Famille',
    profileNameLabel: 'Prénom du profil (optionnel)',
    profileNameHint: 'ex. Claire, Léo...',
    defaultProfileName: 'Mon Profil',
    defaultProfileRelation: 'Bouclier Principal',
    foodAllergensEyebrow: 'ALLERGÈNES ALIMENTAIRES',
    strictTraceTitle: 'Protection Stricte Traces',
    strictTraceSubtitle:
        'Classer « Peut contenir des traces de… » en DANGER plutôt que Prudence.',
    healthConditionsEyebrow: 'CONDITIONS DE SANTÉ',
    skinInciEyebrow: 'PEAU & COSMÉTIQUES INCI',
    medicationsEyebrow: 'TRAITEMENTS EN COURS',
    passportEyebrow: 'PASSEPORT BOUCLIER SANTÉ',
    passportSubtitle: 'Règles 100 % Déterministes Hors-Ligne · Zéro Latence',
    monitoredSubstancesLabel: 'Substances Surveillées',
    activeRuleGroupsLabel: 'Règles Actives',
    backCta: 'Retour',
    continueCta: 'Continuer',
    activateShieldCta: 'Activer mon Bouclier',
    scannerHeadline: 'Verdict de sécurité instantané\npour toute la famille.',
    noActiveProfile: 'Aucun profil actif',
    modeBarcode: 'Code-barres',
    modeLabel: 'Étiquette',
    modeMenu: 'Menu 40+',
    liveInspectorTitle: 'Analyseur d’Ingrédients',
    failSafeBadge: 'Fail-Safe ≥85%',
    productNameHint: 'Nom du produit ou plat (optionnel)',
    hintBarcode:
        'Collez les ingrédients du produit (ex. Farine de blé, E1105, traces d’arachide…)',
    hintLabel:
        'Collez une étiquette alimentaire ou INCI (ex. Aqua, Retinyl Palmitate, Parfum…)',
    hintMenu:
        'Collez un menu étranger (ex. Tempura udon, dashi crevette, huile de sésame…)',
    testLowOcrLabel: 'Tester OCR flou (68 %)',
    analyzeCta: 'Analyser',
    scenariosEyebrow: 'SCÉNARIOS RÉELS (1 CLIC)',
    manualScanBrand: 'Scan Manuel / OCR',
    defaultProductBarcode: 'Produit Code-barres',
    defaultProductLabel: 'Étiquette Analysée',
    defaultProductMenu: 'Plat de Menu Traduit',
    sourceOffline: 'Moteur Déterministe Local (Hors-ligne)',
    sourceHybrid: 'Vérification Hybride LabelIQ',
    recallAlertBannerTitle: 'Alerte Rappel & Reformulation',
    recallAlertDismissCta: 'Marquer comme lu',
    verdictSafeTitle: 'SÛR POUR LA FAMILLE',
    verdictSafeSubtitle:
        'Aucun allergène, irritant INCI ou interaction détecté.',
    verdictSafeTag: 'Sûr',
    verdictCautionTitle: 'PRUDENCE REQUISE',
    verdictCautionSubtitle:
        'Contient des traces, sensibilisants ou ingrédients à surveiller.',
    verdictCautionTag: 'Prudence',
    verdictDangerTitle: 'DANGER — À ÉVITER',
    verdictDangerSubtitle:
        'Allergène direct, trace stricte, risque grossesse ou interaction détectée.',
    verdictDangerTag: 'Danger',
    verdictUnverifiedTitle: 'NON VÉRIFIÉ — CONTRÔLER',
    verdictUnverifiedSubtitle:
        'Fail-Safe actif : confiance OCR < 85 % ou liste d’ingrédients incomplète.',
    verdictUnverifiedTag: 'Incertain',
    sourceLabel: 'Source',
    familyBreakdownEyebrow: 'VERDICT PAR MEMBRE',
    detectedTriggersEyebrow: 'DÉCLENCHEURS DÉTECTÉS',
    matchedLabel: 'Détecté',
    translatedTextEyebrow: 'TEXTE ORIGINAL & TRADUIT',
    saferAlternativesEyebrow: 'ALTERNATIVES PLUS SÛRES',
    menuDishesEyebrow: 'DÉTAIL PLAT PAR PLAT',
    eNumberLookupTitle: 'Inspecteur Additif E-Number',
    eNumberOriginLabel: 'Origine',
    eNumberRiskLabel: 'Risque allergène / intolérance',
    shareAlertCta: 'Partager Alerte',
    allergyCardCta: 'Carte Allergies',
    clipboardAlertCopied: 'Alerte famille copiée dans le presse-papiers.',
    medicalDisclaimer:
        'Outil d’aide informatif uniquement — ne constitue pas un dispositif médical. Vérifiez toujours l’emballage physique et consultez un médecin en cas d’allergie sévère.',
    familyTitle: 'Bouclier Famille',
    addCta: 'Ajouter',
    addMemberTitle: 'Ajouter un Membre',
    memberNameLabel: 'Prénom',
    memberNameHint: 'ex. Maya',
    memberRelationLabel: 'Lien',
    memberRelationHint: 'ex. Fille · 4 ans',
    defaultMemberRelation: 'Membre Famille',
    allergensLabel: 'Allergènes',
    conditionsLabel: 'Conditions',
    strictTraceModeLabel: 'Traces strictes',
    cancelCta: 'Annuler',
    saveCta: 'Enregistrer',
    strictTracesBadge: 'Traces Strictes',
    allergyCardBannerTitle: 'Carte Allergies Restaurant',
    allergyCardBannerSubtitle: 'À montrer au serveur en FR, EN, JA, ES, DE.',
    openCta: 'Ouvrir',
    scanHistoryEyebrow: 'HISTORIQUE DES SCANS',
    filterAll: 'Tous',
    filterDanger: 'Danger',
    filterCaution: 'Prudence',
    filterSafe: 'Sûr',
    emptyHistoryFiltered: 'Aucun scan ne correspond à ce filtre.',
    customBlacklistTitle: 'Liste noire personnalisée',
    customBlacklistSubtitle:
        'Ajoutez des ingrédients ou additifs spécifiques à exclure pour ce membre.',
    customBlacklistHint: 'ex. huile de palme, E621, carraghénane',
    customBlacklistNoteHint: 'Note ou raison clinique (optionnel)',
    customBlacklistEmpty: 'Aucune règle personnalisée configurée.',
    customBlacklistDuplicateError:
        'Saisissez un ingrédient unique non déjà présent.',
    customBlacklistDeleteLabel: 'Supprimer la règle',
    customBlacklistSeverityLabel: 'Sévérité',
    weeklySerenityTitle: 'Sérénité hebdomadaire (7 jours)',
    weeklySerenitySubtitle: 'Ratio de scans sûrs vs alertes détectées.',
    pantryTitle: 'Garde-manger Sûr',
    pantrySubtitle:
        'Favoris vérifiés, réévalués automatiquement si un profil change.',
    pantryEmptyTitle: 'Votre garde-manger est vide',
    pantryEmptySubtitle:
        'Enregistrez un produit SÛR depuis un verdict pour le retrouver ici.',
    pantrySaveCta: 'Ajouter au Garde-manger',
    pantrySavedBadge: 'Dans le Garde-manger',
    pantryRemoveCta: 'Retirer',
    pantryShareCta: 'Partager la liste sûre',
    pantryShareCopied: 'Liste du garde-manger sûr copiée dans le presse-papiers.',
    pantryReevaluatedBadge: 'Réévalué',
    settingsTitle: 'Réglages & Pro',
    proCardActiveTitle: 'Essai LabelIQ Pro Actif',
    proCardUnlockTitle: 'Passez à LabelIQ Famille Pro',
    proCardSubtitle:
        'Profils famille illimités, OCR menus 40+ langues et sécurité cosmétique INCI hors-ligne.',
    viewTrialCta: 'Voir l’Essai Gratuit 7 Jours',
    languageLabel: 'Langue de l’interface',
    languageSubtitle: 'Basculer instantanément entre FR, EN, ES et DE.',
    darkModeLabel: 'Thème Obsidian Dark',
    darkModeSubtitle: 'Mode nuit contraste AAA faible éblouissement.',
    offlineModeLabel: 'Mode Hors-Ligne Prioritaire',
    offlineModeSubtitle:
        'Exécuter 100 % des règles allergènes en local sur l’appareil.',
    allergyCardSubtitle: 'FR · EN · JA · ES · DE',
    rerunOnboardingTitle: 'Relancer l’Assistant Profil',
    backupExportTitle: 'Exporter la sauvegarde JSON',
    backupExportSubtitle:
        'Copier vos profils et règles personnalisées (schemaVersion: 1).',
    backupImportTitle: 'Importer une sauvegarde JSON',
    backupImportSubtitle:
        'Restaurer des profils depuis un export JSON validé.',
    backupInvalidJsonError:
        'Sauvegarde JSON invalide ou version de schéma non supportée.',
    paywallEyebrow: 'LABELIQ FAMILLE PRO',
    paywallHeadline: 'Démarrez votre essai gratuit\nde 7 jours. Sans surprise.',
    paywallDay0Title: 'Aujourd’hui — Accès Complet',
    paywallDay0Subtitle:
        'Profils famille illimités, Menu 40+ OCR & cosmétiques INCI.',
    paywallDay5Title: 'Jour 5 — Rappel Transparent',
    paywallDay5Subtitle:
        'Notification envoyée 48 h avant la fin de l’essai.',
    paywallDay7Title: 'Jour 7 — Abonnement Annuel',
    paywallDay7Subtitle: '39,99 €/an (3,33 €/mois). Annulable en un clic.',
    paywallTrialActiveCta: 'Essai Déjà Actif',
    paywallStartTrialCta: 'Essayer Gratuitement 7 Jours',
    paywallTrialActivatedToast: 'Essai gratuit 7 jours LabelIQ Pro activé (démo).',
    paywallFootnote: '0 € facturé aujourd’hui · Annulation à tout moment',
  );

  static const AppL10n en = AppL10n(
    locale: AppLocale.en,
    appTitle: 'LabelIQ',
    appSubtitle: 'AllergenShield',
    navScanner: 'Scanner',
    navFamily: 'Family',
    navPantry: 'Safe Pantry',
    navSettings: 'Settings & Pro',
    trialBadge: '7d Free',
    proBadge: 'PRO',
    offlineOn: 'Offline On',
    offlineOff: 'Online',
    onboardingStep1Label: '1. Allergies',
    onboardingStep2Label: '2. Health',
    onboardingStep3Label: '3. Skin & Meds',
    onboardingHeadlineStep1: 'Build your deterministic\nsafety shield.',
    onboardingSubtitleStep1:
        'Select food allergens, hidden derivatives (E1105, E322), and trace sensitivity.',
    onboardingHeadlineStep2: 'Pregnancy & clinical\nhealth rules.',
    onboardingSubtitleStep2:
        'Monitor retinoids, raw milk, glycemic syrups, or blood-pressure triggers.',
    onboardingHeadlineStep3: 'Skin sensitivities &\nmedication interactions.',
    onboardingSubtitleStep3:
        'Detect INCI fragrance allergens and drug-food conflicts like grapefruit + statins.',
    familyDemoCta: 'Family Demo',
    profileNameLabel: 'Profile Name (optional)',
    profileNameHint: 'e.g. Claire, Leo...',
    defaultProfileName: 'My Profile',
    defaultProfileRelation: 'Primary Shield',
    foodAllergensEyebrow: 'FOOD ALLERGENS',
    strictTraceTitle: 'Strict Trace Protection',
    strictTraceSubtitle:
        'Flag "May contain traces of..." as DANGER instead of Caution.',
    healthConditionsEyebrow: 'HEALTH CONDITIONS',
    skinInciEyebrow: 'SKIN & INCI',
    medicationsEyebrow: 'MEDICATIONS',
    passportEyebrow: 'SAFETY SHIELD PASSPORT',
    passportSubtitle: '100% On-Device Deterministic Rules · Zero Cloud Delay',
    monitoredSubstancesLabel: 'Monitored Substances',
    activeRuleGroupsLabel: 'Active Rule Groups',
    backCta: 'Back',
    continueCta: 'Continue',
    activateShieldCta: 'Activate Safety Shield',
    scannerHeadline: 'Instant safety verdict\nfor your whole table.',
    noActiveProfile: 'No active profile',
    modeBarcode: 'Barcode',
    modeLabel: 'Label',
    modeMenu: 'Menu 40+',
    liveInspectorTitle: 'Live Ingredient Inspector',
    failSafeBadge: 'Fail-Safe ≥85%',
    productNameHint: 'Product or dish name (optional)',
    hintBarcode:
        'Paste barcode ingredients (e.g. Wheat flour, E1105, may contain peanuts...)',
    hintLabel:
        'Paste food or INCI label (e.g. Aqua, Retinyl Palmitate, Parfum, Linalool...)',
    hintMenu:
        'Paste foreign menu text (e.g. Tempura udon, shrimp dashi, sesame oil...)',
    testLowOcrLabel: 'Test blurry OCR (68%)',
    analyzeCta: 'Analyze',
    scenariosEyebrow: 'REAL-LIFE SCENARIOS',
    manualScanBrand: 'Manual / OCR Scan',
    defaultProductBarcode: 'Scanned Barcode Item',
    defaultProductLabel: 'Scanned Ingredient Label',
    defaultProductMenu: 'Translated Menu Dish',
    sourceOffline: 'On-Device Deterministic Engine (Offline)',
    sourceHybrid: 'LabelIQ Hybrid Verification',
    recallAlertBannerTitle: 'Recall & Reformulation Alert',
    recallAlertDismissCta: 'Mark as read',
    verdictSafeTitle: 'SAFE FOR FAMILY',
    verdictSafeSubtitle:
        'No monitored allergens, INCI triggers, or drug interactions found.',
    verdictSafeTag: 'Safe',
    verdictCautionTitle: 'CAUTION ADVISED',
    verdictCautionSubtitle:
        'Contains potential sensitizers, traces, or moderate watch ingredients.',
    verdictCautionTag: 'Caution',
    verdictDangerTitle: 'DO NOT USE / AVOID',
    verdictDangerSubtitle:
        'Direct allergen, strict trace, pregnancy, or medication conflict detected.',
    verdictDangerTag: 'Avoid',
    verdictUnverifiedTitle: 'UNVERIFIED — CHECK LABEL',
    verdictUnverifiedSubtitle:
        'Fail-Safe active: OCR confidence below 85% or ingredients incomplete.',
    verdictUnverifiedTag: 'Unverified',
    sourceLabel: 'Source',
    familyBreakdownEyebrow: 'FAMILY VERDICT BREAKDOWN',
    detectedTriggersEyebrow: 'DETECTED TRIGGERS',
    matchedLabel: 'Matched',
    translatedTextEyebrow: 'ORIGINAL & TRANSLATED TEXT',
    saferAlternativesEyebrow: 'SAFER ALTERNATIVES',
    menuDishesEyebrow: 'DISH-BY-DISH BREAKDOWN',
    eNumberLookupTitle: 'E-Number Additive Inspector',
    eNumberOriginLabel: 'Origin',
    eNumberRiskLabel: 'Allergen / intolerance risk',
    shareAlertCta: 'Share Alert',
    allergyCardCta: 'Allergy Card',
    clipboardAlertCopied: 'Family alert copied to clipboard.',
    medicalDisclaimer:
        'Informational tool only — not a medical device. Always verify physical product packaging and consult a physician for severe allergies or prescriptions.',
    familyTitle: 'Family Shield',
    addCta: 'Add',
    addMemberTitle: 'Add Family Member',
    memberNameLabel: 'Name',
    memberNameHint: 'e.g. Maya',
    memberRelationLabel: 'Role / Relation',
    memberRelationHint: 'e.g. Daughter · 4 yrs',
    defaultMemberRelation: 'Family Member',
    allergensLabel: 'Allergens',
    conditionsLabel: 'Conditions',
    strictTraceModeLabel: 'Strict Trace Mode',
    cancelCta: 'Cancel',
    saveCta: 'Save',
    strictTracesBadge: 'Strict Traces',
    allergyCardBannerTitle: 'Restaurant Allergy Card',
    allergyCardBannerSubtitle: 'Show waiters in FR, EN, JA, ES, DE.',
    openCta: 'Open',
    scanHistoryEyebrow: 'SCAN HISTORY',
    filterAll: 'All',
    filterDanger: 'Danger',
    filterCaution: 'Caution',
    filterSafe: 'Safe',
    emptyHistoryFiltered: 'No scans match this filter yet.',
    customBlacklistTitle: 'Custom Blacklist Rules',
    customBlacklistSubtitle:
        'Add specific ingredients or additives to flag for this member.',
    customBlacklistHint: 'e.g. palm oil, E621, carrageenan',
    customBlacklistNoteHint: 'Clinical note or reason (optional)',
    customBlacklistEmpty: 'No custom blacklist rules configured yet.',
    customBlacklistDuplicateError:
        'Enter a non-empty ingredient not already in this list.',
    customBlacklistDeleteLabel: 'Delete rule',
    customBlacklistSeverityLabel: 'Severity',
    weeklySerenityTitle: 'Weekly Serenity (7 days)',
    weeklySerenitySubtitle: 'Ratio of safe scans vs detected alerts.',
    pantryTitle: 'Safe Pantry',
    pantrySubtitle:
        'Verified safe favorites, dynamically re-evaluated when profiles change.',
    pantryEmptyTitle: 'Your Safe Pantry is empty',
    pantryEmptySubtitle:
        'Save any SAFE verdict product to track it across profile updates.',
    pantrySaveCta: 'Save to Pantry',
    pantrySavedBadge: 'In Safe Pantry',
    pantryRemoveCta: 'Remove',
    pantryShareCta: 'Share Safe List',
    pantryShareCopied: 'Safe Pantry list copied to clipboard.',
    pantryReevaluatedBadge: 'Re-evaluated',
    settingsTitle: 'Settings & Pro',
    proCardActiveTitle: 'LabelIQ Pro Trial Active',
    proCardUnlockTitle: 'Unlock LabelIQ Family Pro',
    proCardSubtitle:
        'Unlimited family profiles, 40+ restaurant menu OCR, and offline INCI safety.',
    viewTrialCta: 'View 7-Day Free Trial',
    languageLabel: 'Interface Language',
    languageSubtitle: 'Switch live between FR, EN, ES, and DE.',
    darkModeLabel: 'Obsidian Dark Theme',
    darkModeSubtitle: 'Low-glare AAA high-contrast night mode.',
    offlineModeLabel: 'Offline-First Mode',
    offlineModeSubtitle:
        'Run 100% deterministic allergen rules locally on device.',
    allergyCardSubtitle: 'FR · EN · JA · ES · DE',
    rerunOnboardingTitle: 'Re-run Onboarding Wizard',
    backupExportTitle: 'Export JSON Backup',
    backupExportSubtitle:
        'Copy family profiles and custom rules (schemaVersion: 1).',
    backupImportTitle: 'Import JSON Backup',
    backupImportSubtitle: 'Restore profiles from a validated JSON export.',
    backupInvalidJsonError:
        'Invalid JSON backup or unsupported schema version.',
    paywallEyebrow: 'LABELIQ FAMILY PRO',
    paywallHeadline: 'Start your 7-day free trial.\nZero surprise billing.',
    paywallDay0Title: 'Today — Full Access',
    paywallDay0Subtitle:
        'Unlimited family profiles, Menu 40+ OCR & INCI cosmetics.',
    paywallDay5Title: 'Day 5 — Friendly Reminder',
    paywallDay5Subtitle: 'We notify you 48h before your trial ends.',
    paywallDay7Title: 'Day 7 — Annual Plan',
    paywallDay7Subtitle: '€39.99/year (€3.33/mo). Cancel anytime in one tap.',
    paywallTrialActiveCta: 'Trial Active',
    paywallStartTrialCta: 'Try Free for 7 Days',
    paywallTrialActivatedToast: '7-day LabelIQ Pro trial activated (demo).',
    paywallFootnote: '0 € due today · Cancel anytime',
  );

  static const AppL10n es = AppL10n(
    locale: AppLocale.es,
    appTitle: 'LabelIQ',
    appSubtitle: 'Escudo de Alérgenos',
    navScanner: 'Escáner',
    navFamily: 'Familia',
    navPantry: 'Despensa Segura',
    navSettings: 'Ajustes y Pro',
    trialBadge: 'Prueba 7d',
    proBadge: 'PRO',
    offlineOn: 'Sin conexión',
    offlineOff: 'En línea',
    onboardingStep1Label: '1. Alergias',
    onboardingStep2Label: '2. Salud',
    onboardingStep3Label: '3. Piel y Meds',
    onboardingHeadlineStep1: 'Configura tu escudo\nde seguridad determinista.',
    onboardingSubtitleStep1:
        'Selecciona alérgenos, derivados ocultos (E1105, E322) y tolerancia a trazas.',
    onboardingHeadlineStep2: 'Embarazo y condiciones\nclínicas.',
    onboardingSubtitleStep2:
        'Vigila retinoides, leche cruda, jarabes glucémicos o factores de hipertensión.',
    onboardingHeadlineStep3:
        'Sensibilidades cutáneas e\ninteracciones con fármacos.',
    onboardingSubtitleStep3:
        'Detecta alérgenos INCI e interacciones medicamento-alimento (pomelo + estatinas).',
    familyDemoCta: 'Demo Familia',
    profileNameLabel: 'Nombre del perfil (opcional)',
    profileNameHint: 'ej. Clara, Leo...',
    defaultProfileName: 'Mi Perfil',
    defaultProfileRelation: 'Escudo Principal',
    foodAllergensEyebrow: 'ALÉRGENOS ALIMENTARIOS',
    strictTraceTitle: 'Protección Estricta de Trazas',
    strictTraceSubtitle:
        'Marcar "Puede contener trazas de..." como PELIGRO en lugar de Precaución.',
    healthConditionsEyebrow: 'CONDICIONES DE SALUD',
    skinInciEyebrow: 'PIEL Y COSMÉTICA INCI',
    medicationsEyebrow: 'TRATAMIENTOS ACTUALES',
    passportEyebrow: 'PASAPORTE ESCUDO DE SALUD',
    passportSubtitle: 'Reglas 100 % Deterministas Sin Conexión · Cero Latencia',
    monitoredSubstancesLabel: 'Sustancias Vigiladas',
    activeRuleGroupsLabel: 'Reglas Activas',
    backCta: 'Atrás',
    continueCta: 'Continuar',
    activateShieldCta: 'Activar mi Escudo',
    scannerHeadline: 'Veredicto de seguridad\npara toda tu mesa.',
    noActiveProfile: 'Sin perfil activo',
    modeBarcode: 'Código',
    modeLabel: 'Etiqueta',
    modeMenu: 'Menú 40+',
    liveInspectorTitle: 'Inspector de Ingredientes',
    failSafeBadge: 'Fail-Safe ≥85%',
    productNameHint: 'Nombre del producto o plato (opcional)',
    hintBarcode:
        'Pega ingredientes del código (ej. Harina de trigo, E1105, trazas de cacahuete…)',
    hintLabel:
        'Pega una etiqueta alimentaria o INCI (ej. Aqua, Retinyl Palmitate, Parfum…)',
    hintMenu:
        'Pega un menú extranjero (ej. Tempura udon, dashi de camarón, aceite de sésamo…)',
    testLowOcrLabel: 'Probar OCR borroso (68 %)',
    analyzeCta: 'Analizar',
    scenariosEyebrow: 'ESCENARIOS REALES',
    manualScanBrand: 'Escaneo Manual / OCR',
    defaultProductBarcode: 'Producto Código de Barras',
    defaultProductLabel: 'Etiqueta Analizada',
    defaultProductMenu: 'Plato de Menú Traducido',
    sourceOffline: 'Motor Determinista Local (Sin conexión)',
    sourceHybrid: 'Verificación Híbrida LabelIQ',
    recallAlertBannerTitle: 'Alerta de Retirada y Reformulación',
    recallAlertDismissCta: 'Marcar como leído',
    verdictSafeTitle: 'SEGURO PARA LA FAMILIA',
    verdictSafeSubtitle:
        'No se detectaron alérgenos, irritantes INCI ni interacciones.',
    verdictSafeTag: 'Seguro',
    verdictCautionTitle: 'PRECAUCIÓN RECOMENDADA',
    verdictCautionSubtitle:
        'Contiene posibles sensibilizantes, trazas o ingredientes bajo vigilancia.',
    verdictCautionTag: 'Precaución',
    verdictDangerTitle: 'PELIGRO — EVITAR',
    verdictDangerSubtitle:
        'Alérgeno directo, traza estricta, riesgo embarazo o interacción detectada.',
    verdictDangerTag: 'Peligro',
    verdictUnverifiedTitle: 'SIN VERIFICAR — REVISAR',
    verdictUnverifiedSubtitle:
        'Fail-Safe activo: confianza OCR < 85 % o lista de ingredientes incompleta.',
    verdictUnverifiedTag: 'Incierta',
    sourceLabel: 'Fuente',
    familyBreakdownEyebrow: 'VEREDICTO POR MIEMBRO',
    detectedTriggersEyebrow: 'DESENCADENANTES DETECTADOS',
    matchedLabel: 'Detectado',
    translatedTextEyebrow: 'TEXTO ORIGINAL Y TRADUCIDO',
    saferAlternativesEyebrow: 'ALTERNATIVAS MÁS SEGURAS',
    menuDishesEyebrow: 'DESGLOSE PLATO POR PLATO',
    eNumberLookupTitle: 'Inspector de Aditivo E-Number',
    eNumberOriginLabel: 'Origen',
    eNumberRiskLabel: 'Riesgo de alergia / intolerancia',
    shareAlertCta: 'Compartir Alerta',
    allergyCardCta: 'Tarjeta Alergias',
    clipboardAlertCopied: 'Alerta familiar copiada al portapapeles.',
    medicalDisclaimer:
        'Herramienta informativa únicamente — no es un dispositivo médico. Verifica siempre el envase físico y consulta a un médico ante alergias graves.',
    familyTitle: 'Escudo Familiar',
    addCta: 'Añadir',
    addMemberTitle: 'Añadir Miembro',
    memberNameLabel: 'Nombre',
    memberNameHint: 'ej. Maya',
    memberRelationLabel: 'Relación / Rol',
    memberRelationHint: 'ej. Hija · 4 años',
    defaultMemberRelation: 'Miembro Familiar',
    allergensLabel: 'Alérgenos',
    conditionsLabel: 'Condiciones',
    strictTraceModeLabel: 'Trazas estrictas',
    cancelCta: 'Cancelar',
    saveCta: 'Guardar',
    strictTracesBadge: 'Trazas Estrictas',
    allergyCardBannerTitle: 'Tarjeta de Alergias Restaurante',
    allergyCardBannerSubtitle: 'Mostrar al camarero en FR, EN, JA, ES, DE.',
    openCta: 'Abrir',
    scanHistoryEyebrow: 'HISTORIAL DE ESCANEOS',
    filterAll: 'Todos',
    filterDanger: 'Peligro',
    filterCaution: 'Precaución',
    filterSafe: 'Seguro',
    emptyHistoryFiltered: 'Ningún escaneo coincide con este filtro.',
    customBlacklistTitle: 'Lista negra personalizada',
    customBlacklistSubtitle:
        'Añade ingredientes o aditivos específicos a bloquear para este miembro.',
    customBlacklistHint: 'ej. aceite de palma, E621, carragenina',
    customBlacklistNoteHint: 'Nota clínica o motivo (opcional)',
    customBlacklistEmpty: 'Sin reglas personalizadas configuradas.',
    customBlacklistDuplicateError:
        'Introduce un ingrediente válido que no esté repetido.',
    customBlacklistDeleteLabel: 'Eliminar regla',
    customBlacklistSeverityLabel: 'Severidad',
    weeklySerenityTitle: 'Serenidad Semanal (7 días)',
    weeklySerenitySubtitle: 'Proporción de escaneos seguros frente a alertas.',
    pantryTitle: 'Despensa Segura',
    pantrySubtitle:
        'Favoritos verificados, reevaluados automáticamente si cambia un perfil.',
    pantryEmptyTitle: 'Tu Despensa Segura está vacía',
    pantryEmptySubtitle:
        'Guarda cualquier producto SEGURO desde su veredicto para seguirlo aquí.',
    pantrySaveCta: 'Guardar en Despensa',
    pantrySavedBadge: 'En Despensa Segura',
    pantryRemoveCta: 'Eliminar',
    pantryShareCta: 'Compartir lista segura',
    pantryShareCopied: 'Lista de Despensa Segura copiada al portapapeles.',
    pantryReevaluatedBadge: 'Reevaluado',
    settingsTitle: 'Ajustes y Pro',
    proCardActiveTitle: 'Prueba LabelIQ Pro Activa',
    proCardUnlockTitle: 'Desbloquea LabelIQ Familia Pro',
    proCardSubtitle:
        'Perfiles familiares ilimitados, OCR menús 40+ idiomas y seguridad cosmética INCI.',
    viewTrialCta: 'Ver Prueba Gratuita de 7 Días',
    languageLabel: 'Idioma de la interfaz',
    languageSubtitle: 'Cambia al instante entre FR, EN, ES y DE.',
    darkModeLabel: 'Tema Obsidian Dark',
    darkModeSubtitle: 'Modo nocturno contraste AAA sin deslumbramiento.',
    offlineModeLabel: 'Modo Sin Conexión Prioritario',
    offlineModeSubtitle:
        'Ejecutar el 100 % de las reglas de alérgenos localmente.',
    allergyCardSubtitle: 'FR · EN · JA · ES · DE',
    rerunOnboardingTitle: 'Reiniciar Asistente de Perfil',
    backupExportTitle: 'Exportar copia JSON',
    backupExportSubtitle:
        'Copia perfiles familiares y reglas personalizadas (schemaVersion: 1).',
    backupImportTitle: 'Importar copia JSON',
    backupImportSubtitle:
        'Restaurar perfiles desde un archivo JSON validado.',
    backupInvalidJsonError:
        'Copia JSON no válida o versión de esquema incompatible.',
    paywallEyebrow: 'LABELIQ FAMILIA PRO',
    paywallHeadline: 'Inicia tu prueba gratuita\nde 7 días. Sin sorpresas.',
    paywallDay0Title: 'Hoy — Acceso Completo',
    paywallDay0Subtitle:
        'Perfiles ilimitados, OCR Menú 40+ y cosméticos INCI.',
    paywallDay5Title: 'Día 5 — Recordatorio Transparente',
    paywallDay5Subtitle: 'Te avisamos 48 h antes de finalizar la prueba.',
    paywallDay7Title: 'Día 7 — Plan Anual',
    paywallDay7Subtitle: '39,99 €/año (3,33 €/mes). Cancela en un toque.',
    paywallTrialActiveCta: 'Prueba Ya Activa',
    paywallStartTrialCta: 'Probar Gratis 7 Días',
    paywallTrialActivatedToast:
        'Prueba gratuita de 7 días LabelIQ Pro activada (demo).',
    paywallFootnote: '0 € hoy · Cancela en cualquier momento',
  );

  static const AppL10n de = AppL10n(
    locale: AppLocale.de,
    appTitle: 'LabelIQ',
    appSubtitle: 'Allergen-Schutzschild',
    navScanner: 'Scanner',
    navFamily: 'Familie',
    navPantry: 'Sicherer Vorrat',
    navSettings: 'Einstellungen & Pro',
    trialBadge: '7T Gratis',
    proBadge: 'PRO',
    offlineOn: 'Offline Aktiv',
    offlineOff: 'Online',
    onboardingStep1Label: '1. Allergien',
    onboardingStep2Label: '2. Gesundheit',
    onboardingStep3Label: '3. Haut & Meds',
    onboardingHeadlineStep1: 'Erstelle deinen deterministischen\nSchutzschild.',
    onboardingSubtitleStep1:
        'Wähle Lebensmittelallergene, versteckte Derivate (E1105, E322) und Spurentoleranz.',
    onboardingHeadlineStep2: 'Schwangerschaft &\nklinische Regeln.',
    onboardingSubtitleStep2:
        'Überwache Retinoide, Rohmilch, glykämische Sirupe oder Blutdruck-Trigger.',
    onboardingHeadlineStep3:
        'Hautsensibilitäten &\nMedikamenten-Interaktionen.',
    onboardingSubtitleStep3:
        'Erkenne INCI-Duftstoffallergene und Wechselwirkungen wie Grapefruit + Statine.',
    familyDemoCta: 'Familien-Demo',
    profileNameLabel: 'Profilname (optional)',
    profileNameHint: 'z. B. Clara, Leo...',
    defaultProfileName: 'Mein Profil',
    defaultProfileRelation: 'Hauptschutz',
    foodAllergensEyebrow: 'LEBENSMITTELALLERGENE',
    strictTraceTitle: 'Strikter Spurenschutz',
    strictTraceSubtitle:
        '„Kann Spuren von… enthalten“ als GEFAHR statt Vorsicht einstufen.',
    healthConditionsEyebrow: 'GESUNDHEITSBEDINGUNGEN',
    skinInciEyebrow: 'HAUT & INCI-KOSMETIK',
    medicationsEyebrow: 'AKTUELLE MEDIKAMENTE',
    passportEyebrow: 'SICHERHEITSSCHILD-PASS',
    passportSubtitle: '100 % Deterministische Offline-Regeln · Null Latenz',
    monitoredSubstancesLabel: 'Überwachte Stoffe',
    activeRuleGroupsLabel: 'Aktive Gruppen',
    backCta: 'Zurück',
    continueCta: 'Weiter',
    activateShieldCta: 'Schutzschild aktivieren',
    scannerHeadline: 'Sofortiges Sicherheitsurteil\nfür den ganzen Tisch.',
    noActiveProfile: 'Kein aktives Profil',
    modeBarcode: 'Barcode',
    modeLabel: 'Etikett',
    modeMenu: 'Menü 40+',
    liveInspectorTitle: 'Live-Zutaten-Inspektor',
    failSafeBadge: 'Fail-Safe ≥85%',
    productNameHint: 'Produkt- oder Gerichtname (optional)',
    hintBarcode:
        'Barcode-Zutaten einfügen (z. B. Weizenmehl, E1105, Spuren von Erdnüssen…)',
    hintLabel:
        'Lebensmittel- oder INCI-Etikett einfügen (z. B. Aqua, Retinyl Palmitate, Parfum…)',
    hintMenu:
        'Fremdsprachige Speisekarte einfügen (z. B. Tempura Udon, Garnelen-Dashi, Sesamöl…)',
    testLowOcrLabel: 'Unscharfe OCR testen (68 %)',
    analyzeCta: 'Analysieren',
    scenariosEyebrow: 'PRAXIS-SZENARIEN',
    manualScanBrand: 'Manueller / OCR-Scan',
    defaultProductBarcode: 'Gescanntes Barcode-Produkt',
    defaultProductLabel: 'Analysiertes Etikett',
    defaultProductMenu: 'Übersetztes Menügericht',
    sourceOffline: 'Lokale Deterministische Engine (Offline)',
    sourceHybrid: 'LabelIQ Hybrid-Verifizierung',
    recallAlertBannerTitle: 'Rückruf- & Rezeptur-Warnung',
    recallAlertDismissCta: 'Als gelesen markieren',
    verdictSafeTitle: 'SICHER FÜR DIE FAMILIE',
    verdictSafeSubtitle:
        'Keine überwachten Allergene, INCI-Reizstoffe oder Wechselwirkungen gefunden.',
    verdictSafeTag: 'Sicher',
    verdictCautionTitle: 'VORSICHT GEBOTEN',
    verdictCautionSubtitle:
        'Enthält potenzielle Sensibilisatoren, Spuren oder zu beobachtende Stoffe.',
    verdictCautionTag: 'Vorsicht',
    verdictDangerTitle: 'GEFAHR — VERMEIDEN',
    verdictDangerSubtitle:
        'Direktes Allergen, strikte Spur, Schwangerschafts- oder Medikamentenkonflikt.',
    verdictDangerTag: 'Gefahr',
    verdictUnverifiedTitle: 'UNGEPRÜFT — ETIKETT PRÜFEN',
    verdictUnverifiedSubtitle:
        'Fail-Safe aktiv: OCR-Sicherheit < 85 % oder unvollständige Zutatenliste.',
    verdictUnverifiedTag: 'Ungeprüft',
    sourceLabel: 'Quelle',
    familyBreakdownEyebrow: 'URTEIL PRO MITGLIED',
    detectedTriggersEyebrow: 'ERKANNTE AUSLÖSER',
    matchedLabel: 'Erkannt',
    translatedTextEyebrow: 'ORIGINAL- & ÜBERSETZTER TEXT',
    saferAlternativesEyebrow: 'SICHERE ALTERNATIVEN',
    menuDishesEyebrow: 'GERICHT-FÜR-GERICHT-ANALYSE',
    eNumberLookupTitle: 'E-Nummer-Zusatzstoff-Inspektor',
    eNumberOriginLabel: 'Herkunft',
    eNumberRiskLabel: 'Allergie- / Unverträglichkeitsrisiko',
    shareAlertCta: 'Warnung teilen',
    allergyCardCta: 'Allergiekarte',
    clipboardAlertCopied: 'Familienwarnung in die Zwischenablage kopiert.',
    medicalDisclaimer:
        'Nur zu Informationszwecken — kein Medizinprodukt. Prüfen Sie stets die physische Verpackung und konsultieren Sie bei schweren Allergien einen Arzt.',
    familyTitle: 'Familienschutz',
    addCta: 'Hinzufügen',
    addMemberTitle: 'Familienmitglied hinzufügen',
    memberNameLabel: 'Vorname',
    memberNameHint: 'z. B. Maya',
    memberRelationLabel: 'Rolle / Beziehung',
    memberRelationHint: 'z. B. Tochter · 4 J.',
    defaultMemberRelation: 'Familienmitglied',
    allergensLabel: 'Allergene',
    conditionsLabel: 'Bedingungen',
    strictTraceModeLabel: 'Strikter Spurenschutz',
    cancelCta: 'Abbrechen',
    saveCta: 'Speichern',
    strictTracesBadge: 'Strikte Spuren',
    allergyCardBannerTitle: 'Restaurant-Allergiekarte',
    allergyCardBannerSubtitle: 'Dem Service in FR, EN, JA, ES, DE zeigen.',
    openCta: 'Öffnen',
    scanHistoryEyebrow: 'SCAN-VERLAUF',
    filterAll: 'Alle',
    filterDanger: 'Gefahr',
    filterCaution: 'Vorsicht',
    filterSafe: 'Sicher',
    emptyHistoryFiltered: 'Keine Scans entsprechen diesem Filter.',
    customBlacklistTitle: 'Eigene Sperrliste',
    customBlacklistSubtitle:
        'Füge spezifische Zutaten oder Zusatzstoffe für dieses Mitglied hinzu.',
    customBlacklistHint: 'z. B. Palmöl, E621, Carrageen',
    customBlacklistNoteHint: 'Hinweis oder Grund (optional)',
    customBlacklistEmpty: 'Noch keine eigenen Sperrregeln konfiguriert.',
    customBlacklistDuplicateError:
        'Bitte eine eindeutige Zutat eingeben, die noch nicht existiert.',
    customBlacklistDeleteLabel: 'Regel löschen',
    customBlacklistSeverityLabel: 'Schweregrad',
    weeklySerenityTitle: 'Wochen-Gelassenheit (7 Tage)',
    weeklySerenitySubtitle: 'Anteil sicherer Scans vs. erkannte Warnungen.',
    pantryTitle: 'Sicherer Vorrat',
    pantrySubtitle:
        'Geprüfte sichere Favoriten, automatisch neu bewertet bei Profiländerungen.',
    pantryEmptyTitle: 'Dein Sicherer Vorrat ist leer',
    pantryEmptySubtitle:
        'Speichere ein als SICHER bewertetes Produkt, um es hier zu verfolgen.',
    pantrySaveCta: 'Im Vorrat speichern',
    pantrySavedBadge: 'Im Vorrat gespeichert',
    pantryRemoveCta: 'Entfernen',
    pantryShareCta: 'Sichere Liste teilen',
    pantryShareCopied: 'Sichere Vorratsliste in die Zwischenablage kopiert.',
    pantryReevaluatedBadge: 'Neu bewertet',
    settingsTitle: 'Einstellungen & Pro',
    proCardActiveTitle: 'LabelIQ Pro Testphase Aktiv',
    proCardUnlockTitle: 'LabelIQ Familie Pro freischalten',
    proCardSubtitle:
        'Unbegrenzte Familienprofile, 40+ Menü-OCR und Offline-INCI-Sicherheit.',
    viewTrialCta: '7-Tage-Gratisphase ansehen',
    languageLabel: 'Oberflächensprache',
    languageSubtitle: 'Sofort zwischen FR, EN, ES und DE wechseln.',
    darkModeLabel: 'Obsidian Dark Design',
    darkModeSubtitle: 'Blendfreier Nachtmodus mit AAA-Kontrast.',
    offlineModeLabel: 'Offline-First-Modus',
    offlineModeSubtitle:
        '100 % deterministische Allergenregeln lokal auf dem Gerät ausführen.',
    allergyCardSubtitle: 'FR · EN · JA · ES · DE',
    rerunOnboardingTitle: 'Profil-Assistent neu starten',
    backupExportTitle: 'JSON-Backup exportieren',
    backupExportSubtitle:
        'Familienprofile und eigene Regeln kopieren (schemaVersion: 1).',
    backupImportTitle: 'JSON-Backup importieren',
    backupImportSubtitle: 'Profile aus validiertem JSON-Export wiederherstellen.',
    backupInvalidJsonError:
        'Ungültiges JSON-Backup oder nicht unterstützte Schemaversion.',
    paywallEyebrow: 'LABELIQ FAMILIE PRO',
    paywallHeadline: 'Starte deine 7-tägige Gratisphase.\nKeine versteckten Kosten.',
    paywallDay0Title: 'Heute — Voller Zugriff',
    paywallDay0Subtitle:
        'Unbegrenzte Familienprofile, Menü 40+ OCR & INCI-Kosmetik.',
    paywallDay5Title: 'Tag 5 — Faire Erinnerung',
    paywallDay5Subtitle: 'Wir erinnern dich 48 Std. vor Ablauf der Testphase.',
    paywallDay7Title: 'Tag 7 — Jahresabo',
    paywallDay7Subtitle: '39,99 €/Jahr (3,33 €/Monat). Jederzeit mit einem Klick kündbar.',
    paywallTrialActiveCta: 'Testphase Aktiv',
    paywallStartTrialCta: '7 Tage kostenlos testen',
    paywallTrialActivatedToast:
        '7-Tage LabelIQ Pro Testphase aktiviert (Demo).',
    paywallFootnote: '0 € heute fällig · Jederzeit kündbar',
  );

  static const Map<AppLocale, AppL10n> translations = <AppLocale, AppL10n>{
    AppLocale.fr: fr,
    AppLocale.en: en,
    AppLocale.es: es,
    AppLocale.de: de,
  };

  /// Returns the strongly-typed dictionary for [locale].
  static AppL10n of(AppLocale locale) => translations[locale]!;

  /// Convenience bridge during migration from boolean `isEn`.
  static AppL10n fromBool({required bool isEn}) => isEn ? en : fr;

  /// Resolves an [AppL10n] instance from a Flutter [Locale].
  static AppL10n fromFlutterLocale(Locale locale) =>
      of(AppLocale.fromCode(locale.languageCode));
}
