import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../models/labeliq_models.dart';

/// Opens the per-member **Custom Blacklist Rules** modal bottom sheet editor.
Future<void> showCustomBlacklistSheet(
  BuildContext context,
  HealthProfile profile,
) {
  final LabelIqPalette liq = context.liq;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: liq.canvas,
    builder: (BuildContext sheetContext) {
      final double bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.50,
          maxChildSize: 0.94,
          expand: false,
          builder: (BuildContext ctx, ScrollController scrollController) {
            return CustomBlacklistSheet(
              profileId: profile.id,
              fallbackProfile: profile,
              scrollController: scrollController,
            );
          },
        ),
      );
    },
  );
}

/// Interactive editor for managing per-member [CustomRule] ingredient and
/// additive blacklist entries.
///
/// Enforces `LabelIqPalette` WCAG contrast tokens, `>= 48dp` touch targets,
/// colorblind-safe double encoding (`Danger` vs `Caution`), `tabularFigures`,
/// `MediaQuery.disableAnimationsOf` choreography, and tactile `HapticFeedback`.
class CustomBlacklistSheet extends StatefulWidget {
  const CustomBlacklistSheet({
    super.key,
    required this.profileId,
    this.fallbackProfile,
    this.scrollController,
  });

  final String profileId;
  final HealthProfile? fallbackProfile;
  final ScrollController? scrollController;

  @override
  State<CustomBlacklistSheet> createState() => _CustomBlacklistSheetState();
}

class _CustomBlacklistSheetState extends State<CustomBlacklistSheet> {
  final TextEditingController _keywordCtrl = TextEditingController();
  CustomRuleSeverity _severity = CustomRuleSeverity.danger;

  @override
  void dispose() {
    _keywordCtrl.dispose();
    super.dispose();
  }

  HealthProfile? _resolveProfile(LabelIqController? ctrl) {
    if (ctrl != null) {
      for (final HealthProfile p in ctrl.profiles) {
        if (p.id == widget.profileId) {
          return p;
        }
      }
    }
    return widget.fallbackProfile;
  }

