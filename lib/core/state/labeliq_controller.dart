import 'package:flutter/material.dart';

import '../../data/sample_scans.dart';
import '../../models/labeliq_models.dart';
import '../../services/profile_backup_codec.dart';
import '../../services/safety_engine.dart';
import '../l10n/app_l10n.dart';

/// Centralized reactive application state controller for LabelIQ (AllergenShield).
///
/// Manages household profiles, custom blacklist rules, scan history, Safe Pantry
/// re-evaluation, recall alerts, localization ([AppLocale]), theme mode, and
/// onboarding / tab navigation without external state-management packages.
class LabelIqController extends ChangeNotifier {
  LabelIqController({
    bool showOnboarding = true,
    int tabIndex = 0,
    AppLocale locale = AppLocale.fr,
    ThemeMode themeMode = ThemeMode.light,
    bool offlineMode = true,
    bool trialActivated = false,
    List<HealthProfile>? initialProfiles,
    List<ScanResult>? initialHistory,
    List<PantryItem> initialPantryItems = const <PantryItem>[],
    List<RecallAlert>? initialRecallAlerts,
  })  : _showOnboarding = showOnboarding,
        _tabIndex = tabIndex.clamp(0, maxTabIndex),
        _locale = locale,
        _themeMode = themeMode,
        _offlineMode = offlineMode,
        _trialActivated = trialActivated,
        _profiles = List<HealthProfile>.unmodifiable(
          initialProfiles ?? defaultFamilyProfiles,
        ),
        _pantryItems = List<PantryItem>.unmodifiable(initialPantryItems),
        _recallAlerts = List<RecallAlert>.unmodifiable(
          initialRecallAlerts ?? defaultRecallAlerts,
        ) {
    _history = List<ScanResult>.unmodifiable(
      initialHistory ??
          (initialProfiles == null
              ? sampleScans
              : buildSampleScans(_profiles)),
    );
    _reevaluatePantrySilently();
  }

  /// Highest valid bottom navigation index (`Scanner`, `Family`, `Pantry`, `Settings`).
  static const int maxTabIndex = 3;

  bool _showOnboarding;
  int _tabIndex;
  AppLocale _locale;
  ThemeMode _themeMode;
  bool _offlineMode;
  bool _trialActivated;

  List<HealthProfile> _profiles;
  late List<ScanResult> _history;
  List<PantryItem> _pantryItems;
  List<RecallAlert> _recallAlerts;

  bool get showOnboarding => _showOnboarding;
  int get tabIndex => _tabIndex;
  AppLocale get locale => _locale;
  AppL10n get l10n => AppL10n.of(_locale);
  bool get isEn => _locale == AppLocale.en;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get offlineMode => _offlineMode;
  bool get trialActivated => _trialActivated;

  List<HealthProfile> get profiles => _profiles;
  List<HealthProfile> get activeProfiles => List<HealthProfile>.unmodifiable(
        _profiles.where((HealthProfile profile) => profile.active),
      );
  List<ScanResult> get history => _history;
  List<PantryItem> get pantryItems => _pantryItems;
  List<RecallAlert> get recallAlerts => _recallAlerts;
  List<RecallAlert> get activeRecallAlerts => List<RecallAlert>.unmodifiable(
        _recallAlerts.where((RecallAlert alert) => !alert.dismissed),
      );

  /// Total unique monitored substance keywords across currently active profiles.
  int get monitoredSubstancesCount =>
      LabelIqSafetyEngine.countMonitoredSubstances(_profiles);

  /// Total active rule IDs enabled across active profiles.
  int get activeRulesCount => LabelIqSafetyEngine.countActiveRules(_profiles);

  /// Count of Safe Pantry items whose current verdict is no longer [VerdictLevel.safe].
  int get pantryAlertCount => _pantryItems
      .where((PantryItem item) => item.currentVerdict != VerdictLevel.safe)
      .length;

  /// Updates the active shell navigation tab index (`0..3`).
  void setTabIndex(int index) {
    final int clamped = index.clamp(0, maxTabIndex);
    if (clamped == _tabIndex) {
      return;
    }
    _tabIndex = clamped;
    notifyListeners();
  }

