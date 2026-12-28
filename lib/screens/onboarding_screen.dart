import 'package:flutter/material.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import '../services/safety_engine.dart';

/// 3-step editorial onboarding wizard culminating in the Safety Shield Passport.
///
/// Consumes [LabelIqScope] and [LabelIqPalette] directly without prop-drilling.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  final TextEditingController _nameController = TextEditingController();
  final Set<String> _allergens = <String>{'peanut', 'egg'};
  bool _strictTraces = true;
  final Set<String> _conditions = <String>{};
  final Set<String> _skin = <String>{};
  final Set<String> _medications = <String>{};

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  HealthProfile _buildDraftProfile(AppL10n l10n) {
    final String enteredName = _nameController.text.trim();
    return HealthProfile(
      id: 'profile_primary',
      name: enteredName.isEmpty ? l10n.defaultProfileName : enteredName,
      relation: l10n.defaultProfileRelation,
      active: true,
      allergens: _allergens.toList(growable: false),
      strictTraces: _strictTraces,
      conditions: _conditions.toList(growable: false),
      skinSensitivities: _skin.toList(growable: false),
      medications: _medications.toList(growable: false),
    );
  }

  void _toggleId(Set<String> target, String id) {
    setState(() {
      if (!target.add(id)) {
        target.remove(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final LabelIqController ctrl = context.labelIq;
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrl.l10n;
    final LabelIqPalette liq = context.liq;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);

    final HealthProfile draft = _buildDraftProfile(l10n);
    final int monitoredSubstances =
        LabelIqSafetyEngine.countMonitoredSubstances(<HealthProfile>[draft]);
    final int activeRules =
        LabelIqSafetyEngine.countActiveRules(<HealthProfile>[draft]);

    return Scaffold(
      backgroundColor: liq.canvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _buildTopBar(ctrl, ctrlRead, l10n, liq),
            _buildStepIndicator(l10n, liq),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (_step == 0)
                      _buildStepOne(l10n, liq, disableAnimations),
                    if (_step == 1) _buildStepTwo(l10n, liq),
                    if (_step == 2)
                      _buildStepThree(
                        l10n: l10n,
                        liq: liq,
                        draft: draft,
                        monitoredSubstances: monitoredSubstances,
                        activeRules: activeRules,
                      ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(ctrlRead, l10n, liq, draft),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    LabelIqController ctrl,
    LabelIqController ctrlRead,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: liq.brandPrimary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.shield_outlined,
              color: liq.onBrandPrimary,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.appTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: liq.inkPrimary,
                ),
              ),
              Text(
                l10n.appSubtitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: liq.inkSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          OutlinedButton(
            onPressed: ctrlRead.cycleLocale,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(48, 48),
            ),
            child: Text(
              ctrl.locale.upperCode,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: ctrlRead.useFamilyDemo,
            style: TextButton.styleFrom(
              backgroundColor: liq.surfaceAlt,
              foregroundColor: liq.inkPrimary,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: liq.border),
              ),
            ),
            child: Text(
              l10n.familyDemoCta,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(AppL10n l10n, LabelIqPalette liq) {
    final List<String> titles = <String>[
      l10n.onboardingStep1Label,
      l10n.onboardingStep2Label,
      l10n.onboardingStep3Label,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      child: Row(
        children: List<Widget>.generate(3, (int index) {
          final bool active = index <= _step;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index < 2 ? 8 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: active ? liq.brandPrimary : liq.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    titles[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          index == _step ? FontWeight.w700 : FontWeight.w500,
                      color: index == _step ? liq.inkPrimary : liq.inkSubtle,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepOne(
    AppL10n l10n,
    LabelIqPalette liq,
    bool disableAnimations,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          l10n.onboardingHeadlineStep1,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.15,
            color: liq.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.onboardingSubtitleStep1,
          style: TextStyle(
            fontSize: 14,
            color: liq.inkSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _nameController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: l10n.profileNameLabel,
            hintText: l10n.profileNameHint,
            prefixIcon: const Icon(Icons.person_outline, size: 20),
          ),
        ),
        const SizedBox(height: 18),
        _sectionEyebrow(l10n.foodAllergensEyebrow, liq),
        const SizedBox(height: 10),
        _buildRuleGrid(allergenOptions, _allergens, liq, disableAnimations),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: liq.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _strictTraces ? liq.brandPrimary : liq.border,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.strictTraceTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: liq.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.strictTraceSubtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: liq.inkSecondary,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Switch(
                value: _strictTraces,
                onChanged: (bool value) =>
                    setState(() => _strictTraces = value),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo(AppL10n l10n, LabelIqPalette liq) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          l10n.onboardingHeadlineStep2,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.15,
            color: liq.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.onboardingSubtitleStep2,
          style: TextStyle(
            fontSize: 14,
            color: liq.inkSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        _sectionEyebrow(l10n.healthConditionsEyebrow, liq),
        const SizedBox(height: 10),
        _buildRuleList(conditionOptions, _conditions, liq),
      ],
    );
  }

  Widget _buildStepThree({
    required AppL10n l10n,
    required LabelIqPalette liq,
    required HealthProfile draft,
    required int monitoredSubstances,
    required int activeRules,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          l10n.onboardingHeadlineStep3,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.15,
            color: liq.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.onboardingSubtitleStep3,
          style: TextStyle(
            fontSize: 14,
            color: liq.inkSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        _sectionEyebrow(l10n.skinInciEyebrow, liq),
        const SizedBox(height: 8),
        _buildRuleList(skinOptions, _skin, liq),
        const SizedBox(height: 18),
        _sectionEyebrow(l10n.medicationsEyebrow, liq),
        const SizedBox(height: 8),
        _buildRuleList(medicationOptions, _medications, liq),
        const SizedBox(height: 22),
        _buildPassportCard(
          l10n: l10n,
          liq: liq,
          draft: draft,
          monitoredSubstances: monitoredSubstances,
          activeRules: activeRules,
        ),
      ],
    );
  }

  Widget _buildPassportCard({
    required AppL10n l10n,
    required LabelIqPalette liq,
    required HealthProfile draft,
    required int monitoredSubstances,
    required int activeRules,
  }) {
    final bool isDark = liq.brightness == Brightness.dark;
    final Color cardBg = isDark ? liq.surface : liq.inkPrimary;
    final Color cardTitle = isDark ? liq.inkPrimary : liq.canvas;
    final Color cardSub = isDark ? liq.inkSecondary : liq.safeBg;
    final Color metricBg = isDark ? liq.surfaceAlt : liq.brandPrimary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: liq.brandPrimary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: liq.safeBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: liq.safeBorder),
                ),
                child: Text(
                  l10n.passportEyebrow,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: liq.safeInk,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.verified_user_outlined,
                color: cardSub,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            draft.name,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: cardTitle,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.passportSubtitle,
            style: TextStyle(
              fontSize: 12,
              color: cardSub,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _passportMetric(
                  bg: metricBg,
                  border: liq.border,
                  valueColor: isDark ? liq.inkPrimary : liq.onBrandPrimary,
                  labelColor: isDark ? liq.inkSecondary : liq.safeBg,
                  value: '$monitoredSubstances',
                  label: l10n.monitoredSubstancesLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _passportMetric(
                  bg: metricBg,
                  border: liq.border,
                  valueColor: isDark ? liq.inkPrimary : liq.onBrandPrimary,
                  labelColor: isDark ? liq.inkSecondary : liq.safeBg,
                  value: '$activeRules',
                  label: l10n.activeRuleGroupsLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _passportMetric({
    required Color bg,
    required Color border,
    required Color valueColor,
    required Color labelColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: valueColor,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleGrid(
    List<RuleDefinition> rules,
    Set<String> selected,
    LabelIqPalette liq,
    bool disableAnimations,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: rules.map((RuleDefinition rule) {
        final bool isSelected = selected.contains(rule.id);
        return InkWell(
          onTap: () => _toggleId(selected, rule.id),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 140),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? liq.brandPrimary : liq.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? liq.brandPrimary : liq.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  size: 16,
                  color: isSelected ? liq.onBrandPrimary : liq.inkSecondary,
                ),
                const SizedBox(width: 7),
                Text(
                  rule.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? liq.onBrandPrimary : liq.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _buildRuleList(
    List<RuleDefinition> rules,
    Set<String> selected,
    LabelIqPalette liq,
  ) {
    return Column(
      children: rules.map((RuleDefinition rule) {
        final bool isSelected = selected.contains(rule.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => _toggleId(selected, rule.id),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected ? liq.safeBg : liq.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? liq.brandPrimary : liq.border,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          rule.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: liq.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          rule.shortDescription,
                          style: TextStyle(
                            fontSize: 12,
                            color: liq.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: isSelected ? liq.brandPrimary : liq.strongBorder,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _sectionEyebrow(String text, LabelIqPalette liq) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: liq.inkSubtle,
      ),
    );
  }

  Widget _buildBottomBar(
    LabelIqController ctrlRead,
    AppL10n l10n,
    LabelIqPalette liq,
    HealthProfile draft,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: liq.surface,
        border: Border(top: BorderSide(color: liq.border)),
      ),
      child: Row(
        children: <Widget>[
          if (_step > 0) ...<Widget>[
            OutlinedButton(
              onPressed: () => setState(() => _step--),
              child: Text(l10n.backCta),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FilledButton(
              onPressed: () {
                if (_step < 2) {
                  setState(() => _step++);
                } else {
                  ctrlRead.completeOnboardingWithProfile(draft);
                }
              },
              child: Text(
                _step < 2 ? l10n.continueCta : l10n.activateShieldCta,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
