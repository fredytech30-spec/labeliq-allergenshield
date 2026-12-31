import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';
import 'package:labeliq/data/allergen_db.dart';
import 'package:labeliq/models/labeliq_models.dart';
import 'package:labeliq/services/e_number_catalog.dart';

void main() {
  group('ENumberCatalog completeness & 4-language invariants', () {
    test('contains 35+ unique additives including all critical roadmap codes', () {
      expect(ENumberCatalog.entries.length, greaterThanOrEqualTo(35));
      expect(
        ENumberCatalog.entriesByCode.length,
        ENumberCatalog.entries.length,
      );

      const List<String> requiredCodes = <String>[
        'E1105',
        'E322',
        'E306',
        'E621',
        'E220',
        'E221',
        'E222',
        'E223',
        'E224',
        'E225',
        'E226',
        'E227',
        'E228',
        'E120',
        'E904',
      ];
      for (final String code in requiredCodes) {
        expect(
          ENumberCatalog.lookup(code),
          isNotNull,
          reason: 'Expected required additive $code in ENumberCatalog',
        );
      }
    });

    test('every entry has non-empty FR/EN/ES/DE copy and valid rule links', () {
      for (final ENumberEntry entry in ENumberCatalog.entries) {
        expect(
          ENumberCatalog.normalizeCode(entry.code),
          entry.code,
          reason: 'Entry code ${entry.code} must be canonical',
        );

        for (final AppLocale locale in AppLocale.values) {
          expect(entry.names.containsKey(locale), isTrue, reason: entry.code);
          expect(
            entry.functions.containsKey(locale),
            isTrue,
            reason: entry.code,
          );
          expect(
            entry.riskSummaries.containsKey(locale),
            isTrue,
            reason: entry.code,
          );
          expect(entry.nameFor(locale).trim(), isNotEmpty, reason: entry.code);
          expect(
            entry.functionFor(locale).trim(),
            isNotEmpty,
            reason: entry.code,
          );
          expect(
            entry.riskSummaryFor(locale).trim(),
            isNotEmpty,
            reason: entry.code,
          );
        }

        for (final String ruleId in entry.linkedRuleIds) {
          expect(
            ruleDefinitionById.containsKey(ruleId),
            isTrue,
            reason:
                '${entry.code} references unknown ruleDefinitionById[$ruleId]',
          );
        }
      }

      for (final AdditiveOrigin origin in AdditiveOrigin.values) {
        for (final AppLocale locale in AppLocale.values) {
          expect(origin.labelFor(locale).trim(), isNotEmpty);
        }
      }
    });

    test('verifies critical allergen, origin, and dietary metadata', () {
      final ENumberEntry lysozyme = ENumberCatalog.lookup('E1105')!;
      expect(lysozyme.origin, AdditiveOrigin.animal);
      expect(lysozyme.defaultRiskLevel, VerdictLevel.danger);
      expect(lysozyme.linkedRuleIds, contains('egg'));
      expect(lysozyme.vegan, isFalse);

      final ENumberEntry carmine = ENumberCatalog.lookup('E120')!;
      expect(carmine.origin, AdditiveOrigin.animal);
      expect(carmine.vegan, isFalse);
      expect(carmine.vegetarian, isFalse);

      final ENumberEntry shellac = ENumberCatalog.lookup('E904')!;
      expect(shellac.origin, AdditiveOrigin.animal);
      expect(shellac.vegan, isFalse);
      expect(shellac.vegetarian, isFalse);

      final ENumberEntry msg = ENumberCatalog.lookup('E621')!;
      expect(msg.linkedRuleIds, contains('hypertension'));

      for (int codeNum = 220; codeNum <= 228; codeNum++) {
        final ENumberEntry sulfite = ENumberCatalog.lookup('E$codeNum')!;
        expect(sulfite.defaultRiskLevel, VerdictLevel.danger);
        expect(sulfite.linkedRuleIds, contains('sulfites'));
      }
    });
  });

  group('ENumberCatalog normalization, lookup & regex extraction', () {
    test('normalizeCode and lookup accept varied casing, spaces, and hyphens', () {
      expect(ENumberCatalog.normalizeCode('E1105'), 'E1105');
      expect(ENumberCatalog.normalizeCode('e 1105'), 'E1105');
      expect(ENumberCatalog.normalizeCode('  E-224 '), 'E224');
      expect(ENumberCatalog.normalizeCode('E150D'), 'E150d');
      expect(ENumberCatalog.normalizeCode('e-472E'), 'E472e');

      expect(ENumberCatalog.lookup('e 322')?.code, 'E322');
      expect(ENumberCatalog.lookup('E-306')?.code, 'E306');
      expect(ENumberCatalog.lookup('E150D')?.code, 'E150d');

      expect(ENumberCatalog.normalizeCode(''), isNull);
      expect(ENumberCatalog.normalizeCode('E12'), isNull);
      expect(ENumberCatalog.normalizeCode('E12345'), isNull);
      expect(ENumberCatalog.normalizeCode('PE220'), isNull);
      expect(ENumberCatalog.normalizeCode('E220mg'), isNull);
      expect(ENumberCatalog.lookup('sugar'), isNull);
    });

    test('extractCodes extracts unique canonical codes in order without false positives', () {
      const String label =
          'Ingredients: table 123, coffee 200g, preservative: E1105 (lysozyme), '
          'emulsifier E 322, E-621, e1105, caramel color E150D, sulfites E220-E224, '
          'invalid E12, code E12345, prefix PE220, dosage E220mg.';

      expect(ENumberCatalog.containsENumber(label), isTrue);
      expect(
        ENumberCatalog.extractCodes(label),
        <String>['E1105', 'E322', 'E621', 'E150d', 'E220', 'E224'],
      );
    });

    test('extractCodes handles en-dash ranges and empty/clean text', () {
      expect(
        ENumberCatalog.extractCodes('Contains sulfites (E220–E228) and E120.'),
        <String>['E220', 'E228', 'E120'],
      );
      expect(
        ENumberCatalog.containsENumber('Table 123, organic rice, sea salt.'),
        isFalse,
      );
      expect(
        ENumberCatalog.extractCodes('Table 123, organic rice, sea salt.'),
        isEmpty,
      );
    });

    test('extractEntries resolves known additives and skips unknown E-codes safely', () {
      final List<ENumberEntry> entries = ENumberCatalog.extractEntries(
        'Contains E999, E 1105, E904, and E-306.',
      );
      expect(
        entries.map((ENumberEntry e) => e.code).toList(growable: false),
        <String>['E1105', 'E904', 'E306'],
      );
      expect(ENumberCatalog.extractEntries('   '), isEmpty);
    });
  });
}