  void _submitRule(
    BuildContext context,
    LabelIqController? ctrlRead,
    HealthProfile profile,
  ) {
    final String keyword = _keywordCtrl.text.trim();
    if (keyword.isEmpty || ctrlRead == null) {
      return;
    }

    final String normalized = keyword.toLowerCase();
    final bool duplicate = profile.customRules.any(
      (CustomRule r) => r.keyword.trim().toLowerCase() == normalized,
    );
    if (duplicate) {
      unawaited(HapticFeedback.selectionClick());
      return;
    }

    final CustomRule rule = CustomRule(
      id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
      keyword: keyword,
      severity: _severity,
      enabled: true,
    );

    final bool added = ctrlRead.addCustomRule(profile.id, rule);
    if (added) {
      unawaited(HapticFeedback.mediumImpact());
      _keywordCtrl.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final LabelIqController? ctrl = LabelIqScope.maybeOf(context);
    final LabelIqController? ctrlRead =
        ctrl == null ? null : LabelIqScope.read(context);
    final AppL10n l10n = ctrl?.l10n ?? AppL10n.fr;
    final LabelIqPalette liq = context.liq;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);

    final HealthProfile? profile = _resolveProfile(ctrl);
    if (profile == null) {
      return const SizedBox.shrink();
    }

    final List<CustomRule> rules = profile.customRules;
    final int enabledCount =
        rules.where((CustomRule rule) => rule.enabled).length;

    return Column(
      children: <Widget>[
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: liq.strongBorder,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: liq.surfaceAlt,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: liq.border),
                    ),
                    child: Icon(
                      Icons.block_rounded,
                      size: 20,
                      color: liq.brandPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${profile.name} · ${l10n.customBlacklistTitle}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: liq.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.customBlacklistSubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.38,
                            color: liq.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.cancelCta,
                    onPressed: () {
                      unawaited(HapticFeedback.selectionClick());
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close_rounded),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: liq.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: liq.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextField(
                      controller: _keywordCtrl,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submitRule(context, ctrlRead, profile),
                      decoration: InputDecoration(
                        hintText: l10n.customBlacklistHint,
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: liq.inkSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              _buildSeverityChip(
                                severity: CustomRuleSeverity.danger,
                                icon: Icons.gpp_bad_rounded,
                                label: l10n.verdictDangerTag,
                                selectedBg: liq.dangerBg,
                                selectedInk: liq.dangerInk,
                                selectedBorder: liq.dangerBorder,
                                liq: liq,
                              ),
                              _buildSeverityChip(
                                severity: CustomRuleSeverity.caution,
                                icon: Icons.warning_amber_rounded,
                                label: l10n.verdictCautionTag,
                                selectedBg: liq.amberBg,
                                selectedInk: liq.amberInk,
                                selectedBorder: liq.amberBorder,
                                liq: liq,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () =>
                              _submitRule(context, ctrlRead, profile),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(l10n.addCta),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Text(
                    l10n.customBlacklistTitle.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: liq.inkSubtle,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: liq.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: liq.border),
                    ),
                    child: Text(
                      '$enabledCount / ${rules.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: liq.inkPrimary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AnimatedSize(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 190),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: rules.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: liq.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: liq.border),
                        ),
                        child: Column(
                          children: <Widget>[
                            Icon(
                              Icons.rule_folder_outlined,
                              size: 26,
                              color: liq.inkSecondary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.customBlacklistEmpty,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: liq.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: rules
                            .map(
                              (CustomRule rule) => _buildRuleRow(
                                rule: rule,
                                profileId: profile.id,
                                ctrlRead: ctrlRead,
                                l10n: l10n,
                                liq: liq,
                              ),
                            )
                            .toList(growable: false),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSeverityChip({
    required CustomRuleSeverity severity,
    required IconData icon,
    required String label,
    required Color selectedBg,
    required Color selectedInk,
    required Color selectedBorder,
    required LabelIqPalette liq,
  }) {
    final bool selected = _severity == severity;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? selectedInk : liq.inkSecondary,
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        unawaited(HapticFeedback.selectionClick());
        setState(() => _severity = severity);
      },
      selectedColor: selectedBg,
      backgroundColor: liq.surfaceAlt,
      side: BorderSide(color: selected ? selectedBorder : liq.border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? selectedInk : liq.inkPrimary,
      ),
    );
  }

  Widget _buildRuleRow({
    required CustomRule rule,
    required String profileId,
    required LabelIqController? ctrlRead,
    required AppL10n l10n,
    required LabelIqPalette liq,
  }) {
    final bool isDanger = rule.severity.isDanger;
    final Color badgeBg = isDanger ? liq.dangerBg : liq.amberBg;
    final Color badgeInk = isDanger ? liq.dangerInk : liq.amberInk;
    final Color badgeBorder = isDanger ? liq.dangerBorder : liq.amberBorder;
    final IconData badgeIcon =
        isDanger ? Icons.gpp_bad_rounded : Icons.warning_amber_rounded;
    final String severityLabel =
        isDanger ? l10n.verdictDangerTag : l10n.verdictCautionTag;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: rule.enabled ? liq.surface : liq.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: rule.enabled ? badgeBorder : liq.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: badgeBorder),
            ),
            child: Icon(badgeIcon, size: 17, color: badgeInk),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  rule.keyword,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: rule.enabled ? liq.inkPrimary : liq.inkSecondary,
                    decoration: rule.enabled
                        ? TextDecoration.none
                        : TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  severityLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: badgeInk,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: rule.enabled,
            onChanged: ctrlRead == null
                ? null
                : (_) {
                    unawaited(HapticFeedback.selectionClick());
                    ctrlRead.toggleCustomRule(profileId, rule.id);
                  },
          ),
          IconButton(
            tooltip: l10n.pantryRemoveCta,
            onPressed: ctrlRead == null
                ? null
                : () {
                    unawaited(HapticFeedback.selectionClick());
                    ctrlRead.removeCustomRule(profileId, rule.id);
                  },
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: liq.inkSecondary,
            ),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ],
      ),
    );
  }
}
