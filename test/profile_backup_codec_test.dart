import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/core/state/labeliq_controller.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/services/profile_backup_codec.dart';

void main() {
  group('ProfileBackupCodec round-trip serialization', () {
    test('encodes and decodes complete snapshot with profiles, rules, pantry, and preferences', () {
      final DateTime exportedAt = DateTime.utc(2027, 1, 2, 10, 30, 0);
      final DateTime savedAt = DateTime.utc(2027, 1, 1, 18, 15, 0);

      final ProfileBackupSnapshot original = ProfileBackupSnapshot(
        schemaVersion: ProfileBackupCodec.currentSchemaVersion,
        exportedAt: exportedAt,
        locale: AppLocale.es,
        themeMode: ThemeMode.dark,
        offlineMode: false,
        trialActivated: true,
        profiles: const <HealthProfile>[
          HealthProfile(
            id: 'prof_claire',
            name: 'Claire',
            relation: 'Mother',
            active: true,
            allergens: <String>['milk', 'sulfites'],
            strictTraces: false,
            conditions: <String>['pregnancy'],
            skinSensitivities: <String>['fragrance_26_eu'],
            medications: <String>[],
            customRules: <CustomRule>[
              CustomRule(
                id: 'rule_palm',
                keyword: 'palm oil',
                severity: CustomRuleSeverity.caution,
                note: 'Avoid refined tropical oils',
                enabled: true,
              ),
            ],
          ),
          HealthProfile(
            id: 'prof_leo',
            name: 'Léo',
            relation: 'Son',
            active: false,
            allergens: <String>['peanut', 'egg'],
            strictTraces: true,
            customRules: <CustomRule>[
              CustomRule(
                id: 'rule_e120',
                keyword: 'E120',
                severity: CustomRuleSeverity.danger,
                enabled: false,
              ),
            ],
          ),
        ],
        pantryItems: <PantryItem>[
          PantryItem(
            id: 'pantry_oat_drink',
            productName: 'Barista Oat Drink',
            brand: 'NordicOat',
            category: 'Dairy Alternative',
            rawText: 'Ingredients: Water, oats 12%, rapeseed oil, sea salt.',
            ingredients: const <String>['Water', 'Oats 12%', 'Rapeseed oil', 'Sea salt'],
            mayContain: const <String>[],
            ocrConfidence: 0.98,
            savedAt: savedAt,
            initialVerdict: VerdictLevel.safe,
            currentVerdict: VerdictLevel.safe,
            source: 'On-Device Deterministic Engine',
            note: 'Morning coffee staple',
          ),
        ],
        hasPantryItems: true,
      );

      final String encoded = ProfileBackupCodec.encode(original);
      final ProfileBackupSnapshot decoded = ProfileBackupCodec.decode(encoded);

      expect(decoded, equals(original));
      expect(decoded.schemaVersion, 1);
      expect(decoded.hasPantryItems, isTrue);
      expect(decoded.profiles.first.customRules.single.note, 'Avoid refined tropical oils');
      expect(decoded.profiles.last.active, isFalse);
      expect(decoded.profiles.last.customRules.single.enabled, isFalse);
      expect(decoded.pantryItems.single.savedAt, savedAt);
      expect(decoded.exportedAt, exportedAt);
    });

    test('supports compact encoding, locale regional tags, and tryDecode', () {
      const String regionalPayload = '''
      {
        "schemaVersion": 1,
        "locale": "DE-de",
        "themeMode": "LIGHT",
        "profiles": [
          {
            "id": "p_only",
            "name": "Hannah",
            "relation": "Self"
          }
        ]
      }
      ''';

      final ProfileBackupSnapshot? decoded = ProfileBackupCodec.tryDecode(regionalPayload);
      expect(decoded, isNotNull);
      expect(decoded!.locale, AppLocale.de);
      expect(decoded.themeMode, ThemeMode.light);
      expect(decoded.hasPantryItems, isFalse);
      expect(decoded.pantryItems, isEmpty);

      final String compact = ProfileBackupCodec.encode(
        decoded,
        pretty: false,
        includeEmptyPantry: false,
      );
      expect(compact.contains('\n'), isFalse);
      final Map<String, dynamic> rawMap = jsonDecode(compact) as Map<String, dynamic>;
      expect(rawMap.containsKey('pantryItems'), isFalse);
      expect(ProfileBackupCodec.decode(compact).profiles.single.name, 'Hannah');
    });
  });

  group('ProfileBackupCodec validation & error handling', () {
    void expectBackupError(
      String payload,
      ProfileBackupErrorCode expectedCode,
    ) {
      expect(
        () => ProfileBackupCodec.decode(payload),
        throwsA(
          isA<ProfileBackupException>()
              .having((ProfileBackupException e) => e.code, 'code', expectedCode),
        ),
      );
      expect(ProfileBackupCodec.tryDecode(payload), isNull);
    }

    test('rejects empty payload, malformed JSON, and non-object roots', () {
      expectBackupError('', ProfileBackupErrorCode.emptyPayload);
      expectBackupError('   \n\t  ', ProfileBackupErrorCode.emptyPayload);
      expectBackupError('{broken json', ProfileBackupErrorCode.invalidJson);
      expectBackupError('[]', ProfileBackupErrorCode.invalidRoot);
      expectBackupError('"string"', ProfileBackupErrorCode.invalidRoot);
      expectBackupError('42', ProfileBackupErrorCode.invalidRoot);
    });

    test('rejects missing or unsupported schemaVersion', () {
      expectBackupError(
        '{"profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.unsupportedSchemaVersion,
      );
      expectBackupError(
        '{"schemaVersion": 2, "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.unsupportedSchemaVersion,
      );
      expectBackupError(
        '{"schemaVersion": "1", "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.unsupportedSchemaVersion,
      );
      expectBackupError(
        '{"schemaVersion": 1.5, "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.unsupportedSchemaVersion,
      );
    });

    test('rejects missing, empty, malformed, and duplicate profiles', () {
      expectBackupError(
        '{"schemaVersion": 1}',
        ProfileBackupErrorCode.missingProfiles,
      );
      expectBackupError(
        '{"schemaVersion": 1, "profiles": null}',
        ProfileBackupErrorCode.missingProfiles,
      );
      expectBackupError(
        '{"schemaVersion": 1, "profiles": []}',
        ProfileBackupErrorCode.emptyProfiles,
      );
      expectBackupError(
        '{"schemaVersion": 1, "profiles": "not-a-list"}',
        ProfileBackupErrorCode.invalidProfile,
      );
      expectBackupError(
        '{"schemaVersion": 1, "profiles": ["not-an-object"]}',
        ProfileBackupErrorCode.invalidProfile,
      );
      expectBackupError(
        '{"schemaVersion": 1, "profiles": [{"id": "a"}]}',
        ProfileBackupErrorCode.invalidProfile,
      );
      expectBackupError(
        '''
        {
          "schemaVersion": 1,
          "profiles": [
            {"id": "dup", "name": "Alice"},
            {"id": "dup", "name": "Bob"}
          ]
        }
        ''',
        ProfileBackupErrorCode.duplicateProfileId,
      );
    });

    test('rejects malformed or duplicate pantryItems', () {
      expectBackupError(
        '''
        {
          "schemaVersion": 1,
          "profiles": [{"id": "a", "name": "Alice"}],
          "pantryItems": "bad"
        }
        ''',
        ProfileBackupErrorCode.invalidPantryItem,
      );
      expectBackupError(
        '''
        {
          "schemaVersion": 1,
          "profiles": [{"id": "a", "name": "Alice"}],
          "pantryItems": [{"id": "item_1", "productName": "Oat Milk"}]
        }
        ''',
        ProfileBackupErrorCode.invalidPantryItem,
      );
      expectBackupError(
        '''
        {
          "schemaVersion": 1,
          "profiles": [{"id": "a", "name": "Alice"}],
          "pantryItems": [
            {"id": "same", "productName": "A", "savedAt": "2027-01-01T00:00:00Z"},
            {"id": "same", "productName": "B", "savedAt": "2027-01-01T00:00:00Z"}
          ]
        }
        ''',
        ProfileBackupErrorCode.duplicatePantryItemId,
      );
    });

    test('rejects invalid locale, themeMode, boolean flags, and exportedAt timestamp', () {
      expectBackupError(
        '{"schemaVersion": 1, "locale": "zz", "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.invalidLocale,
      );
      expectBackupError(
        '{"schemaVersion": 1, "locale": 123, "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.invalidLocale,
      );
      expectBackupError(
        '{"schemaVersion": 1, "themeMode": "sepia", "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.invalidThemeMode,
      );
      expectBackupError(
        '{"schemaVersion": 1, "offlineMode": "yes", "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.invalidBooleanField,
      );
      expectBackupError(
        '{"schemaVersion": 1, "trialActivated": 1, "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.invalidBooleanField,
      );
      expectBackupError(
        '{"schemaVersion": 1, "exportedAt": "not-iso", "profiles": [{"id": "a", "name": "A"}]}',
        ProfileBackupErrorCode.invalidTimestamp,
      );
    });

    test('rejects invalid snapshots during encode()', () {
      expect(
        () => ProfileBackupCodec.encode(
          const ProfileBackupSnapshot(profiles: <HealthProfile>[]),
        ),
        throwsA(
          isA<ProfileBackupException>().having(
            (ProfileBackupException e) => e.code,
            'code',
            ProfileBackupErrorCode.emptyProfiles,
          ),
        ),
      );
      expect(
        () => ProfileBackupCodec.encode(
          const ProfileBackupSnapshot(
            schemaVersion: 2,
            profiles: <HealthProfile>[
              HealthProfile(id: 'a', name: 'A', relation: 'Self'),
            ],
          ),
        ),
        throwsA(
          isA<ProfileBackupException>().having(
            (ProfileBackupException e) => e.code,
            'code',
            ProfileBackupErrorCode.unsupportedSchemaVersion,
          ),
        ),
      );
      expect(
        () => ProfileBackupCodec.encode(
          const ProfileBackupSnapshot(
            profiles: <HealthProfile>[
              HealthProfile(id: 'dup', name: 'A', relation: 'Self'),
              HealthProfile(id: 'dup', name: 'B', relation: 'Child'),
            ],
          ),
        ),
        throwsA(
          isA<ProfileBackupException>().having(
            (ProfileBackupException e) => e.code,
            'code',
            ProfileBackupErrorCode.duplicateProfileId,
          ),
        ),
      );
    });
  });

  group('LabelIqController exportBackupJson & importBackupJson', () {
    test('round-trips full controller state and re-evaluates restored Safe Pantry', () {
      final LabelIqController source = LabelIqController(
        showOnboarding: false,
        locale: AppLocale.en,
        themeMode: ThemeMode.dark,
        offlineMode: false,
        trialActivated: true,
        initialProfiles: const <HealthProfile>[
          HealthProfile(
            id: 'p_maya',
            name: 'Maya',
            relation: 'Self',
            allergens: <String>['peanut'],
            strictTraces: true,
            customRules: <CustomRule>[
              CustomRule(
                id: 'r_sesame',
                keyword: 'tahini',
                severity: CustomRuleSeverity.danger,
              ),
            ],
          ),
        ],
      );
      addTearDown(source.dispose);

      final ScanResult safeScan = source.runScan(
        id: 'scan_granola',
        productName: 'Maple Oat Granola',
        rawText: 'Ingredients: Rolled oats, maple syrup, sunflower oil.',
        ocrConfidence: 0.99,
      );
      source.saveScanToPantry(safeScan, note: 'Travel snack');

      final String exportedJson = source.exportBackupJson(
        exportedAt: DateTime.utc(2027, 1, 2, 10, 45),
      );

      final LabelIqController target = LabelIqController(
        showOnboarding: false,
        locale: AppLocale.fr,
        themeMode: ThemeMode.light,
        offlineMode: true,
      );
      addTearDown(target.dispose);

      final ProfileBackupSnapshot restored = target.importBackupJson(exportedJson);
      expect(restored.profiles.single.id, 'p_maya');
      expect(target.locale, AppLocale.en);
      expect(target.themeMode, ThemeMode.dark);
      expect(target.offlineMode, isFalse);
      expect(target.trialActivated, isTrue);
      expect(target.profiles, source.profiles);
      expect(target.pantryItems, source.pantryItems);
    });

    test('fails atomically without mutating controller state on invalid JSON', () {
      final LabelIqController controller = LabelIqController(
        showOnboarding: false,
        locale: AppLocale.fr,
        themeMode: ThemeMode.light,
      );
      addTearDown(controller.dispose);

      final List<HealthProfile> beforeProfiles = controller.profiles;
      int notifications = 0;
      controller.addListener(() => notifications += 1);

      expect(
        () => controller.importBackupJson('{"schemaVersion": 99, "profiles": []}'),
        throwsA(isA<ProfileBackupException>()),
      );
      expect(controller.profiles, same(beforeProfiles));
      expect(controller.locale, AppLocale.fr);
      expect(notifications, 0);
    });
  });
}
