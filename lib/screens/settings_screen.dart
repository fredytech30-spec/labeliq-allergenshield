import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../models/labeliq_models.dart';
import 'verdict_sheet.dart';

/// Validated JSON backup result returned by [parseBackupPayload].
class ParsedBackupSnapshot {
  const ParsedBackupSnapshot({
    required this.profiles,
    this.locale,
    this.themeMode,
    this.offlineMode,
  });

  final List<HealthProfile> profiles;
  final AppLocale? locale;
  final ThemeMode? themeMode;
  final bool? offlineMode;
}

/// Validates and parses a `schemaVersion: 1` LabelIQ JSON backup payload.
///
/// Throws [FormatException] when JSON syntax, schema version, or profile
/// definitions are invalid.
ParsedBackupSnapshot parseBackupPayload(String rawJson) {
  final Object? decoded = jsonDecode(rawJson);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Backup root must be a JSON object.');
  }

  final Object? version = decoded['schemaVersion'];
  if (version != 1) {
    throw const FormatException('Unsupported backup schemaVersion.');
  }

  final Object? rawProfiles = decoded['profiles'];
  if (rawProfiles is! List<dynamic> || rawProfiles.isEmpty) {
    throw const FormatException('Backup must contain at least one profile.');
  }

  final List<HealthProfile> profiles = <HealthProfile>[];
  for (final Object? entry in rawProfiles) {
    if (entry is Map<String, dynamic>) {
      profiles.add(HealthProfile.fromJson(entry));
    } else if (entry is Map) {
      profiles.add(HealthProfile.fromJson(Map<String, dynamic>.from(entry)));
    } else {
      throw const FormatException('Invalid profile entry in backup.');
    }
  }

  final Object? rawLocale = decoded['locale'];
  final AppLocale? locale =
      rawLocale is String ? AppLocale.fromCode(rawLocale) : null;

  final Object? rawTheme = decoded['themeMode'];
  ThemeMode? themeMode;
  if (rawTheme == 'dark') {
    themeMode = ThemeMode.dark;
  } else if (rawTheme == 'light') {
    themeMode = ThemeMode.light;
  }

  final Object? rawOffline = decoded['offlineMode'];
  final bool? offlineMode = rawOffline is bool ? rawOffline : null;

  return ParsedBackupSnapshot(
    profiles: List<HealthProfile>.unmodifiable(profiles),
    locale: locale,
    themeMode: themeMode,
    offlineMode: offlineMode,
  );
}

