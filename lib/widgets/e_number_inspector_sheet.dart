import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import '../services/e_number_catalog.dart';

/// Opens the interactive **E-Number Quick Lookup** modal bottom sheet for
/// [code], optionally displaying [relatedCodes] extracted from the same scan
/// for one-tap switching between detected additives.
Future<void> showENumberInspectorSheet(
  BuildContext context, {
  required String code,
  List<String> relatedCodes = const <String>[],
  bool? isEn,
}) {
  final LabelIqPalette liq = context.liq;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: liq.canvas,
    builder: (BuildContext sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.68,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (BuildContext ctx, ScrollController scrollController) {
          return ENumberInspectorSheet(
            initialCode: code,
            relatedCodes: relatedCodes,
            scrollController: scrollController,
            isEn: isEn,
          );
        },
      );
    },
  );
}

/// Interactive tappable chip representing an extracted `E\d{3,4}` additive.
///
/// Enforces `>= 48x48dp` minimum touch targets, `tabularFigures` code rendering,
/// double-encoded severity iconography, and `LabelIqPalette` WCAG contrast.
class ENumberChip extends StatelessWidget {
  const ENumberChip({
    super.key,
    required this.code,
    required this.l10n,
    required this.onTap,
  });

  final String code;
  final AppL10n l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final LabelIqPalette liq = context.liq;
    final String normalized =
        ENumberCatalog.normalizeCode(code) ?? code.trim().toUpperCase();
    final ENumberEntry? entry = ENumberCatalog.lookup(normalized);
    final _RiskVisual visual = _riskVisualFor(
      entry?.defaultRiskLevel ?? VerdictLevel.unverified,
      l10n,
      liq,
    );