  /// Opens or re-opens the 3-step onboarding wizard.
  void reopenOnboarding() {
    if (_showOnboarding) {
      return;
    }
    _showOnboarding = true;
    notifyListeners();
  }

  /// Sets the active UI [AppLocale] (`fr`, `en`, `es`, `de`).
  void setLocale(AppLocale nextLocale) {
    if (nextLocale == _locale) {
      return;
    }
    _locale = nextLocale;
    notifyListeners();
  }

  /// Cycles sequentially through `FR -> EN -> ES -> DE -> FR`.
  void cycleLocale() {
    setLocale(_locale.next);
  }

  /// Sets the active [ThemeMode] (Porcelain Light vs Obsidian Dark).
  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) {
      return;
    }
    _themeMode = mode;
    notifyListeners();
  }

  /// Toggles between [ThemeMode.light] and [ThemeMode.dark].
  void toggleThemeMode() {
    setThemeMode(
      _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  /// Toggles offline-first local deterministic engine mode.
  void setOfflineMode(bool enabled) {
    if (enabled == _offlineMode) {
      return;
    }
    _offlineMode = enabled;
    notifyListeners();
  }

  /// Toggles [offlineMode].
  void toggleOfflineMode() => setOfflineMode(!_offlineMode);

  /// Activates the 7-day LabelIQ Family Pro trial state.
  void activateTrial() {
    if (_trialActivated) {
      return;
    }
    _trialActivated = true;
    notifyListeners();
  }

  /// Completes onboarding with a newly created personal [HealthProfile].
  void completeOnboardingWithProfile(HealthProfile customProfile) {
    _profiles = List<HealthProfile>.unmodifiable(<HealthProfile>[customProfile]);
    _history = List<ScanResult>.unmodifiable(buildSampleScans(_profiles));
    _reevaluatePantrySilently();
    _showOnboarding = false;
    _tabIndex = 0;
    notifyListeners();
  }

  /// Loads the pre-configured 3-member household demo and enters the Scanner.
  void useFamilyDemo() {
    _profiles = List<HealthProfile>.unmodifiable(defaultFamilyProfiles);
    _history = List<ScanResult>.unmodifiable(buildSampleScans(_profiles));
    if (_recallAlerts.isEmpty) {
      _recallAlerts = List<RecallAlert>.unmodifiable(defaultRecallAlerts);
    }
    _reevaluatePantrySilently();
    _showOnboarding = false;
    _tabIndex = 0;
    notifyListeners();
  }

  /// Replaces all household profiles (e.g., from a validated JSON backup).
  void replaceProfiles(
    List<HealthProfile> nextProfiles, {
    bool refreshSampleHistory = false,
  }) {
    _profiles = List<HealthProfile>.unmodifiable(nextProfiles);
    if (refreshSampleHistory) {
      _history = List<ScanResult>.unmodifiable(buildSampleScans(_profiles));
    }
    _reevaluatePantrySilently();
    notifyListeners();
  }

  /// Toggles whether profile [profileId] participates in scan evaluations.
  bool toggleProfileActive(String profileId) {
    bool found = false;
    final List<HealthProfile> updated = _profiles.map((HealthProfile profile) {
      if (profile.id != profileId) {
        return profile;
      }
      found = true;
      return profile.copyWith(active: !profile.active);
    }).toList(growable: false);

    if (!found) {
      return false;
    }
    _profiles = List<HealthProfile>.unmodifiable(updated);
    _reevaluatePantrySilently();
    notifyListeners();
    return true;
  }

  /// Adds a new household [HealthProfile] (ignoring duplicate IDs).
  bool addProfile(HealthProfile profile) {
    if (_profiles.any((HealthProfile p) => p.id == profile.id)) {
      return false;
    }
    _profiles = List<HealthProfile>.unmodifiable(<HealthProfile>[
      ..._profiles,
      profile,
    ]);
    _reevaluatePantrySilently();
    notifyListeners();
    return true;
  }

  /// Updates an existing household [HealthProfile] matching `updated.id`.
  bool updateProfile(HealthProfile updated) {
    bool found = false;
    final List<HealthProfile> next = _profiles.map((HealthProfile existing) {
      if (existing.id != updated.id) {
        return existing;
      }
      found = true;
      return updated;
    }).toList(growable: false);

    if (!found) {
      return false;
    }
    _profiles = List<HealthProfile>.unmodifiable(next);
    _reevaluatePantrySilently();
    notifyListeners();
    return true;
  }

  /// Removes the profile matching [profileId] if present.
  bool removeProfile(String profileId) {
    final List<HealthProfile> next = _profiles
        .where((HealthProfile profile) => profile.id != profileId)
        .toList(growable: false);
    if (next.length == _profiles.length) {
      return false;
    }
    _profiles = List<HealthProfile>.unmodifiable(next);
    _reevaluatePantrySilently();
    notifyListeners();
    return true;
  }

  /// Attaches a [CustomRule] to profile [profileId] (deduplicating by rule ID).
  bool addCustomRule(String profileId, CustomRule rule) {
    bool updatedAny = false;
    final List<HealthProfile> next = _profiles.map((HealthProfile profile) {
      if (profile.id != profileId) {
        return profile;
      }
      if (profile.customRules.any((CustomRule r) => r.id == rule.id)) {
        return profile;
      }
      updatedAny = true;
      return profile.copyWith(
        customRules: List<CustomRule>.unmodifiable(<CustomRule>[
          ...profile.customRules,
          rule,
        ]),
      );
    }).toList(growable: false);

    if (!updatedAny) {
      return false;
    }
    _profiles = List<HealthProfile>.unmodifiable(next);
    _reevaluatePantrySilently();
    notifyListeners();
    return true;
  }

  /// Toggles `enabled` on [ruleId] inside profile [profileId].
  bool toggleCustomRule(String profileId, String ruleId) {
    bool updatedAny = false;
    final List<HealthProfile> next = _profiles.map((HealthProfile profile) {
      if (profile.id != profileId) {
        return profile;
      }
      final List<CustomRule> rules = profile.customRules.map((CustomRule rule) {
        if (rule.id != ruleId) {
          return rule;
        }
        updatedAny = true;
        return rule.copyWith(enabled: !rule.enabled);
      }).toList(growable: false);
      return updatedAny ? profile.copyWith(customRules: rules) : profile;
    }).toList(growable: false);

    if (!updatedAny) {
      return false;
    }
    _profiles = List<HealthProfile>.unmodifiable(next);
    _reevaluatePantrySilently();
    notifyListeners();
    return true;
  }

  /// Removes custom rule [ruleId] from profile [profileId].
  bool removeCustomRule(String profileId, String ruleId) {
    bool updatedAny = false;
    final List<HealthProfile> next = _profiles.map((HealthProfile profile) {
      if (profile.id != profileId) {
        return profile;
      }
      final List<CustomRule> filtered = profile.customRules
          .where((CustomRule rule) => rule.id != ruleId)
          .toList(growable: false);
      if (filtered.length == profile.customRules.length) {
        return profile;
      }
      updatedAny = true;
      return profile.copyWith(
        customRules: List<CustomRule>.unmodifiable(filtered),
      );
    }).toList(growable: false);

    if (!updatedAny) {
      return false;
    }
    _profiles = List<HealthProfile>.unmodifiable(next);
    _reevaluatePantrySilently();
    notifyListeners();
    return true;
  }

  /// Records a completed [ScanResult] at the top of scan history.
  ScanResult recordScanResult(ScanResult result) {
    _history = List<ScanResult>.unmodifiable(<ScanResult>[
      result,
      ..._history.where((ScanResult item) => item.id != result.id),
    ]);
    notifyListeners();
    return result;
  }

  /// Evaluates raw ingredient text deterministically against active [profiles]
  /// and prepends the resulting [ScanResult] to [history].
  ScanResult runScan({
    String? id,
    DateTime? timestamp,
    ScanMode mode = ScanMode.label,
    required String productName,
    String brand = 'Manual Scan',
    String category = 'General',
    String detectedLang = 'FR / EN',
    required String rawText,
    String? translatedText,
    double ocrConfidence = 0.96,
    List<SafeAlternative> alternatives = const <SafeAlternative>[],
    String? source,
  }) {
    final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
      id: id,
      timestamp: timestamp,
      mode: mode,
      productName: productName,
      brand: brand,
      category: category,
      detectedLang: detectedLang,
      rawText: rawText,
      translatedText: translatedText,
      ocrConfidence: ocrConfidence,
      profiles: _profiles,
      alternatives: alternatives,
      source: source ??
          (_offlineMode
              ? 'On-Device Deterministic Engine'
              : 'Hybrid Cloud OCR + Local Fail-Safe'),
    );
    return recordScanResult(result);
  }

  /// Clears all items from scan history.
  void clearHistory() {
    if (_history.isEmpty) {
      return;
    }
    _history = const <ScanResult>[];
    notifyListeners();
  }

  /// Returns whether [itemId] is currently saved in the Safe Pantry.
  bool isInPantry(String itemId) =>
      _pantryItems.any((PantryItem item) => item.id == itemId);

  /// Saves a verified [ScanResult] to the Safe Pantry (updating if already present).
  void saveScanToPantry(
    ScanResult scan, {
    DateTime? savedAt,
    String? note,
  }) {
    final PantryItem item = PantryItem.fromScanResult(
      scan,
      savedAt: savedAt,
      note: note,
    );
    _pantryItems = List<PantryItem>.unmodifiable(<PantryItem>[
      item,
      ..._pantryItems.where((PantryItem existing) => existing.id != item.id),
    ]);
    notifyListeners();
  }

  /// Removes item [itemId] from the Safe Pantry.
  bool removeFromPantry(String itemId) {
    final List<PantryItem> next = _pantryItems
        .where((PantryItem item) => item.id != itemId)
        .toList(growable: false);
    if (next.length == _pantryItems.length) {
      return false;
    }
    _pantryItems = List<PantryItem>.unmodifiable(next);
    notifyListeners();
    return true;
  }

  /// Re-evaluates all Safe Pantry items against current active household profiles.
  void reevaluatePantry() {
    if (_reevaluatePantrySilently()) {
      notifyListeners();
    }
  }

  bool _reevaluatePantrySilently() {
    if (_pantryItems.isEmpty) {
      return false;
    }
    bool changed = false;
    final List<PantryItem> reevaluated =
        _pantryItems.map((PantryItem item) {
      final ScanResult evaluated = LabelIqSafetyEngine.evaluateIngredients(
        id: item.id,
        mode: ScanMode.label,
        productName: item.productName,
        brand: item.brand,
        category: item.category,
        rawText: item.rawText,
        translatedText: item.translatedText,
        ocrConfidence: item.ocrConfidence,
        profiles: _profiles,
        source: item.source,
      );
      if (evaluated.overallVerdict == item.currentVerdict) {
        return item;
      }
      changed = true;
      return item.copyWith(currentVerdict: evaluated.overallVerdict);
    }).toList(growable: false);

    if (changed) {
      _pantryItems = List<PantryItem>.unmodifiable(reevaluated);
    }
    return changed;
  }

  /// Replaces active recall/reformulation alerts.
  void setRecallAlerts(List<RecallAlert> alerts) {
    _recallAlerts = List<RecallAlert>.unmodifiable(alerts);
    notifyListeners();
  }

  /// Marks recall alert [alertId] as dismissed.
  bool dismissRecallAlert(String alertId) {
    bool changed = false;
    final List<RecallAlert> next = _recallAlerts.map((RecallAlert alert) {
      if (alert.id != alertId || alert.dismissed) {
        return alert;
      }
      changed = true;
      return alert.copyWith(dismissed: true);
    }).toList(growable: false);

    if (!changed) {
      return false;
    }
    _recallAlerts = List<RecallAlert>.unmodifiable(next);
    notifyListeners();
    return true;
  }

  /// Builds an immutable [ProfileBackupSnapshot] from current controller state.
  ProfileBackupSnapshot toBackupSnapshot({DateTime? exportedAt}) {
    return ProfileBackupSnapshot(
      schemaVersion: ProfileBackupCodec.currentSchemaVersion,
      profiles: _profiles,
      pantryItems: _pantryItems,
      hasPantryItems: true,
      locale: _locale,
      themeMode: _themeMode,
      offlineMode: _offlineMode,
      trialActivated: _trialActivated,
      exportedAt: exportedAt,
    );
  }

  /// Serializes controller state into a versioned JSON-compatible snapshot.
  Map<String, dynamic> toBackupJson({DateTime? exportedAt}) {
    return ProfileBackupCodec.toJsonMap(
      profiles: _profiles,
      pantryItems: _pantryItems,
      locale: _locale,
      themeMode: _themeMode,
      offlineMode: _offlineMode,
      trialActivated: _trialActivated,
      exportedAt: exportedAt,
    );
  }

  /// Encodes controller state into a validated `schemaVersion: 1` JSON string.
  String exportBackupJson({bool pretty = true, DateTime? exportedAt}) {
    return ProfileBackupCodec.encode(
      toBackupSnapshot(exportedAt: exportedAt),
      pretty: pretty,
    );
  }

  /// Atomically restores profiles, optional Safe Pantry items, and preferences
  /// from a validated [ProfileBackupSnapshot], re-evaluating pantry safety.
  void restoreFromBackup(
    ProfileBackupSnapshot snapshot, {
    bool refreshSampleHistory = true,
  }) {
    _profiles = List<HealthProfile>.unmodifiable(snapshot.profiles);
    if (snapshot.hasPantryItems) {
      _pantryItems = List<PantryItem>.unmodifiable(snapshot.pantryItems);
    }
    if (snapshot.locale != null) {
      _locale = snapshot.locale!;
    }
    if (snapshot.themeMode != null) {
      _themeMode = snapshot.themeMode!;
    }
    if (snapshot.offlineMode != null) {
      _offlineMode = snapshot.offlineMode!;
    }
    if (snapshot.trialActivated != null) {
      _trialActivated = snapshot.trialActivated!;
    }
    if (refreshSampleHistory) {
      _history = List<ScanResult>.unmodifiable(buildSampleScans(_profiles));
    }
    _reevaluatePantrySilently();
    notifyListeners();
  }

  /// Decodes, validates, and applies a `schemaVersion: 1` JSON backup string.
  ///
  /// Throws [ProfileBackupException] without mutating state if validation fails.
  ProfileBackupSnapshot importBackupJson(
    String rawJson, {
    bool refreshSampleHistory = true,
  }) {
    final ProfileBackupSnapshot snapshot = ProfileBackupCodec.decode(rawJson);
    restoreFromBackup(snapshot, refreshSampleHistory: refreshSampleHistory);
    return snapshot;
  }
}

