import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/core/theme/labeliq_theme.dart';
import 'package:labeliq/main.dart';
import 'package:labeliq/screens/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseBackupPayload validation', () {
    test('parses valid schemaVersion 1 JSON snapshot with profiles and preferences', () {
      const String payload = '''
      {
        "schemaVersion": 1,
        "locale": "es",
        "themeMode": "dark",
        "offlineMode": false,
        "profiles": [
          {
            "id": "p_maya",
            "name": "Maya",
            "relation": "Daughter",
            "active": true,
            "allergens": ["peanut", "sesame"],
            "strictTraces": true
          }
        ]
      }
      ''';

      final ParsedBackupSnapshot snapshot = parseBackupPayload(payload);
      expect(snapshot.profiles, hasLength(1));
      expect(snapshot.profiles.single.id, 'p_maya');
      expect(snapshot.profiles.single.allergens, <String>['peanut', 'sesame']);
      expect(snapshot.locale, AppLocale.es);
      expect(snapshot.themeMode, ThemeMode.dark);
      expect(snapshot.offlineMode, isFalse);
    });

    test('rejects invalid JSON, wrong schemaVersion, and empty profile lists', () {
      expect(() => parseBackupPayload('not json'), throwsFormatException);
      expect(() => parseBackupPayload('[]'), throwsFormatException);
      expect(
        () => parseBackupPayload('{"schemaVersion": 2, "profiles": [{"id": "a", "name": "A"}]}'),
        throwsFormatException,
      );
      expect(
        () => parseBackupPayload('{"schemaVersion": 1, "profiles": []}'),
        throwsFormatException,
      );
    });
  });

  group('SettingsScreen UX, 4-language selector, dark mode, and JSON backup modals', () {
    final List<String> clipboardCopies = <String>[];
    final List<String> hapticCalls = <String>[];

    setUp(() {
      clipboardCopies.clear();
      hapticCalls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            final Map<Object?, Object?> args =
                call.arguments as Map<Object?, Object?>;
            clipboardCopies.add(args['text'] as String);
          } else if (call.method == 'HapticFeedback.vibrate') {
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
        'switches 4 locales directly via ChoiceChips and toggles Obsidian Dark theme',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 3,
        locale: AppLocale.fr,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);

      // Select ES directly via ChoiceChip
      await tester.tap(find.text('ES · Español'));
      await tester.pumpAndSettle();
      expect(controller.locale, AppLocale.es);
      expect(
        find.descendant(
          of: find.byType(SettingsScreen),
          matching: find.text(AppL10n.es.settingsTitle),
        ),
        findsOneWidget,
      );

      // Select DE directly via ChoiceChip
      await tester.tap(find.text('DE · Deutsch'));
      await tester.pumpAndSettle();
      expect(controller.locale, AppLocale.de);
      expect(
        find.descendant(
          of: find.byType(SettingsScreen),
          matching: find.text(AppL10n.de.settingsTitle),
        ),
        findsOneWidget,
      );

      // Toggle Obsidian Dark switch
      await tester.tap(find.text(AppL10n.de.darkModeLabel));
      await tester.pumpAndSettle();
      expect(controller.isDarkMode, isTrue);
      final BuildContext ctx = tester.element(find.byType(SettingsScreen));
      expect(ctx.liq.brightness, Brightness.dark);
      expect(hapticCalls, contains('HapticFeedbackType.selectionClick'));
    });

    testWidgets(
        'exports schemaVersion 1 JSON to clipboard and validates/imports JSON backup',
        (WidgetTester tester) async {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        tabIndex: 3,
        locale: AppLocale.en,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(LabelIqApp(controller: controller));
      await tester.pumpAndSettle();

      // 1. Open Export JSON Backup modal and copy
      final Finder exportTile = find.text(AppL10n.en.backupExportTitle);
      await tester.scrollUntilVisible(
        exportTile,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(exportTile);
      await tester.pumpAndSettle();

      // Dialog contains FilledButton labeled Export JSON Backup
      final Finder copyExportBtn = find.widgetWithText(
        FilledButton,
        AppL10n.en.backupExportTitle,
      );
      expect(copyExportBtn, findsOneWidget);
      await tester.tap(copyExportBtn);
      await tester.pumpAndSettle();

      expect(clipboardCopies, hasLength(1));
      final Map<String, dynamic> exported =
          jsonDecode(clipboardCopies.single) as Map<String, dynamic>;
      expect(exported['schemaVersion'], 1);
      expect(exported['profiles'], isA<List<dynamic>>());

      // 2. Open Import JSON Backup modal, test invalid JSON error, then valid import
      final Finder importTile = find.text(AppL10n.en.backupImportTitle);
      await tester.ensureVisible(importTile);
      await tester.tap(importTile);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '{"schemaVersion": 99}');
      await tester.tap(find.text(AppL10n.en.saveCta));
      await tester.pumpAndSettle();

      expect(find.text(AppL10n.en.backupInvalidJsonError), findsOneWidget);
      expect(controller.profiles.length, 3); // unchanged on invalid input

      const String validJson = '''
      {
        "schemaVersion": 1,
        "locale": "de",
        "themeMode": "dark",
        "offlineMode": false,
        "profiles": [
          {
            "id": "p_imported",
            "name": "Elena",
            "relation": "Self",
            "active": true,
            "allergens": ["milk"],
            "strictTraces": false
          }
        ]
      }
      ''';
      await tester.enterText(find.byType(TextField), validJson);
      await tester.tap(find.text(AppL10n.en.saveCta));
      await tester.pumpAndSettle();

      expect(controller.profiles, hasLength(1));
      expect(controller.profiles.single.name, 'Elena');
      expect(controller.locale, AppLocale.de);
      expect(controller.isDarkMode, isTrue);
      expect(controller.offlineMode, isFalse);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
    });
  });
}