    return Semantics(
      button: true,
      label: entry == null
          ? '${l10n.eNumberLookupTitle}: $normalized'
          : '${l10n.eNumberLookupTitle}: $normalized, ${entry.nameFor(l10n.locale)}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey<String>('e_number_chip_$normalized'),
          onTap: () {
            unawaited(HapticFeedback.selectionClick());
            onTap();
          },
          borderRadius: BorderRadius.circular(999),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: visual.bg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: visual.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(visual.icon, size: 16, color: visual.ink),
                  const SizedBox(width: 6),
                  Text(
                    normalized,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: visual.ink,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: visual.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive **E-Number Quick Lookup** bottom sheet surfacing 4-language
/// additive name, origin, technological function, dietary compatibility,
/// allergen/intolerance risks, and linked household rules.
class ENumberInspectorSheet extends StatefulWidget {
  const ENumberInspectorSheet({
    super.key,
    required this.initialCode,
    this.relatedCodes = const <String>[],
    this.scrollController,
    this.isEn,
  });

  final String initialCode;
  final List<String> relatedCodes;
  final ScrollController? scrollController;

  /// Optional legacy locale fallback when rendered outside [LabelIqScope].
  final bool? isEn;

  @override
  State<ENumberInspectorSheet> createState() => _ENumberInspectorSheetState();
}

class _ENumberInspectorSheetState extends State<ENumberInspectorSheet> {
  late String _activeCode;

  @override
  void initState() {
    super.initState();
    _activeCode = _canonicalize(widget.initialCode);
  }

  @override
  void didUpdateWidget(covariant ENumberInspectorSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCode != widget.initialCode) {
      _activeCode = _canonicalize(widget.initialCode);
    }
  }

  String _canonicalize(String raw) {
    return ENumberCatalog.normalizeCode(raw) ?? raw.trim().toUpperCase();
  }

  AppL10n _resolveL10n(BuildContext context) {
    final LabelIqController? scopeCtrl = LabelIqScope.maybeOf(context);
    if (scopeCtrl != null) {
      return scopeCtrl.l10n;
    }
    if (widget.isEn != null) {
      return AppL10n.fromBool(isEn: widget.isEn!);
    }
    return AppL10n.fromFlutterLocale(Localizations.localeOf(context));
  }

  List<String> _buildSwitcherCodes() {
    final List<String> codes = <String>[];
    final Set<String> seen = <String>{};
    for (final String candidate in <String>[
      _activeCode,
      ...widget.relatedCodes,
    ]) {
      final String canonical = _canonicalize(candidate);
      if (canonical.isNotEmpty && seen.add(canonical)) {
        codes.add(canonical);
      }
    }
    return codes;
  }

  @override
  Widget build(BuildContext context) {
    final LabelIqController? scopeCtrl = LabelIqScope.maybeOf(context);
    final AppL10n l10n = _resolveL10n(context);
    final LabelIqPalette liq = context.liq;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Duration transitionDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 190);

    final ENumberEntry? entry = ENumberCatalog.lookup(_activeCode);
    final List<String> switcherCodes = _buildSwitcherCodes();
    final _RiskVisual visual = _riskVisualFor(
      entry?.defaultRiskLevel ?? VerdictLevel.unverified,
      l10n,
      liq,
    );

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
              _buildHeader(context, l10n, liq),
              if (switcherCodes.length > 1) ...<Widget>[
                const SizedBox(height: 12),
                _buildCodeSwitcher(switcherCodes, l10n, liq),
              ],
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: transitionDuration,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: KeyedSubtree(
                  key: ValueKey<String>(_activeCode),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildHeroCard(
                        entry: entry,
                        visual: visual,
                        l10n: l10n,
                        liq: liq,
                      ),
                      const SizedBox(height: 14),
                      if (entry != null) ...<Widget>[
                        _buildMetadataGrid(entry, l10n, liq),
                        const SizedBox(height: 12),
                        _buildDietaryCard(entry, l10n, liq),
                        const SizedBox(height: 12),
                        _buildRiskSummaryCard(entry, visual, l10n, liq),
                        if (entry.linkedRuleIds.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 12),
                          _buildLinkedRulesCard(
                            entry: entry,
                            profiles:
                                scopeCtrl?.profiles ?? const <HealthProfile>[],
                            l10n: l10n,
                            liq: liq,
                          ),
                        ],
                      ] else
                        _buildUnknownCard(l10n, liq),
                      const SizedBox(height: 16),
                      _buildCopySummaryButton(context, entry, l10n),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    return Row(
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
            Icons.biotech_rounded,
            size: 20,
            color: liq.brandPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            l10n.eNumberLookupTitle,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
              color: liq.inkPrimary,
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.cancelCta,
          onPressed: () {
            unawaited(HapticFeedback.selectionClick());
            Navigator.of(context).pop();
          },
          icon: const Icon(Icons.close_rounded),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        ),
      ],
    );
  }

  Widget _buildCodeSwitcher(
    List<String> codes,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: codes.map((String code) {
        final bool selected = code == _activeCode;
        return ChoiceChip(
          key: ValueKey<String>('e_number_switcher_$code'),
          label: Text(
            code,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? liq.onBrandPrimary : liq.inkPrimary,
              fontFeatures: const <FontFeature>[
                FontFeature.tabularFigures(),
              ],
            ),
          ),
          selected: selected,
          selectedColor: liq.brandPrimary,
          backgroundColor: liq.surface,
          side: BorderSide(
            color: selected ? liq.brandPrimary : liq.border,
          ),
          materialTapTargetSize: MaterialTapTargetSize.padded,
          onSelected: (_) {
            if (code == _activeCode) {
              return;
            }
            unawaited(HapticFeedback.selectionClick());
            setState(() => _activeCode = code);
          },
        );
      }).toList(growable: false),
    );
  }

  Widget _buildHeroCard({
    required ENumberEntry? entry,
    required _RiskVisual visual,
    required AppL10n l10n,
    required LabelIqPalette liq,
  }) {
    final String headline = entry != null
        ? entry.nameFor(l10n.locale)
        : l10n.eNumberUnknownTitle;

    return Semantics(
      liveRegion: true,
      label: '$_activeCode: $headline. ${visual.tag}',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: visual.bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: visual.border, width: 1.2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: liq.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: visual.border),
              ),
              child: Text(
                _activeCode,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  color: visual.ink,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    headline,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: visual.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: liq.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: visual.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(visual.icon, size: 14, color: visual.ink),
                        const SizedBox(width: 5),
                        Text(
                          visual.tag,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: visual.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataGrid(
    ENumberEntry entry,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: _InfoTile(
            icon: _originIcon(entry.origin),
            label: l10n.eNumberOriginLabel,
            value: entry.origin.labelFor(l10n.locale),
            liq: liq,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _InfoTile(
            icon: Icons.science_outlined,
            label: l10n.eNumberFunctionLabel,
            value: entry.functionFor(l10n.locale),
            liq: liq,
          ),
        ),
      ],
    );
  }

  Widget _buildDietaryCard(
    ENumberEntry entry,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.eNumberDietaryLabel.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: liq.inkSubtle,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _DietaryPill(
                label: l10n.eNumberVeganStatus(entry.vegan),
                compatible: entry.vegan,
                liq: liq,
              ),
              _DietaryPill(
                label: l10n.eNumberVegetarianStatus(entry.vegetarian),
                compatible: entry.vegetarian,
                liq: liq,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRiskSummaryCard(
    ENumberEntry entry,
    _RiskVisual visual,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: visual.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(visual.icon, size: 17, color: visual.ink),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  l10n.eNumberRiskLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: liq.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.riskSummaryFor(l10n.locale),
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: liq.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedRulesCard({
    required ENumberEntry entry,
    required List<HealthProfile> profiles,
    required AppL10n l10n,
    required LabelIqPalette liq,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liq.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.eNumberLinkedRulesLabel.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: liq.inkSubtle,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: entry.linkedRuleIds.map((String ruleId) {
              final String ruleLabel =
                  ruleDefinitionById[ruleId]?.label ?? ruleId;
              final List<String> matchingMembers = profiles
                  .where(
                    (HealthProfile p) =>
                        p.active &&
                        (p.allergens.contains(ruleId) ||
                            p.conditions.contains(ruleId) ||
                            p.skinSensitivities.contains(ruleId) ||
                            p.medications.contains(ruleId)),
                  )
                  .map((HealthProfile p) => p.name)
                  .toList(growable: false);
              final bool affectsHousehold = matchingMembers.isNotEmpty;
              final Color bg = affectsHousehold ? liq.dangerBg : liq.surface;
              final Color ink =
                  affectsHousehold ? liq.dangerInk : liq.inkPrimary;
              final Color border =
                  affectsHousehold ? liq.dangerBorder : liq.border;
              final String chipText = affectsHousehold
                  ? '$ruleLabel · ${matchingMembers.join(', ')}'
                  : ruleLabel;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      affectsHousehold
                          ? Icons.shield_outlined
                          : Icons.link_rounded,
                      size: 14,
                      color: ink,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      chipText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildUnknownCard(AppL10n l10n, LabelIqPalette liq) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.amberBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.help_outline_rounded,
            size: 20,
            color: liq.amberInk,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.eNumberUnknownSubtitle,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: liq.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopySummaryButton(
    BuildContext context,
    ENumberEntry? entry,
    AppL10n l10n,
  ) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          unawaited(HapticFeedback.mediumImpact());
          final String summary = entry != null
              ? '$_activeCode — ${entry.nameFor(l10n.locale)}\n'
                  '${l10n.eNumberOriginLabel}: ${entry.origin.labelFor(l10n.locale)}\n'
                  '${l10n.eNumberFunctionLabel}: ${entry.functionFor(l10n.locale)}\n'
                  '${l10n.eNumberRiskLabel}: ${entry.riskSummaryFor(l10n.locale)}'
              : '$_activeCode — ${l10n.eNumberUnknownTitle}\n'
                  '${l10n.eNumberUnknownSubtitle}';
          await Clipboard.setData(ClipboardData(text: summary));
          if (context.mounted) {
            ScaffoldMessenger.maybeOf(context)
              ?..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(l10n.eNumberSummaryCopied(_activeCode)),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }
        },
        icon: const Icon(Icons.copy_rounded, size: 17),
        label: Text(l10n.eNumberCopySummaryCta),
      ),
    );
  }

  static IconData _originIcon(AdditiveOrigin origin) {
    switch (origin) {
      case AdditiveOrigin.animal:
        return Icons.pets_rounded;
      case AdditiveOrigin.plant:
        return Icons.eco_rounded;
      case AdditiveOrigin.synthetic:
        return Icons.science_rounded;
      case AdditiveOrigin.mineral:
        return Icons.terrain_rounded;
      case AdditiveOrigin.microbial:
        return Icons.biotech_rounded;
    }
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.liq,
  });

  final IconData icon;
  final String label;
  final String value;
  final LabelIqPalette liq;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 15, color: liq.brandPrimary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: liq.inkSubtle,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: liq.inkPrimary,
              height: 1.32,
            ),
          ),
        ],
      ),
    );
  }
}

