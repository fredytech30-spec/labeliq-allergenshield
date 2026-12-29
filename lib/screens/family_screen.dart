import 'package:flutter/material.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import '../widgets/custom_blacklist_sheet.dart';
import '../widgets/weekly_serenity_card.dart';
import 'verdict_sheet.dart';

enum _HistoryFilter { all, danger, caution, safe }

/// Family multi-profile simultaneous protection manager, restaurant allergy
/// card launcher, and filterable scan history.
///
/// Consumes [LabelIqScope] and [LabelIqPalette] directly without prop-drilling.
class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  List<ScanResult> _filteredHistory(List<ScanResult> history) {
    switch (_filter) {
      case _HistoryFilter.all:
        return history;
      case _HistoryFilter.danger:
        return history
            .where((ScanResult r) => r.overallVerdict == VerdictLevel.danger)
            .toList(growable: false);
      case _HistoryFilter.caution:
        return history
            .where(
              (ScanResult r) =>
                  r.overallVerdict == VerdictLevel.caution ||
                  r.overallVerdict == VerdictLevel.unverified,
            )
            .toList(growable: false);
      case _HistoryFilter.safe:
        return history
            .where((ScanResult r) => r.overallVerdict == VerdictLevel.safe)
            .toList(growable: false);
    }
  }

  Future<void> _showAddMemberDialog(BuildContext context) async {
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrlRead.l10n;
    final LabelIqPalette liq = context.liq;

    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController relationCtrl = TextEditingController();
    final Set<String> selectedAllergens = <String>{};
    final Set<String> selectedConditions = <String>{};
    bool strictTraces = true;

    final HealthProfile? created = await showDialog<HealthProfile>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            return AlertDialog(
              title: Text(
                l10n.addMemberTitle,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: liq.inkPrimary,
                ),
              ),
              content: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      TextField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.memberNameLabel,
                          hintText: l10n.memberNameHint,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: relationCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.memberRelationLabel,
                          hintText: l10n.memberRelationHint,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.allergensLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: liq.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: allergenOptions.map((RuleDefinition rule) {
                          final bool picked =
                              selectedAllergens.contains(rule.id);
                          return FilterChip(
                            label: Text(rule.label),
                            selected: picked,
                            onSelected: (bool v) {
                              setModalState(() {
                                if (v) {
                                  selectedAllergens.add(rule.id);
                                } else {
                                  selectedAllergens.remove(rule.id);
                                }
                              });
                            },
                          );
                        }).toList(growable: false),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.conditionsLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: liq.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: conditionOptions.map((RuleDefinition rule) {
                          final bool picked =
                              selectedConditions.contains(rule.id);
                          return FilterChip(
                            label: Text(rule.label),
                            selected: picked,
                            onSelected: (bool v) {
                              setModalState(() {
                                if (v) {
                                  selectedConditions.add(rule.id);
                                } else {
                                  selectedConditions.remove(rule.id);
                                }
                              });
                            },
                          );
                        }).toList(growable: false),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.strictTraceModeLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: liq.inkPrimary,
                          ),
                        ),
                        value: strictTraces,
                        onChanged: (bool v) =>
                            setModalState(() => strictTraces = v),
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.cancelCta),
                ),
                FilledButton(
                  onPressed: () {
                    final String name = nameCtrl.text.trim();
                    if (name.isEmpty) {
                      return;
                    }
                    Navigator.of(dialogContext).pop(
                      HealthProfile(
                        id: 'profile_${DateTime.now().microsecondsSinceEpoch}',
                        name: name,
                        relation: relationCtrl.text.trim().isEmpty
                            ? l10n.defaultMemberRelation
                            : relationCtrl.text.trim(),
                        active: true,
                        allergens: selectedAllergens.toList(growable: false),
                        strictTraces: strictTraces,
                        conditions: selectedConditions.toList(growable: false),
                      ),
                    );
                  },
                  child: Text(l10n.saveCta),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    relationCtrl.dispose();

    if (created != null) {
      ctrlRead.addProfile(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final LabelIqController ctrl = context.labelIq;
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrl.l10n;
    final LabelIqPalette liq = context.liq;

    final int monitored = ctrl.monitoredSubstancesCount;
    final List<ScanResult> filtered = _filteredHistory(ctrl.history);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.familyTitle,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: liq.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.monitoredCountLabel(monitored),
                    style: TextStyle(
                      fontSize: 13,
                      color: liq.inkSecondary,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _showAddMemberDialog(context),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: Text(l10n.addCta),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...ctrl.profiles.map(
          (HealthProfile p) => _buildProfileCard(context, p, ctrlRead, l10n, liq),
        ),
        const SizedBox(height: 8),
        _buildAllergyCardBanner(context, ctrlRead, l10n, liq),
        const SizedBox(height: 16),
        WeeklySerenityCard(history: ctrl.history),
        const SizedBox(height: 22),
        Text(
          l10n.scanHistoryEyebrow,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: liq.inkSubtle,
          ),
        ),
        const SizedBox(height: 10),
        _buildFilterChips(l10n, liq),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: liq.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: liq.border),
            ),
            child: Text(
              l10n.emptyHistoryFiltered,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: liq.inkSecondary),
            ),
          )
        else
          ...filtered.map(
            (ScanResult scan) => _buildHistoryTile(context, scan, l10n, liq),
          ),
      ],
    );
  }

  Widget _buildProfileCard(
    BuildContext context,
    HealthProfile profile,
    LabelIqController ctrlRead,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    final List<String> tags = <String>[
      ...profile.allergens.map((String id) => ruleDefinitionById[id]?.label ?? id),
      ...profile.conditions
          .map((String id) => ruleDefinitionById[id]?.label ?? id),
      ...profile.skinSensitivities
          .map((String id) => ruleDefinitionById[id]?.label ?? id),
      ...profile.medications
          .map((String id) => ruleDefinitionById[id]?.label ?? id),
    ];
    final List<CustomRule> enabledCustomRules = profile.customRules
        .where((CustomRule rule) => rule.enabled)
        .toList(growable: false);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: profile.active ? liq.surface : liq.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: profile.active ? liq.brandPrimary : liq.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 18,
                backgroundColor:
                    profile.active ? liq.brandPrimary : liq.strongBorder,
                child: Text(
                  profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color:
                        profile.active ? liq.onBrandPrimary : liq.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      profile.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: liq.inkPrimary,
                      ),
                    ),
                    Text(
                      profile.relation,
                      style: TextStyle(
                        fontSize: 12,
                        color: liq.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: profile.active,
                onChanged: (_) => ctrlRead.toggleProfileActive(profile.id),
              ),
            ],
          ),
          if (tags.isNotEmpty ||
              profile.strictTraces ||
              enabledCustomRules.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                ...tags.map(
                  (String tag) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: liq.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: liq.border),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: liq.inkPrimary,
                      ),
                    ),
                  ),
                ),
                ...enabledCustomRules.map((CustomRule rule) {
                  final bool isDanger = rule.severity.isDanger;
                  final Color ruleBg = isDanger ? liq.dangerBg : liq.amberBg;
                  final Color ruleBorder =
                      isDanger ? liq.dangerBorder : liq.amberBorder;
                  final Color ruleInk = isDanger ? liq.dangerInk : liq.amberInk;
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: ruleBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ruleBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          isDanger
                              ? Icons.gpp_bad_rounded
                              : Icons.warning_amber_rounded,
                          size: 13,
                          color: ruleInk,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rule.keyword,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ruleInk,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (profile.strictTraces)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: liq.dangerBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: liq.dangerBorder),
                    ),
                    child: Text(
                      l10n.strictTracesBadge,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: liq.dangerInk,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: ValueKey<String>('blacklist_btn_${profile.id}'),
              onPressed: () => showCustomBlacklistSheet(context, profile.id),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                side: BorderSide(color: liq.border),
                foregroundColor: liq.inkPrimary,
              ),
              icon: Icon(
                Icons.playlist_remove_rounded,
                size: 16,
                color: liq.brandPrimary,
              ),
              label: Text(
                enabledCustomRules.isEmpty
                    ? l10n.customBlacklistTitle
                    : '${l10n.customBlacklistTitle} (${enabledCustomRules.length})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllergyCardBanner(
    BuildContext context,
    LabelIqController ctrlRead,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    final bool isDark = liq.brightness == Brightness.dark;
    final Color bannerBg = isDark ? liq.surfaceAlt : liq.inkPrimary;
    final Color bannerTitle = isDark ? liq.inkPrimary : liq.canvas;
    final Color bannerSub = isDark ? liq.inkSecondary : liq.safeBg;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bannerBg,
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: liq.border) : null,
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.translate_rounded, color: bannerSub, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.allergyCardBannerTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: bannerTitle,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.allergyCardBannerSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: bannerSub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () =>
                showAllergyCardDialog(context, ctrlRead.profiles),
            style: FilledButton.styleFrom(
              backgroundColor: isDark ? liq.brandPrimary : liq.safeBg,
              foregroundColor: isDark ? liq.onBrandPrimary : liq.inkPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: Text(l10n.openCta),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(AppL10n l10n, LabelIqPalette liq) {
    final List<(_HistoryFilter, String)> items = <(_HistoryFilter, String)>[
      (_HistoryFilter.all, l10n.filterAll),
      (_HistoryFilter.danger, l10n.filterDanger),
      (_HistoryFilter.caution, l10n.filterCaution),
      (_HistoryFilter.safe, l10n.filterSafe),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map(((_HistoryFilter, String) item) {
        final bool selected = _filter == item.$1;
        return ChoiceChip(
          label: Text(item.$2),
          selected: selected,
          onSelected: (_) => setState(() => _filter = item.$1),
          selectedColor: liq.brandPrimary,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? liq.onBrandPrimary : liq.inkPrimary,
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _buildHistoryTile(
    BuildContext context,
    ScanResult scan,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    final Color bg;
    final Color ink;
    final String tag;
    switch (scan.overallVerdict) {
      case VerdictLevel.safe:
        bg = liq.safeBg;
        ink = liq.safeInk;
        tag = l10n.verdictSafeTag;
      case VerdictLevel.caution:
        bg = liq.amberBg;
        ink = liq.amberInk;
        tag = l10n.verdictCautionTag;
      case VerdictLevel.danger:
        bg = liq.dangerBg;
        ink = liq.dangerInk;
        tag = l10n.verdictDangerTag;
      case VerdictLevel.unverified:
        bg = liq.amberBg;
        ink = liq.amberInk;
        tag = l10n.verdictUnverifiedTag;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => showVerdictSheet(context, scan),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: liq.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: liq.border),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      scan.productName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: liq.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${scan.brand} · ${scan.detectedLang}',
                      style: TextStyle(
                        fontSize: 12,
                        color: liq.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tag.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
