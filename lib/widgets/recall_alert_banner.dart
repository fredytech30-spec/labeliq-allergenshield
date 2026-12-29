import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../models/labeliq_models.dart';

/// Urgent Recall & Reformulation alert banner surfaced at the top of the Scanner
/// whenever active [RecallAlert] entries are present.
///
/// Highlights affected household members from [profiles], enforces
/// colorblind-safe iconography, WCAG contrast via [LabelIqPalette],
/// `>= 48dp` dismiss touch target, `< 220ms` collapse choreography respecting
/// `MediaQuery.disableAnimationsOf`, `selectionClick()` haptic feedback, and
/// immediate snackbar feedback.
class RecallAlertBanner extends StatelessWidget {
  const RecallAlertBanner({
    super.key,
    required this.alerts,
    this.profiles = const <HealthProfile>[],
    required this.onDismiss,
  });

  final List<RecallAlert> alerts;
  final List<HealthProfile> profiles;
  final ValueChanged<String> onDismiss;

  List<HealthProfile> _impactedProfiles(RecallAlert alert) {
    if (alert.affectedRuleIds.isEmpty || profiles.isEmpty) {
      return const <HealthProfile>[];
    }
    final Set<String> ruleSet = alert.affectedRuleIds.toSet();
    return profiles.where((HealthProfile profile) {
      if (!profile.active) {
        return false;
      }
      return profile.allergens.any(ruleSet.contains) ||
          profile.conditions.any(ruleSet.contains) ||
          profile.skinSensitivities.any(ruleSet.contains) ||
          profile.medications.any(ruleSet.contains);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Duration transitionDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 190);

    return AnimatedSize(
      duration: transitionDuration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: alerts.isEmpty
          ? const SizedBox.shrink()
          : _buildBannerContent(context, alerts.first, alerts.length),
    );
  }

  Widget _buildBannerContent(
    BuildContext context,
    RecallAlert alert,
    int activeCount,
  ) {
    final AppL10n l10n = LabelIqScope.maybeOf(context)?.l10n ??
        AppL10n.fromFlutterLocale(Localizations.localeOf(context));
    final LabelIqPalette liq = context.liq;
    final bool isDanger = alert.severity == VerdictLevel.danger;
    final List<HealthProfile> impacted = _impactedProfiles(alert);

    final Color bg = isDanger ? liq.dangerBg : liq.amberBg;
    final Color border = isDanger ? liq.dangerBorder : liq.amberBorder;
    final Color ink = isDanger ? liq.dangerInk : liq.amberInk;
    final IconData severityIcon =
        isDanger ? Icons.gpp_bad_rounded : Icons.warning_amber_rounded;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        liveRegion: true,
        container: true,
        label:
            '${l10n.recallAlertBannerTitle}: ${alert.productName} ${alert.brand}. ${alert.reason}',
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(severityIcon, size: 18, color: ink),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.recallAlertBannerTitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: liq.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      l10n.recallKindBadge(alert.isReformulation).toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: ink,
                      ),
                    ),
                  ),
                  if (activeCount > 1) ...<Widget>[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: liq.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        '1 / $activeCount',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ink,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    '${alert.productName} · ${alert.brand}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: liq.inkPrimary,
                    ),
                  ),
                  if (alert.affectedLot.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: liq.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        l10n.recallLotLabel(alert.affectedLot),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ink,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                alert.reason,
                style: TextStyle(
                  fontSize: 12,
                  color: liq.inkPrimary,
                  height: 1.4,
                ),
              ),
              if (impacted.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: impacted
                      .map(
                        (HealthProfile member) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: liq.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.person_outline_rounded,
                                  size: 13, color: ink),
                              const SizedBox(width: 4),
                              Text(
                                member.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      alert.source,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: liq.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      unawaited(HapticFeedback.selectionClick());
                      onDismiss(alert.id);
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              l10n.recallDismissedToast(alert.productName),
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: ink,
                      backgroundColor: liq.surface,
                      side: BorderSide(color: border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: Text(
                      l10n.recallAlertDismissCta,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