class _DietaryPill extends StatelessWidget {
  const _DietaryPill({
    required this.label,
    required this.compatible,
    required this.liq,
  });

  final String label;
  final bool compatible;
  final LabelIqPalette liq;

  @override
  Widget build(BuildContext context) {
    final Color bg = compatible ? liq.safeBg : liq.dangerBg;
    final Color ink = compatible ? liq.safeInk : liq.dangerInk;
    final Color border = compatible ? liq.safeBorder : liq.dangerBorder;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            compatible ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
            size: 15,
            color: ink,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskVisual {
  const _RiskVisual({
    required this.bg,
    required this.ink,
    required this.border,
    required this.tag,
    required this.icon,
  });

  final Color bg;
  final Color ink;
  final Color border;
  final String tag;
  final IconData icon;
}

_RiskVisual _riskVisualFor(
  VerdictLevel level,
  AppL10n l10n,
  LabelIqPalette liq,
) {
  switch (level) {
    case VerdictLevel.safe:
      return _RiskVisual(
        bg: liq.safeBg,
        ink: liq.safeInk,
        border: liq.safeBorder,
        tag: l10n.verdictSafeTag,
        icon: Icons.verified_user_rounded,
      );
    case VerdictLevel.caution:
      return _RiskVisual(
        bg: liq.amberBg,
        ink: liq.amberInk,
        border: liq.amberBorder,
        tag: l10n.verdictCautionTag,
        icon: Icons.warning_amber_rounded,
      );
    case VerdictLevel.danger:
      return _RiskVisual(
        bg: liq.dangerBg,
        ink: liq.dangerInk,
        border: liq.dangerBorder,
        tag: l10n.verdictDangerTag,
        icon: Icons.dangerous_rounded,
      );
    case VerdictLevel.unverified:
      return _RiskVisual(
        bg: liq.amberBg,
        ink: liq.amberInk,
        border: liq.amberBorder,
        tag: l10n.verdictUnverifiedTag,
        icon: Icons.help_outline_rounded,
      );
  }
}
