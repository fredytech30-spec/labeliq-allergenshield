import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/main.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/screens/family_screen.dart';
import 'package:labeliq/screens/scanner_screen.dart';
import 'package:labeliq/widgets/recall_alert_banner.dart';
import 'package:labeliq/widgets/weekly_serenity_card.dart';

ScanResult _scanAt({
  required String id,
  required DateTime timestamp,
  required VerdictLevel verdict,
}) {
  return ScanResult(
    id: id,
    timestamp: timestamp,
    mode: ScanMode.label,
    productName: 'Product $id',
    brand: 'Brand',
    category: 'Food',
    detectedLang: 'EN',
    rawText: 'Oats, water',
    ingredients: const <String>['Oats', 'water'],
    mayContain: const <String>[],
    ocrConfidence: verdict == VerdictLevel.unverified ? 0.65 : 0.98,
    overallVerdict: verdict,
    profileVerdicts: const <ProfileVerdict>[],
    alternatives: const <SafeAlternative>[],
    source: 'Test',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WeeklySerenitySummary aggregation', () {
    test(
        'aggregates 7-day buckets accurately and ignores scans older than 7 days',
        () {
      final DateTime anchor = DateTime(2026, 12, 29, 19, 30);
      final List<ScanResult> history = <ScanResult>[
        // Outside 7-day window (8 days ago) -> excluded
        _scanAt(
          id: 'old',
          timestamp: DateTime(2026, 12, 21, 10, 0),
          verdict: VerdictLevel.danger,
        ),
        // 6 days ago (first bucket)
        _scanAt(
          id: 'd0_safe',
          timestamp: DateTime(2026, 12, 23, 8, 0),
          verdict: VerdictLevel.safe,
        ),
        // 2 days ago
        _scanAt(
          id: 'd4_caution',
          timestamp: DateTime(2026, 12, 27, 12, 0),
          verdict: VerdictLevel.caution,
        ),
        _scanAt(
          id: 'd4_unverified',
          timestamp: DateTime(2026, 12, 27, 15, 0),
          verdict: VerdictLevel.unverified,
        ),
        // Today (last bucket)
        _scanAt(
          id: 'd6_safe',
          timestamp: DateTime(2026, 12, 29, 9, 0),
          verdict: VerdictLevel.safe,
        ),
        _scanAt(
          id: 'd6_danger',
          timestamp: DateTime(2026, 12, 29, 14, 0),
          verdict: VerdictLevel.danger,
        ),
      ];

      final WeeklySerenitySummary summary = WeeklySerenitySummary.fromHistory(
        history,
        anchorDate: anchor,
      );

      expect(summary.buckets, hasLength(7));
      expect(summary.totalScans, 5);
      expect(summary.safeScans, 2);
      expect(summary.cautionScans, 2);
      expect(summary.dangerScans, 1);
      expect(summary.alertScans, 3);
      expect(summary.serenityPercent, 40);

      expect(summary.buckets.first.day, DateTime(2026, 12, 23));
      expect(summary.buckets.first.safeCount, 1);
      expect(summary.buckets[4].cautionCount, 2);
      expect(summary.buckets.last.day, DateTime(2026, 12, 29));
      expect(summary.buckets.last.safeCount, 1);
      expect(summary.buckets.last.dangerCount, 1);
    });

    test('returns zeroed 7-day telemetry when scan history is empty', () {
      final WeeklySerenitySummary summary = WeeklySerenitySummary.fromHistory(
        const <ScanResult>[],
        anchorDate: DateTime(2026, 12, 29),
      );

      expect(summary.buckets, hasLength(7));
      expect(summary.totalScans, 0);
      expect(summary.serenityPercent, 0);
      expect(summary.buckets.every((DailySerenityBucket b) => b.total == 0),
          isTrue);
    });
  });

  group('WeeklySerenityCard & RecallAlertBanner UI', () {
    final List<String> hapticCalls = <String>[];

    setUp(() {
      hapticCalls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            hapticCalls.add(call.arguments as String);
          }
          return null;
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets(
        'renders WeeklySerenityCard in FamilyScreen with CustomPainter, tabularFigures, and reduced motion',
        (WidgetTester tester) async {
      final DateTime now = DateTime.now();
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 1,
        locale: AppLocale.en,
        initialHistory: <ScanResult>[
          _scanAt(id: 's1', timestamp: now, verdict: VerdictLevel.safe),
          _scanAt(id: 's2', timestamp: now, verdict: VerdictLevel.safe),
          _scanAt(id: 's3', timestamp: now, verdict: VerdictLevel.danger),
          _scanAt(
            id: 's4',
            timestamp: now.subtract(const Duration(days: 1)),
            verdict: VerdictLevel.caution,
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LabelIqApp(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.byType(FamilyScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(WeeklySerenityCard),
        200,
        scrollable: find.descendant(
          of: find.byType(FamilyScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WeeklySerenityCard), findsOneWidget);
      expect(find.text(AppL10n.en.weeklySerenityTitle), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('${AppL10n.en.verdictSafeTag} · 2'), findsOneWidget);
      expect(
        find.text(
          '${AppL10n.en.filterDanger} / ${AppL10n.en.filterCaution} · 2',
        ),
        findsOneWidget,
      );

      final Text percentText = tester.widget<Text>(find.text('50%'));
      expect(
        percentText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      final CustomPaint chartPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(WeeklySerenityCard),
          matching: find.byWidgetPredicate(
            (Widget w) =>
                w is CustomPaint && w.painter is WeeklySerenityChartPainter,
          ),
        ),
      );
      final WeeklySerenityChartPainter painter =
          chartPaint.painter! as WeeklySerenityChartPainter;
      expect(painter.progress, 1.0);
      expect(painter.buckets, hasLength(7));
    });

    testWidgets(
        'renders RecallAlertBanner in ScannerScreen (Obsidian Dark), meets >=48dp target, and dismisses with haptic & toast',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 0,
        locale: AppLocale.en,
        themeMode: ThemeMode.dark,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      final BuildContext scannerCtx = tester.element(find.byType(ScannerScreen));
      expect(scannerCtx.liq.brightness, Brightness.dark);
      expect(find.byType(RecallAlertBanner), findsOneWidget);
      expect(find.text(AppL10n.en.recallAlertBannerTitle), findsOneWidget);
      expect(find.text('Golden Butter Shortbread · Biscuiterie du Moulin'),
          findsOneWidget);
      expect(find.text('Léo'), findsOneWidget);

      final Finder dismissFinder = find.text(AppL10n.en.recallAlertDismissCta);
      expect(dismissFinder, findsOneWidget);
      final Size dismissSize = tester.getSize(
        find.ancestor(of: dismissFinder, matching: find.byType(OutlinedButton)),
      );
      expect(dismissSize.width, greaterThanOrEqualTo(48));
      expect(dismissSize.height, greaterThanOrEqualTo(48));

      await tester.tap(dismissFinder);
      await tester.pumpAndSettle();

      expect(controller.activeRecallAlerts, isEmpty);
      expect(hapticCalls, contains('HapticFeedbackType.selectionClick'));
      expect(
        find.text(
          AppL10n.en.recallDismissedToast('Golden Butter Shortbread'),
        ),
        findsOneWidget,
      );
      expect(find.text(AppL10n.en.recallAlertBannerTitle), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });

    testWidgets(
        'surfaces counter pill for multiple alerts and advances smoothly on dismiss',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 0,
        locale: AppLocale.fr,
        initialRecallAlerts: <RecallAlert>[
          RecallAlert(
            id: 'rec_1',
            productName: 'Biscuit Noisette',
            brand: 'Atelier Bio',
            reason: 'Traces d’arachide non déclarées.',
            affectedLot: 'LOT-A1',
            severity: VerdictLevel.danger,
            issuedAt: DateTime.utc(2026, 12, 29, 9),
          ),
          RecallAlert(
            id: 'rec_2',
            productName: 'Crème Hydratante',
            brand: 'DermaCare',
            reason: 'Nouveau parfum ajouté.',
            severity: VerdictLevel.caution,
            issuedAt: DateTime.utc(2026, 12, 29, 8),
            isReformulation: true,
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Biscuit Noisette · Atelier Bio'), findsOneWidget);
      expect(find.text(AppL10n.fr.recallLotLabel('LOT-A1')), findsOneWidget);

      await tester.tap(find.text(AppL10n.fr.recallAlertDismissCta));
      await tester.pumpAndSettle();

      expect(controller.activeRecallAlerts.length, 1);
      expect(find.text('Crème Hydratante · DermaCare'), findsOneWidget);
      expect(find.text('REFORMULATION'), findsOneWidget);
    });
  });
}
