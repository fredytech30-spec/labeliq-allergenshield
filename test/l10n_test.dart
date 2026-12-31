import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/l10n/app_l10n.dart';

void main() {
  group('AppLocale', () {
    test('defines all 4 required languages with valid metadata and cycling', () {
      expect(
        AppLocale.values,
        <AppLocale>[AppLocale.fr, AppLocale.en, AppLocale.es, AppLocale.de],
      );
      expect(AppLocale.fr.code, 'fr');
      expect(AppLocale.en.code, 'en');
      expect(AppLocale.es.code, 'es');
      expect(AppLocale.de.code, 'de');

      expect(AppLocale.fr.upperCode, 'FR');
      expect(AppLocale.en.upperCode, 'EN');
      expect(AppLocale.es.upperCode, 'ES');
      expect(AppLocale.de.upperCode, 'DE');

      expect(AppLocale.fr.next, AppLocale.en);
      expect(AppLocale.en.next, AppLocale.es);
      expect(AppLocale.es.next, AppLocale.de);
      expect(AppLocale.de.next, AppLocale.fr);

      expect(AppLocale.es.flutterLocale, const Locale('es'));
    });

    test('fromCode normalizes tags and falls back to fr safely', () {
      expect(AppLocale.fromCode('fr'), AppLocale.fr);
      expect(AppLocale.fromCode('EN'), AppLocale.en);
      expect(AppLocale.fromCode('es-ES'), AppLocale.es);
      expect(AppLocale.fromCode('de_DE'), AppLocale.de);
      expect(AppLocale.fromCode(null), AppLocale.fr);
      expect(AppLocale.fromCode(''), AppLocale.fr);
      expect(AppLocale.fromCode('ja'), AppLocale.fr);
    });
  });

  group('AppL10n completeness & zero-empty-key invariants', () {
    test('all 4 locales are registered and match their AppLocale', () {
      for (final AppLocale locale in AppLocale.values) {
        final AppL10n dict = AppL10n.of(locale);
        expect(dict.locale, locale);
        expect(AppL10n.fromFlutterLocale(locale.flutterLocale).locale, locale);
      }
      expect(AppL10n.fromBool(isEn: false).locale, AppLocale.fr);
      expect(AppL10n.fromBool(isEn: true).locale, AppLocale.en);
    });

    test('every static key is non-empty and key sets match across FR/EN/ES/DE', () {
      final Map<String, String> baselineKeys = AppL10n.fr.toMap();
      expect(baselineKeys.length, greaterThanOrEqualTo(100));

      for (final AppLocale locale in AppLocale.values) {
        final Map<String, String> entries = AppL10n.of(locale).toMap();
        expect(
          entries.keys.toSet(),
          equals(baselineKeys.keys.toSet()),
          reason: '${locale.upperCode} key set differs from FR baseline',
        );

        for (final MapEntry<String, String> entry in entries.entries) {
          expect(
            entry.value.trim(),
            isNotEmpty,
            reason: '${locale.upperCode}.${entry.key} must not be empty',
          );
          expect(
            entry.value.contains('TODO'),
            isFalse,
            reason: '${locale.upperCode}.${entry.key} contains placeholder',
          );
        }
      }
    });

    test('parameterized formatters return non-empty localized strings', () {
      for (final AppLocale locale in AppLocale.values) {
        final AppL10n dict = AppL10n.of(locale);
        expect(dict.presetsCountLabel(4), contains('4'));
        expect(dict.ocrConfidenceLabel(92), contains('92%'));
        expect(dict.monitoredCountLabel(18), contains('18'));
        expect(dict.monitoredSummary(18, 5), allOf(contains('18'), contains('5')));
        expect(dict.allergyCardCopiedLabel('JA'), contains('JA'));
        expect(dict.pantryAlertSummary(1), contains('1'));
        expect(dict.pantryAlertSummary(2), contains('2'));
        for (int weekday = 1; weekday <= 7; weekday++) {
          expect(dict.weekdayInitial(weekday).trim(), isNotEmpty);
        }
        expect(dict.recallKindBadge(true).trim(), isNotEmpty);
        expect(dict.recallKindBadge(false).trim(), isNotEmpty);
        expect(dict.recallLotLabel('26-409'), contains('26-409'));
        expect(dict.recallDismissedToast('Biscuit'), contains('Biscuit'));
        expect(dict.weeklyScansTotalLabel(5), contains('5'));
        expect(dict.eNumberSectionEyebrow.trim(), isNotEmpty);
        expect(dict.eNumberTapHint.trim(), isNotEmpty);
        expect(dict.eNumberFunctionLabel.trim(), isNotEmpty);
        expect(dict.eNumberDietaryLabel.trim(), isNotEmpty);
        expect(dict.eNumberVeganStatus(true).trim(), isNotEmpty);
        expect(dict.eNumberVeganStatus(false).trim(), isNotEmpty);
        expect(dict.eNumberVegetarianStatus(true).trim(), isNotEmpty);
        expect(dict.eNumberVegetarianStatus(false).trim(), isNotEmpty);
        expect(dict.eNumberLinkedRulesLabel.trim(), isNotEmpty);
        expect(dict.eNumberUnknownTitle.trim(), isNotEmpty);
        expect(dict.eNumberUnknownSubtitle.trim(), isNotEmpty);
        expect(dict.eNumberCopySummaryCta.trim(), isNotEmpty);
        expect(dict.eNumberSummaryCopied('E1105'), contains('E1105'));
      }
    });

    test('translated copy differs meaningfully across languages', () {
      expect(
        <String>{
          AppL10n.fr.scannerHeadline,
          AppL10n.en.scannerHeadline,
          AppL10n.es.scannerHeadline,
          AppL10n.de.scannerHeadline,
        }.length,
        4,
      );
      expect(
        <String>{
          AppL10n.fr.verdictDangerTitle,
          AppL10n.en.verdictDangerTitle,
          AppL10n.es.verdictDangerTitle,
          AppL10n.de.verdictDangerTitle,
        }.length,
        4,
      );
    });
  });
}
