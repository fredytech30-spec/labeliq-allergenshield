import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/main.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/screens/family_screen.dart';
import 'package:labeliq/widgets/custom_blacklist_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CustomBlacklistSheet per-member editor', () {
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
        'adds danger/caution rules, prevents duplicates, toggles, removes, and updates FamilyScreen card',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 1,
        locale: AppLocale.en,
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_claire',
            name: 'Claire',
            relation: 'Mother',
            allergens: <String>['peanut'],
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(FamilyScreen), findsOneWidget);
      final Finder openBtn =
          find.byKey(const ValueKey<String>('blacklist_btn_p_claire'));
      expect(openBtn, findsOneWidget);

      final Size openBtnSize = tester.getSize(openBtn);
      expect(openBtnSize.width, greaterThanOrEqualTo(48));
      expect(openBtnSize.height, greaterThanOrEqualTo(48));

      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      expect(find.byType(CustomBlacklistSheet), findsOneWidget);
      expect(find.text(AppL10n.en.customBlacklistEmpty), findsOneWidget);
      expect(find.text('0 / 0'), findsOneWidget);

      // Add a DANGER rule ("palm oil").
      await tester.enterText(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.byType(TextField),
        ),
        'palm oil',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.text(AppL10n.en.addCta),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.profiles.single.customRules, hasLength(1));
      expect(controller.profiles.single.customRules.single.keyword, 'palm oil');
      expect(
        controller.profiles.single.customRules.single.severity,
        CustomRuleSeverity.danger,
      );
      expect(find.text('1 / 1'), findsOneWidget);
      expect(hapticCalls, contains('HapticFeedbackType.mediumImpact'));

      // Duplicate keyword (case-insensitive) is ignored cleanly.
      await tester.enterText(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.byType(TextField),
        ),
        'PALM OIL',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.text(AppL10n.en.addCta),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.profiles.single.customRules, hasLength(1));

      // Switch severity to CAUTION and add "E621".
      await tester.tap(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.text(AppL10n.en.verdictCautionTag),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.byType(TextField),
        ),
        'E621',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.text(AppL10n.en.addCta),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.profiles.single.customRules, hasLength(2));
      expect(controller.profiles.single.customRules.last.keyword, 'E621');
      expect(
        controller.profiles.single.customRules.last.severity,
        CustomRuleSeverity.caution,
      );
      expect(find.text('2 / 2'), findsOneWidget);

      final Text countText = tester.widget<Text>(find.text('2 / 2'));
      expect(
        countText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      // Verify >= 48dp delete touch target and toggle first rule off.
      final Finder deleteIcons = find.descendant(
        of: find.byType(CustomBlacklistSheet),
        matching: find.byTooltip(AppL10n.en.pantryRemoveCta),
      );
      expect(deleteIcons, findsNWidgets(2));
      final Size deleteSize = tester.getSize(deleteIcons.first);
      expect(deleteSize.width, greaterThanOrEqualTo(48));
      expect(deleteSize.height, greaterThanOrEqualTo(48));

      final Finder switches = find.descendant(
        of: find.byType(CustomBlacklistSheet),
        matching: find.byType(Switch),
      );
      await tester.tap(switches.first);
      await tester.pumpAndSettle();

      expect(controller.profiles.single.customRules.first.enabled, isFalse);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(hapticCalls, contains('HapticFeedbackType.selectionClick'));

      // Remove disabled rule ("palm oil").
      await tester.tap(deleteIcons.first);
      await tester.pumpAndSettle();

      expect(controller.profiles.single.customRules, hasLength(1));
      expect(controller.profiles.single.customRules.single.keyword, 'E621');
      expect(find.text('1 / 1'), findsOneWidget);

      // Close sheet and confirm FamilyScreen reflects active rule pill + count.
      Navigator.of(tester.element(find.byType(CustomBlacklistSheet))).pop();
      await tester.pumpAndSettle();

      expect(
        find.text('${AppL10n.en.customBlacklistTitle} (1)'),
        findsOneWidget,
      );
      expect(find.text('E621'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });

    testWidgets(
        'renders cleanly in Obsidian Dark with reduced motion across locales',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 1,
        locale: AppLocale.de,
        themeMode: ThemeMode.dark,
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_leo',
            name: 'Léo',
            relation: 'Son',
            customRules: <CustomRule>[
              CustomRule(
                id: 'r_carrageenan',
                keyword: 'Carrageen',
                severity: CustomRuleSeverity.caution,
              ),
            ],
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

      final BuildContext familyCtx = tester.element(find.byType(FamilyScreen));
      expect(familyCtx.liq.brightness, Brightness.dark);

      await tester.tap(
        find.byKey(const ValueKey<String>('blacklist_btn_p_leo')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CustomBlacklistSheet), findsOneWidget);
      expect(find.text('Léo · ${AppL10n.de.customBlacklistTitle}'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CustomBlacklistSheet),
          matching: find.text('Carrageen'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });
  });
}