/// Settings & Pro tab featuring live 4-language (`FR/EN/ES/DE`) selector,
/// Obsidian Dark / Porcelain Light switch, offline engine toggle, Allergy Card
/// shortcut, and validated JSON Export / Import backup modal.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onOpenPaywall,
  });

  final VoidCallback onOpenPaywall;

  @override
  Widget build(BuildContext context) {
    final LabelIqController ctrl = context.labelIq;
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrl.l10n;
    final LabelIqPalette liq = context.liq;
    final bool isDark = liq.brightness == Brightness.dark;

    final Color heroBg = isDark ? liq.surfaceAlt : liq.inkPrimary;
    final Color heroTitle = isDark ? liq.inkPrimary : liq.canvas;
    final Color heroSubtitle = isDark ? liq.inkSecondary : liq.safeBg;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: <Widget>[
        Text(
          l10n.settingsTitle,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: liq.inkPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: heroBg,
            borderRadius: BorderRadius.circular(18),
            border: isDark ? Border.all(color: liq.border) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                ctrl.trialActivated
                    ? l10n.proCardActiveTitle
                    : l10n.proCardUnlockTitle,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: heroTitle,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.proCardSubtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: heroSubtitle,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  unawaited(HapticFeedback.selectionClick());
                  onOpenPaywall();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: isDark ? liq.brandPrimary : liq.safeBg,
                  foregroundColor: isDark ? liq.onBrandPrimary : liq.inkPrimary,
                ),
                child: Text(l10n.viewTrialCta),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _settingsCard(
          liq: liq,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.language_rounded,
                        color: liq.brandPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.languageLabel,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: liq.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${ctrl.locale.nativeName} · ${l10n.languageSubtitle}',
                              style: TextStyle(
                                fontSize: 12,
                                color: liq.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppLocale.values.map((AppLocale item) {
                      final bool selected = ctrl.locale == item;
                      return ChoiceChip(
                        label: Text('${item.upperCode} · ${item.nativeName}'),
                        selected: selected,
                        onSelected: (_) {
                          unawaited(HapticFeedback.selectionClick());
                          ctrlRead.setLocale(item);
                        },
                        selectedColor: liq.brandPrimary,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? liq.onBrandPrimary : liq.inkPrimary,
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ],
              ),
            ),
            const Divider(),
            SwitchListTile(
              title: Text(
                l10n.darkModeLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: liq.inkPrimary,
                ),
              ),
              subtitle: Text(
                l10n.darkModeSubtitle,
                style: TextStyle(fontSize: 12, color: liq.inkSecondary),
              ),
              value: ctrl.isDarkMode,
              onChanged: (bool dark) {
                unawaited(HapticFeedback.selectionClick());
                ctrlRead.setThemeMode(dark ? ThemeMode.dark : ThemeMode.light);
              },
            ),
            const Divider(),
            SwitchListTile(
              title: Text(
                l10n.offlineModeLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: liq.inkPrimary,
                ),
              ),
              subtitle: Text(
                l10n.offlineModeSubtitle,
                style: TextStyle(fontSize: 12, color: liq.inkSecondary),
              ),
              value: ctrl.offlineMode,
              onChanged: (bool enabled) {
                unawaited(HapticFeedback.selectionClick());
                ctrlRead.setOfflineMode(enabled);
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        _settingsCard(
          liq: liq,
          children: <Widget>[
            ListTile(
              minTileHeight: 56,
              leading: Icon(
                Icons.file_upload_outlined,
                color: liq.brandPrimary,
              ),
              title: Text(
                l10n.backupExportTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: liq.inkPrimary,
                ),
              ),
              subtitle: Text(
                l10n.backupExportSubtitle,
                style: TextStyle(fontSize: 12, color: liq.inkSecondary),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: liq.inkSubtle),
              onTap: () => _showExportBackupDialog(context),
            ),
            const Divider(),
            ListTile(
              minTileHeight: 56,
              leading: Icon(
                Icons.file_download_outlined,
                color: liq.brandPrimary,
              ),
              title: Text(
                l10n.backupImportTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: liq.inkPrimary,
                ),
              ),
              subtitle: Text(
                l10n.backupImportSubtitle,
                style: TextStyle(fontSize: 12, color: liq.inkSecondary),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: liq.inkSubtle),
              onTap: () => _showImportBackupDialog(context),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _settingsCard(
          liq: liq,
          children: <Widget>[
            ListTile(
              minTileHeight: 56,
              leading: Icon(
                Icons.translate_rounded,
                color: liq.brandPrimary,
              ),
              title: Text(
                l10n.allergyCardBannerTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: liq.inkPrimary,
                ),
              ),
              subtitle: Text(
                l10n.allergyCardSubtitle,
                style: TextStyle(fontSize: 12, color: liq.inkSecondary),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: liq.inkSubtle),
              onTap: () => showAllergyCardDialog(context, ctrlRead.profiles),
            ),
            const Divider(),
            ListTile(
              minTileHeight: 56,
              leading: Icon(
                Icons.restart_alt_rounded,
                color: liq.brandPrimary,
              ),
              title: Text(
                l10n.rerunOnboardingTitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: liq.inkPrimary,
                ),
              ),
              subtitle: Text(
                l10n.monitoredSummary(
                  ctrl.monitoredSubstancesCount,
                  ctrl.activeRulesCount,
                ),
                style: TextStyle(
                  fontSize: 12,
                  color: liq.inkSecondary,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: liq.inkSubtle),
              onTap: ctrlRead.reopenOnboarding,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showExportBackupDialog(BuildContext context) async {
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrlRead.l10n;
    final LabelIqPalette liq = context.liq;
    final String jsonPayload = const JsonEncoder.withIndent('  ').convert(
      ctrlRead.toBackupJson(),
    );

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            l10n.backupExportTitle,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: liq.inkPrimary,
            ),
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.backupExportSubtitle,
                  style: TextStyle(fontSize: 12, color: liq.inkSecondary),
                ),
                const SizedBox(height: 12),
                Container(
                  constraints: const BoxConstraints(maxHeight: 240),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: liq.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: liq.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      jsonPayload,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: liq.inkPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancelCta),
            ),
            FilledButton.icon(
              onPressed: () async {
                unawaited(HapticFeedback.mediumImpact());
                await Clipboard.setData(ClipboardData(text: jsonPayload));
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(l10n.backupExportTitle),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: Text(l10n.backupExportTitle),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showImportBackupDialog(BuildContext context) async {
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrlRead.l10n;
    final LabelIqPalette liq = context.liq;
    final TextEditingController textCtrl = TextEditingController();
    String? errorMessage;

    final ParsedBackupSnapshot? parsed = await showDialog<ParsedBackupSnapshot>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            return AlertDialog(
              title: Text(
                l10n.backupImportTitle,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: liq.inkPrimary,
                ),
              ),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.backupImportSubtitle,
                      style: TextStyle(fontSize: 12, color: liq.inkSecondary),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textCtrl,
                      minLines: 5,
                      maxLines: 8,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: liq.inkPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: '{"schemaVersion": 1, "profiles": [...]}',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (errorMessage != null) ...<Widget>[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: liq.dangerBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: liq.dangerBorder),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.error_outline_rounded,
                              size: 16,
                              color: liq.dangerInk,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: liq.dangerInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.cancelCta),
                ),
                FilledButton(
                  onPressed: () {
                    try {
                      final ParsedBackupSnapshot snapshot =
                          parseBackupPayload(textCtrl.text.trim());
                      Navigator.of(dialogContext).pop(snapshot);
                    } on FormatException {
                      unawaited(HapticFeedback.heavyImpact());
                      setModalState(() {
                        errorMessage = l10n.backupInvalidJsonError;
                      });
                    }
                  },
                  child: Text(l10n.saveCta),
                ),
              ],
            );
          },
        );
      },
    );

    textCtrl.dispose();

    if (parsed != null && context.mounted) {
      unawaited(HapticFeedback.mediumImpact());
      ctrlRead.replaceProfiles(parsed.profiles, refreshSampleHistory: true);
      if (parsed.locale != null) {
        ctrlRead.setLocale(parsed.locale!);
      }
      if (parsed.themeMode != null) {
        ctrlRead.setThemeMode(parsed.themeMode!);
      }
      if (parsed.offlineMode != null) {
        ctrlRead.setOfflineMode(parsed.offlineMode!);
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.backupImportTitle),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Widget _settingsCard({
    required LabelIqPalette liq,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: liq.border),
      ),
      child: Column(children: children),
    );
  }
}
