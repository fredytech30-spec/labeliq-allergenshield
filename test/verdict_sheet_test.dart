import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/screens/verdict_sheet.dart';

ScanResult _buildSampleScan({
  required VerdictLevel verdict,
  double ocrConfidence = 0.96,
}) {
  return ScanResult(
    id: 'test_scan_${verdict.name}',
    timestamp: DateTime.utc(2026, 12, 23, 19, 45),
    mode: ScanMode.label,
    productName: 'Artisan Almond Biscuits',
    brand: 'Maison Test',
    category: 'Packaged Food',
    detectedLang: 'EN',
    rawText: 'Wheat flour, sugar, palm oil',
    ingredients: const <String>['Wheat flour', 'sugar', 'palm oil'],
    mayContain: const <String>[],
    ocrConfidence: ocrConfidence,
    overallVerdict: verdict,
    profileVerdicts: <ProfileVerdict>[
      ProfileVerdict(
        profileId: 'p1',
        profileName: 'Léo',
        verdict: verdict,
        triggers: verdict == VerdictLevel.danger
            ? const <TriggeredRule>[
                TriggeredRule(
                  ruleId: 'egg',
                  category: TriggerCategory.allergen,
                  matchedIngredient: 'E1105',
                  label: 'Egg (Lysozyme)',
                  explanation: 'E1105 is derived from egg white.',
                  isDanger: true,
                ),
              ]
            : const <TriggeredRule>[],
      ),
    ],
    alternatives: const <SafeAlternative>[],
    source: 'On-Device Deterministic Engine',
  );
}

