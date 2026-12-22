import 'package:flutter/material.dart';

import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import '../services/safety_engine.dart';
import '../theme/labeliq_theme.dart';

enum _HistoryFilter { all, danger, caution, safe }

/// Family multi-profile simultaneous protection manager, restaurant allergy
/// card launcher, and filterable scan history.
class FamilyScreen extends StatefulWidget {
  const FamilyScreen({
    super.key,
    required this.profiles,
    required this.history,
    required this.isEn,
    required this.onToggleProfile,
    required this.onAddProfile,
    required this.onOpenAllergyCard,
    required this.onSelectScan,
  });

  final List<HealthProfile> profiles;
  final List<ScanResult> history;
  final bool isEn;
  final ValueChanged<String> onToggleProfile;
  final ValueChanged<HealthProfile> onAddProfile;
  final VoidCallback onOpenAllergyCard;
  final ValueChanged<ScanResult> onSelectScan;

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  List<ScanResult> _filteredHistory() {
    switch (_filter) {
      case _HistoryFilter.all:
        return widget.history;
      case _HistoryFilter.danger:
        return widget.history
            .where((ScanResult r) => r.overallVerdict == VerdictLevel.danger)
            .toList(growable: false);
      case _HistoryFilter.caution:
        return widget.history
            .where(
              (ScanResult r) =>
                  r.overallVerdict == VerdictLevel.caution ||
                  r.overallVerdict == VerdictLevel.unverified,
            )
            .toList(growable: false);
      case _HistoryFilter.safe:
        return widget.history
            .where((ScanResult r) => r.overallVerdict == VerdictLevel.safe)
            .toList(growable: false);
    }
  }

