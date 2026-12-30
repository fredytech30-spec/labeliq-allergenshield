import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/data/sample_scans.dart';
import 'package:labeliq/models/labeliq_models.dart';

void main() {
  group('LabelIqController state & notifications', () {
    test('initializes with default household profiles, sample scans, and FR light theme', () {
      final LabelIqController controller = LabelIqController();
      addTearDown(controller.dispose);

      expect(controller.showOnboarding, isTrue);
      expect(controller.tabIndex, 0);
      expect(controller.locale, AppLocale.fr);
      expect(controller.l10n.locale, AppLocale.fr);
      expect(controller.isEn, isFalse);
      expect(controller.themeMode, ThemeMode.light);
      expect(controller.isDarkMode, isFalse);
      expect(controller.offlineMode, isTrue);
      expect(controller.trialActivated, isFalse);
      expect(controller.profiles.length, defaultFamilyProfiles.length);
      expect(controller.activeProfiles.length, defaultFamilyProfiles.length);
      expect(controller.history.length, sampleScans.length);
      expect(controller.monitoredSubstancesCount, greaterThan(0));
      expect(controller.activeRulesCount, greaterThan(0));
    });

    test('cycles locales, toggles theme/offline/trial, and suppresses no-op notifications', () {
      final LabelIqController controller = LabelIqController();
      addTearDown(controller.dispose);

      int notifications = 0;
      controller.addListener(() => notifications += 1);

      controller.cycleLocale();
      expect(controller.locale, AppLocale.en);
      expect(controller.isEn, isTrue);
      expect(controller.l10n.locale, AppLocale.en);

      controller.cycleLocale();
      expect(controller.locale, AppLocale.es);

      controller.cycleLocale();
      expect(controller.locale, AppLocale.de);

      controller.cycleLocale();
      expect(controller.locale, AppLocale.fr);

      // No-op locale should not notify
      controller.setLocale(AppLocale.fr);
      expect(notifications, 4);

      controller.toggleThemeMode();
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.isDarkMode, isTrue);

      controller.setThemeMode(ThemeMode.dark);
      expect(notifications, 5);

      controller.toggleOfflineMode();
      expect(controller.offlineMode, isFalse);

      controller.activateTrial();
      controller.activateTrial(); // idempotent
      expect(controller.trialActivated, isTrue);

      controller.setTabIndex(99);
      expect(controller.tabIndex, LabelIqController.maxTabIndex);
      controller.setTabIndex(-3);
      expect(controller.tabIndex, 0);
      expect(notifications, 9);
    });

    test('onboarding completion and family demo update profiles, history, and shell state', () {
      final LabelIqController controller = LabelIqController(tabIndex: 2);
      addTearDown(controller.dispose);

      const HealthProfile custom = HealthProfile(
        id: 'profile_maya',
        name: 'Maya',
        relation: 'Self',
        allergens: <String>['peanut'],
        strictTraces: true,
      );

      controller.completeOnboardingWithProfile(custom);
      expect(controller.showOnboarding, isFalse);
      expect(controller.tabIndex, 0);
      expect(controller.profiles, <HealthProfile>[custom]);
      expect(controller.history.length, sampleScanPresets.length);

      controller.reopenOnboarding();
      expect(controller.showOnboarding, isTrue);

      controller.useFamilyDemo();
      expect(controller.showOnboarding, isFalse);
      expect(controller.profiles.length, defaultFamilyProfiles.length);
    });

    test('profile CRUD and CustomRule lifecycle behave deterministically', () {
      final LabelIqController controller = LabelIqController(
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_alex',
            name: 'Alex',
            relation: 'Partner',
            allergens: <String>['milk'],
          ),
        ],
      );
      addTearDown(controller.dispose);

      const HealthProfile sam = HealthProfile(
        id: 'p_sam',
        name: 'Sam',
        relation: 'Child',
        allergens: <String>['egg'],
      );
      expect(controller.addProfile(sam), isTrue);
      expect(controller.addProfile(sam), isFalse); // duplicate ID rejected
      expect(controller.profiles.length, 2);

      expect(controller.toggleProfileActive('p_sam'), isTrue);
      expect(controller.activeProfiles.length, 1);
      expect(controller.toggleProfileActive('missing'), isFalse);

      expect(
        controller.updateProfile(sam.copyWith(allergens: <String>['egg', 'soy'])),
        isTrue,
      );
      expect(
        controller.profiles.firstWhere((HealthProfile p) => p.id == 'p_sam').allergens,
        <String>['egg', 'soy'],
      );

      const CustomRule palmOil = CustomRule(
        id: 'rule_palm',
        keyword: 'palm oil',
        severity: CustomRuleSeverity.caution,
      );
      expect(controller.addCustomRule('p_alex', palmOil), isTrue);
      expect(controller.addCustomRule('p_alex', palmOil), isFalse);
      expect(controller.toggleCustomRule('p_alex', 'rule_palm'), isTrue);
      expect(
        controller.profiles
            .firstWhere((HealthProfile p) => p.id == 'p_alex')
            .customRules
            .single
            .enabled,
        isFalse,
      );
      expect(controller.removeCustomRule('p_alex', 'rule_palm'), isTrue);
      expect(controller.removeCustomRule('p_alex', 'rule_palm'), isFalse);

      expect(controller.removeProfile('p_sam'), isTrue);
      expect(controller.profiles.length, 1);
    });

    test('runScan evaluates against active profiles and Safe Pantry re-evaluates dynamically', () {
      final LabelIqController controller = LabelIqController(
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_alex',
            name: 'Alex',
            relation: 'Self',
            allergens: <String>['peanut'],
          ),
        ],
      );
      addTearDown(controller.dispose);

      // Initially safe scan (contains egg, but Alex only tracks peanut)
      final ScanResult safeScan = controller.runScan(
        id: 'scan_oats',
        productName: 'Oat & Egg Waffles',
        brand: 'Bakery',
        rawText: 'Ingredients: Oat flour, free-range egg, cane sugar.',
        ocrConfidence: 0.96,
      );
      expect(safeScan.overallVerdict, VerdictLevel.safe);
      expect(controller.history.first.id, 'scan_oats');

      controller.saveScanToPantry(safeScan, note: 'Breakfast favorite');
      expect(controller.isInPantry('scan_oats'), isTrue);
      expect(controller.pantryAlertCount, 0);
      expect(controller.pantryItems.single.hasVerdictChanged, isFalse);

      // Add a household member allergic to egg -> pantry item dynamically turns DANGER
      controller.addProfile(
        const HealthProfile(
          id: 'p_leo',
          name: 'Léo',
          relation: 'Son',
          allergens: <String>['egg'],
        ),
      );

      final PantryItem updatedItem = controller.pantryItems.single;
      expect(updatedItem.initialVerdict, VerdictLevel.safe);
      expect(updatedItem.currentVerdict, VerdictLevel.danger);
      expect(updatedItem.hasVerdictChanged, isTrue);
      expect(controller.pantryAlertCount, 1);

      // Deactivating Léo restores SAFE verdict cleanly
      controller.toggleProfileActive('p_leo');
      expect(controller.pantryItems.single.currentVerdict, VerdictLevel.safe);
      expect(controller.pantryAlertCount, 0);

      expect(controller.removeFromPantry('scan_oats'), isTrue);
      expect(controller.isInPantry('scan_oats'), isFalse);

      controller.clearHistory();
      expect(controller.history, isEmpty);
    });

    test('CustomRule blacklist triggers runScan and dynamically re-evaluates Safe Pantry', () {
      final LabelIqController controller = LabelIqController(
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_alex',
            name: 'Alex',
            relation: 'Self',
          ),
        ],
      );
      addTearDown(controller.dispose);

      expect(controller.activeRulesCount, 0);
      expect(controller.monitoredSubstancesCount, 0);

      final ScanResult initialScan = controller.runScan(
        id: 'scan_brioche',
        productName: 'Golden Brioche',
        rawText: 'Ingredients: Wheat flour, refined palm oil, cane sugar, sea salt.',
        ocrConfidence: 0.97,
      );
      expect(initialScan.overallVerdict, VerdictLevel.safe);

      controller.saveScanToPantry(initialScan);
      expect(controller.pantryAlertCount, 0);

      // Adding a DANGER custom rule triggers re-evaluation -> Safe Pantry flags DANGER.
      expect(
        controller.addCustomRule(
          'p_alex',
          const CustomRule(
            id: 'custom_palm',
            keyword: 'palm oil',
            severity: CustomRuleSeverity.danger,
          ),
        ),
        isTrue,
      );
      expect(controller.activeRulesCount, 1);
      expect(controller.monitoredSubstancesCount, 1);
      expect(controller.pantryItems.single.currentVerdict, VerdictLevel.danger);
      expect(controller.pantryAlertCount, 1);

      // Re-scanning the same product produces a DANGER verdict with TriggerCategory.custom.
      final ScanResult rescan = controller.runScan(
        id: 'scan_brioche_2',
        productName: 'Golden Brioche',
        rawText: 'Ingredients: Wheat flour, refined palm oil, cane sugar, sea salt.',
        ocrConfidence: 0.97,
      );
      expect(rescan.overallVerdict, VerdictLevel.danger);
      expect(
        rescan.profileVerdicts.single.triggers.single.category,
        TriggerCategory.custom,
      );

      // Disabling the custom rule restores SAFE verdict in Safe Pantry.
      expect(controller.toggleCustomRule('p_alex', 'custom_palm'), isTrue);
      expect(controller.activeRulesCount, 0);
      expect(controller.monitoredSubstancesCount, 0);
      expect(controller.pantryItems.single.currentVerdict, VerdictLevel.safe);
      expect(controller.pantryAlertCount, 0);
    });

    test('manages recall alerts and exports versioned backup JSON snapshot', () {
      final LabelIqController controller = LabelIqController(
        locale: AppLocale.de,
        themeMode: ThemeMode.dark,
        offlineMode: false,
      );
      addTearDown(controller.dispose);

      controller.setRecallAlerts(<RecallAlert>[
        RecallAlert(
          id: 'rec_1',
          productName: 'Dark Chocolate 70%',
          brand: 'ChocoLab',
          reason: 'Undeclared hazelnut traces',
          issuedAt: DateTime.utc(2026, 12, 28, 12, 0),
        ),
      ]);
      expect(controller.activeRecallAlerts.length, 1);
      expect(controller.dismissRecallAlert('rec_1'), isTrue);
      expect(controller.dismissRecallAlert('rec_1'), isFalse);
      expect(controller.activeRecallAlerts, isEmpty);

      final Map<String, dynamic> snapshot = controller.toBackupJson();
      expect(snapshot['schemaVersion'], 1);
      expect(snapshot['locale'], 'de');
      expect(snapshot['themeMode'], 'dark');
      expect(snapshot['offlineMode'], isFalse);
      expect(snapshot['profiles'], isA<List<dynamic>>());
      expect((snapshot['profiles'] as List<dynamic>).length, defaultFamilyProfiles.length);
    });
  });

  group('LabelIqScope InheritedNotifier', () {
    testWidgets('rebuilds subscribed dependents on updates and avoids rebuilding read()-only widgets',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(locale: AppLocale.fr);
      addTearDown(controller.dispose);

      int dependentBuilds = 0;
      int callbackWidgetBuilds = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: LabelIqScope(
            controller: controller,
            child: Column(
              children: <Widget>[
                Builder(
                  builder: (BuildContext context) {
                    dependentBuilds += 1;
                    final AppL10n l10n = context.l10n;
                    return Text(
                      '${context.labelIq.locale.upperCode}:${l10n.navFamily}',
                    );
                  },
                ),
                Builder(
                  builder: (BuildContext context) {
                    callbackWidgetBuilds += 1;
                    return ElevatedButton(
                      onPressed: () => context.labelIqRead.cycleLocale(),
                      child: const Text('Cycle'),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('FR:Famille'), findsOneWidget);
      expect(dependentBuilds, 1);
      expect(callbackWidgetBuilds, 1);

      await tester.tap(find.text('Cycle'));
      await tester.pump();

      expect(find.text('EN:Family'), findsOneWidget);
      expect(dependentBuilds, 2);
      // Widget using labelIqRead (getInheritedWidgetOfExactType) did not rebuild
      expect(callbackWidgetBuilds, 1);
    });

    testWidgets('maybeOf returns null and of()/read() throw clear StateError outside LabelIqScope',
        (WidgetTester tester) async {
      LabelIqController? maybeController;
      Object? ofError;
      Object? readError;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              maybeController = LabelIqScope.maybeOf(context);
              try {
                LabelIqScope.of(context);
              } catch (e) {
                ofError = e;
              }
              try {
                LabelIqScope.read(context);
              } catch (e) {
                readError = e;
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(maybeController, isNull);
      expect(ofError, isA<StateError>());
      expect(readError, isA<StateError>());
    });
  });
}