Widget _wrapSheet({
  required ScanResult result,
  required ThemeData theme,
  bool disableAnimations = false,
  bool isEn = true,
}) {
  return MaterialApp(
    theme: theme,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(
        body: VerdictSheetBody(
          result: result,
          isEn: isEn,
          scrollController: ScrollController(),
          onOpenAllergyCard: () {},
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VerdictSheetBody haptic feedback', () {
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

    testWidgets('fires heavyImpact for DANGER verdict', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrapSheet(
          result: _buildSampleScan(verdict: VerdictLevel.danger),
          theme: buildLabelIqLightTheme(),
        ),
      );
      await tester.pumpAndSettle();

      expect(hapticCalls, contains('HapticFeedbackType.heavyImpact'));
    });

    testWidgets('fires mediumImpact for SAFE, CAUTION, and UNVERIFIED verdicts',
        (WidgetTester tester) async {
      for (final VerdictLevel level in <VerdictLevel>[
        VerdictLevel.safe,
        VerdictLevel.caution,
        VerdictLevel.unverified,
      ]) {
        hapticCalls.clear();
        await tester.pumpWidget(
          _wrapSheet(
            result: _buildSampleScan(
              verdict: level,
              ocrConfidence: level == VerdictLevel.unverified ? 0.68 : 0.96,
            ),
            theme: buildLabelIqLightTheme(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          hapticCalls,
          contains('HapticFeedbackType.mediumImpact'),
          reason: '$level should trigger mediumImpact',
        );
      }
    });
  });

  group('VerdictGeometryBadge & OcrConfidenceGauge CustomPainters', () {
    testWidgets('renders distinct colorblind-safe geometry painter per verdict',
        (WidgetTester tester) async {
      final Map<VerdictLevel, Type> expectedPainters = <VerdictLevel, Type>{
        VerdictLevel.safe: ShieldBadgePainter,
        VerdictLevel.caution: TriangleBadgePainter,
        VerdictLevel.unverified: TriangleBadgePainter,
        VerdictLevel.danger: OctagonBadgePainter,
      };

      for (final MapEntry<VerdictLevel, Type> entry
          in expectedPainters.entries) {
        await tester.pumpWidget(
          _wrapSheet(
            result: _buildSampleScan(
              verdict: entry.key,
              ocrConfidence: entry.key == VerdictLevel.unverified ? 0.68 : 0.94,
            ),
            theme: buildLabelIqLightTheme(),
          ),
        );
        await tester.pumpAndSettle();

        final CustomPaint badgePaint = tester.widget<CustomPaint>(
          find.descendant(
            of: find.byType(VerdictGeometryBadge),
            matching: find.byType(CustomPaint),
          ),
        );
        expect(
          badgePaint.painter.runtimeType,
          entry.value,
          reason: '${entry.key} should use ${entry.value}',
        );
      }
    });

    testWidgets('renders OCR gauge with tabular figures and Fail-Safe <85% state',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrapSheet(
          result: _buildSampleScan(
            verdict: VerdictLevel.unverified,
            ocrConfidence: 0.68,
          ),
          theme: buildLabelIqLightTheme(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('68%'), findsOneWidget);
      expect(find.text('OCR <85%'), findsOneWidget);

      final Text pctText = tester.widget<Text>(find.text('68%'));
      expect(
        pctText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      final CustomPaint gaugePaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(OcrConfidenceGauge),
          matching: find.byType(CustomPaint),
        ),
      );
      final OcrGaugePainter painter = gaugePaint.painter! as OcrGaugePainter;
      expect(painter.confidence, closeTo(0.68, 0.001));
      expect(painter.progress, closeTo(1.0, 0.001));
      expect(painter.threshold, closeTo(0.85, 0.001));
    });

    testWidgets('animates OCR gauge over <=220ms and respects disableAnimations',
        (WidgetTester tester) async {
      // With animations enabled, frame 0 starts at progress < 1.0 and settles by 220ms.
      await tester.pumpWidget(
        _wrapSheet(
          result: _buildSampleScan(
            verdict: VerdictLevel.safe,
            ocrConfidence: 0.95,
          ),
          theme: buildLabelIqLightTheme(),
          disableAnimations: false,
        ),
      );
      final CustomPaint startPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(OcrConfidenceGauge),
          matching: find.byType(CustomPaint),
        ),
      );
      expect((startPaint.painter! as OcrGaugePainter).progress, 0.0);

      await tester.pump(const Duration(milliseconds: 220));
      final CustomPaint endPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(OcrConfidenceGauge),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(
        (endPaint.painter! as OcrGaugePainter).progress,
        closeTo(1.0, 0.001),
      );

      // With disableAnimations: true, frame 0 renders immediately at progress == 1.0.
      await tester.pumpWidget(
        _wrapSheet(
          result: _buildSampleScan(
            verdict: VerdictLevel.danger,
            ocrConfidence: 0.92,
          ),
          theme: buildLabelIqDarkTheme(),
          disableAnimations: true,
        ),
      );
      final CustomPaint reducedMotionPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(OcrConfidenceGauge),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(
        (reducedMotionPaint.painter! as OcrGaugePainter).progress,
        closeTo(1.0, 0.001),
      );
    });

    testWidgets('renders cleanly in Obsidian Dark and Allergy Card dialog meets >= 48dp touch target',
        (WidgetTester tester) async {
      final LabelIqController controller =
          LabelIqController(locale: AppLocale.en);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        LabelIqScope(
          controller: controller,
          child: MaterialApp(
            theme: buildLabelIqDarkTheme(),
            home: Builder(
              builder: (BuildContext context) {
                return Scaffold(
                  body: Center(
                    child: FilledButton(
                      onPressed: () {
                        showVerdictSheet(
                          context,
                          _buildSampleScan(verdict: VerdictLevel.danger),
                          onOpenAllergyCard: () {
                            showAllergyCardDialog(
                              context,
                              const <HealthProfile>[],
                            );
                          },
                        );
                      },
                      child: const Text('Open Verdict'),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Verdict'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.text('DO NOT USE / AVOID'), findsOneWidget);

      final Finder allergyCardButton = find.text('Allergy Card');
      await tester.ensureVisible(allergyCardButton);
      await tester.pumpAndSettle();
      await tester.tap(allergyCardButton);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.text('Copy (JA)'), findsOneWidget);

      final Size closeSize = tester.getSize(find.byType(IconButton));
      expect(closeSize.width, greaterThanOrEqualTo(48));
      expect(closeSize.height, greaterThanOrEqualTo(48));
    });
  });
}