/// InheritedNotifier scope exposing [LabelIqController] to the widget tree.
class LabelIqScope extends InheritedNotifier<LabelIqController> {
  const LabelIqScope({
    super.key,
    required LabelIqController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Subscribes the calling [BuildContext] to [LabelIqController] notifications.
  static LabelIqController of(BuildContext context) {
    final LabelIqScope? scope =
        context.dependOnInheritedWidgetOfExactType<LabelIqScope>();
    if (scope == null || scope.notifier == null) {
      throw StateError(
        'LabelIqScope.of() called with a context that does not contain a LabelIqScope.',
      );
    }
    return scope.notifier!;
  }

  /// Safely looks up [LabelIqController] without throwing when absent.
  static LabelIqController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LabelIqScope>()
        ?.notifier;
  }

  /// Reads [LabelIqController] without registering a rebuild dependency
  /// (ideal for event callbacks such as `onPressed`).
  static LabelIqController read(BuildContext context) {
    final LabelIqScope? scope =
        context.getInheritedWidgetOfExactType<LabelIqScope>();
    if (scope == null || scope.notifier == null) {
      throw StateError(
        'LabelIqScope.read() called with a context that does not contain a LabelIqScope.',
      );
    }
    return scope.notifier!;
  }
}

/// Ergonomic [BuildContext] extensions for [LabelIqScope] state and [AppL10n].
extension LabelIqScopeContext on BuildContext {
  LabelIqController get labelIq => LabelIqScope.of(this);
  LabelIqController get labelIqRead => LabelIqScope.read(this);
  AppL10n get l10n => LabelIqScope.of(this).l10n;
}