  Future<void> _showAddMemberDialog(BuildContext context) async {
    final bool isEn = widget.isEn;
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
                isEn ? 'Add Family Member' : 'Ajouter un Membre',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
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
                          labelText: isEn ? 'Name' : 'Prénom',
                          hintText: isEn ? 'e.g. Maya' : 'ex. Maya',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: relationCtrl,
                        decoration: InputDecoration(
                          labelText: isEn ? 'Role / Relation' : 'Lien',
                          hintText: isEn ? 'e.g. Daughter · 4 yrs' : 'ex. Fille · 4 ans',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isEn ? 'Allergens' : 'Allergènes',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: LabelIqColors.mutedInk,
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
                        isEn ? 'Conditions' : 'Conditions',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: LabelIqColors.mutedInk,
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
                          isEn ? 'Strict Trace Mode' : 'Traces strictes',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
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
                  child: Text(isEn ? 'Cancel' : 'Annuler'),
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
                            ? (isEn ? 'Family Member' : 'Membre Famille')
                            : relationCtrl.text.trim(),
                        active: true,
                        allergens: selectedAllergens.toList(growable: false),
                        strictTraces: strictTraces,
                        conditions: selectedConditions.toList(growable: false),
                      ),
                    );
                  },
                  child: Text(isEn ? 'Add' : 'Ajouter'),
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
      widget.onAddProfile(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEn = widget.isEn;
    final int monitored =
        LabelIqSafetyEngine.countMonitoredSubstances(widget.profiles);
    final List<ScanResult> filtered = _filteredHistory();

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
                    isEn ? 'Family Shield' : 'Bouclier Famille',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: LabelIqColors.forest,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isEn
                        ? '$monitored monitored substances evaluated simultaneously.'
                        : '$monitored substances surveillées simultanément.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: LabelIqColors.mutedInk,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _showAddMemberDialog(context),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: Text(isEn ? 'Add' : 'Ajouter'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...widget.profiles.map((HealthProfile p) => _buildProfileCard(p, isEn)),
        const SizedBox(height: 8),
        _buildAllergyCardBanner(isEn),
        const SizedBox(height: 22),
        Text(
          isEn ? 'SCAN HISTORY' : 'HISTORIQUE DES SCANS',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: LabelIqColors.subtleInk,
          ),
        ),
        const SizedBox(height: 10),
        _buildFilterChips(isEn),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: LabelIqColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LabelIqColors.border),
            ),
            child: Text(
              isEn
                  ? 'No scans match this filter yet.'
                  : 'Aucun scan ne correspond à ce filtre.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: LabelIqColors.mutedInk),
            ),
          )
        else
          ...filtered.map((ScanResult scan) => _buildHistoryTile(scan, isEn)),
      ],
    );
  }

  Widget _buildProfileCard(HealthProfile profile, bool isEn) {
    final List<String> tags = <String>[
      ...profile.allergens.map((String id) => ruleDefinitionById[id]?.label ?? id),
      ...profile.conditions.map((String id) => ruleDefinitionById[id]?.label ?? id),
      ...profile.skinSensitivities
          .map((String id) => ruleDefinitionById[id]?.label ?? id),
      ...profile.medications
          .map((String id) => ruleDefinitionById[id]?.label ?? id),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: profile.active ? LabelIqColors.surface : LabelIqColors.linen,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: profile.active ? LabelIqColors.botanical : LabelIqColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 18,
                backgroundColor: profile.active
                    ? LabelIqColors.botanical
                    : LabelIqColors.strongBorder,
                child: Text(
                  profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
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
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: LabelIqColors.forest,
                      ),
                    ),
                    Text(
                      profile.relation,
                      style: const TextStyle(
                        fontSize: 12,
                        color: LabelIqColors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: profile.active,
                onChanged: (_) => widget.onToggleProfile(profile.id),
              ),
            ],
          ),
          if (tags.isNotEmpty || profile.strictTraces) ...<Widget>[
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
                      color: LabelIqColors.linen,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: LabelIqColors.border),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: LabelIqColors.forest,
                      ),
                    ),
                  ),
                ),
                if (profile.strictTraces)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: LabelIqColors.dangerBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: LabelIqColors.dangerBorder),
                    ),
                    child: Text(
                      isEn ? 'Strict Traces' : 'Traces Strictes',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: LabelIqColors.dangerInk,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAllergyCardBanner(bool isEn) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LabelIqColors.forest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.translate_rounded, color: LabelIqColors.safeBg, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isEn ? 'Restaurant Allergy Card' : 'Carte Allergies Restaurant',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEn
                      ? 'Show waiters in FR, EN, JA, ES, DE.'
                      : 'À montrer au serveur en FR, EN, JA, ES, DE.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFC1D0C8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: widget.onOpenAllergyCard,
            style: FilledButton.styleFrom(
              backgroundColor: LabelIqColors.safeBg,
              foregroundColor: LabelIqColors.forest,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: Text(isEn ? 'Open' : 'Ouvrir'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(bool isEn) {
    final List<(_HistoryFilter, String)> items = <(_HistoryFilter, String)>[
      (_HistoryFilter.all, isEn ? 'All' : 'Tous'),
      (_HistoryFilter.danger, 'Danger'),
      (_HistoryFilter.caution, isEn ? 'Caution' : 'Prudence'),
      (_HistoryFilter.safe, isEn ? 'Safe' : 'Sûr'),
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
          selectedColor: LabelIqColors.botanical,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : LabelIqColors.forest,
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _buildHistoryTile(ScanResult scan, bool isEn) {
    final Color bg;
    final Color ink;
    final String tag;
    switch (scan.overallVerdict) {
      case VerdictLevel.safe:
        bg = LabelIqColors.safeBg;
        ink = LabelIqColors.safeInk;
        tag = isEn ? 'SAFE' : 'SÛR';
      case VerdictLevel.caution:
        bg = LabelIqColors.amberBg;
        ink = LabelIqColors.amberInk;
        tag = isEn ? 'CAUTION' : 'PRUDENCE';
      case VerdictLevel.danger:
        bg = LabelIqColors.dangerBg;
        ink = LabelIqColors.dangerInk;
        tag = 'DANGER';
      case VerdictLevel.unverified:
        bg = LabelIqColors.amberBg;
        ink = LabelIqColors.amberInk;
        tag = isEn ? 'CHECK' : 'INCERTAIN';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => widget.onSelectScan(scan),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: LabelIqColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: LabelIqColors.border),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      scan.productName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: LabelIqColors.forest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${scan.brand} · ${scan.detectedLang}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: LabelIqColors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 10,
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
