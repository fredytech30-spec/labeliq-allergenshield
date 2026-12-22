import 'package:flutter/material.dart';

import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import '../services/safety_engine.dart';
import '../theme/labeliq_theme.dart';

/// 3-step editorial onboarding wizard culminating in the Safety Shield Passport.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.isEn,
    required this.onToggleLanguage,
    required this.onCompleteProfile,
    required this.onUseFamilyDemo,
  });

  final bool isEn;
  final VoidCallback onToggleLanguage;
  final ValueChanged<HealthProfile> onCompleteProfile;
  final VoidCallback onUseFamilyDemo;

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

  HealthProfile _buildDraftProfile() {
    final String enteredName = _nameController.text.trim();
    return HealthProfile(
      id: 'profile_primary',
      name: enteredName.isEmpty
          ? (widget.isEn ? 'My Profile' : 'Mon Profil')
          : enteredName,
      relation: widget.isEn ? 'Primary Shield' : 'Bouclier Principal',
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
    final bool isEn = widget.isEn;
    final HealthProfile draft = _buildDraftProfile();
    final int monitoredSubstances =
        LabelIqSafetyEngine.countMonitoredSubstances(<HealthProfile>[draft]);
    final int activeRules =
        LabelIqSafetyEngine.countActiveRules(<HealthProfile>[draft]);

    return Scaffold(
      backgroundColor: LabelIqColors.porcelain,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _buildTopBar(context, isEn),
            _buildStepIndicator(isEn),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (_step == 0) _buildStepOne(isEn),
                    if (_step == 1) _buildStepTwo(isEn),
                    if (_step == 2)
                      _buildStepThree(
                        isEn: isEn,
                        draft: draft,
                        monitoredSubstances: monitoredSubstances,
                        activeRules: activeRules,
                      ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(isEn, draft),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, bool isEn) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: LabelIqColors.botanical,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'LabelIQ',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: LabelIqColors.forest,
                ),
              ),
              Text(
                isEn ? 'AllergenShield' : 'Bouclier Allergènes',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: LabelIqColors.mutedInk,
                ),
              ),
            ],
          ),
          const Spacer(),
          OutlinedButton(
            onPressed: widget.onToggleLanguage,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(44, 34),
            ),
            child: Text(
              isEn ? 'EN' : 'FR',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: widget.onUseFamilyDemo,
            style: TextButton.styleFrom(
              backgroundColor: LabelIqColors.linen,
              foregroundColor: LabelIqColors.forest,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: LabelIqColors.border),
              ),
            ),
            child: Text(
              isEn ? 'Family Demo' : 'Démo Famille',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(bool isEn) {
    final List<String> titles = isEn
        ? <String>['1. Allergies', '2. Health', '3. Skin & Meds']
        : <String>['1. Allergies', '2. Santé', '3. Peau & Trait.'];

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
                      color: active
                          ? LabelIqColors.botanical
                          : LabelIqColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    titles[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          index == _step ? FontWeight.w700 : FontWeight.w500,
                      color: index == _step
                          ? LabelIqColors.forest
                          : LabelIqColors.subtleInk,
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

  Widget _buildStepOne(bool isEn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          isEn
              ? 'Build your deterministic\nsafety shield.'
              : 'Configurez votre bouclier\nde sécurité déterministe.',
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.15,
            color: LabelIqColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isEn
              ? 'Select food allergens, hidden derivatives (E1105, E322), and trace sensitivity.'
              : 'Sélectionnez les allergènes, dérivés cachés (E1105, E322) et la tolérance aux traces.',
          style: const TextStyle(
            fontSize: 14,
            color: LabelIqColors.mutedInk,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _nameController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: isEn ? 'Profile Name (optional)' : 'Prénom du profil (optionnel)',
            hintText: isEn ? 'e.g. Claire, Léo...' : 'ex. Claire, Léo...',
            prefixIcon: const Icon(Icons.person_outline, size: 20),
          ),
        ),
        const SizedBox(height: 18),
        _sectionEyebrow(isEn ? 'FOOD ALLERGENS' : 'ALLERGÈNES ALIMENTAIRES'),
        const SizedBox(height: 10),
        _buildRuleGrid(allergenOptions, _allergens),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: LabelIqColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _strictTraces
                  ? LabelIqColors.botanical
                  : LabelIqColors.border,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isEn
                          ? 'Strict Trace Protection'
                          : 'Protection Stricte Traces',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: LabelIqColors.forest,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isEn
                          ? 'Flag "May contain traces of..." as DANGER instead of Caution.'
                          : 'Classer « Peut contenir des traces de… » en DANGER plutôt que Prudence.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: LabelIqColors.mutedInk,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Switch(
                value: _strictTraces,
                onChanged: (bool value) => setState(() => _strictTraces = value),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo(bool isEn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          isEn
              ? 'Pregnancy & clinical\nhealth rules.'
              : 'Grossesse & conditions\ncliniques.',
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.15,
            color: LabelIqColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isEn
              ? 'Monitor retinoids, raw milk, glycemic syrups, or blood-pressure triggers.'
              : 'Surveillez les rétinoïdes, laits crus, sirops glycémiques ou facteurs d’hypertension.',
          style: const TextStyle(
            fontSize: 14,
            color: LabelIqColors.mutedInk,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        _sectionEyebrow(isEn ? 'HEALTH CONDITIONS' : 'CONDITIONS DE SANTÉ'),
        const SizedBox(height: 10),
        _buildRuleList(conditionOptions, _conditions),
      ],
    );
  }

  Widget _buildStepThree({
    required bool isEn,
    required HealthProfile draft,
    required int monitoredSubstances,
    required int activeRules,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          isEn
              ? 'Skin sensitivities &\nmedication interactions.'
              : 'Sensibilités cutanées &\ninteractions médicamenteuses.',
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.15,
            color: LabelIqColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isEn
              ? 'Detect INCI fragrance allergens and drug-food conflicts like grapefruit + statins.'
              : 'Détectez les allergènes INCI et interactions médicament-aliment (pamplemousse + statines).',
          style: const TextStyle(
            fontSize: 14,
            color: LabelIqColors.mutedInk,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        _sectionEyebrow(isEn ? 'SKIN & INCI' : 'PEAU & COSMÉTIQUES INCI'),
        const SizedBox(height: 8),
        _buildRuleList(skinOptions, _skin),
        const SizedBox(height: 18),
        _sectionEyebrow(isEn ? 'MEDICATIONS' : 'TRAITEMENTS EN COURS'),
        const SizedBox(height: 8),
        _buildRuleList(medicationOptions, _medications),
        const SizedBox(height: 22),
        _buildPassportCard(
          isEn: isEn,
          draft: draft,
          monitoredSubstances: monitoredSubstances,
          activeRules: activeRules,
        ),
      ],
    );
  }

  Widget _buildPassportCard({
    required bool isEn,
    required HealthProfile draft,
    required int monitoredSubstances,
    required int activeRules,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LabelIqColors.forest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LabelIqColors.botanical),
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
                  color: LabelIqColors.botanical,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isEn ? 'SAFETY SHIELD PASSPORT' : 'PASSEPORT BOUCLIER SANTÉ',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: LabelIqColors.safeBg,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.verified_user_outlined,
                color: LabelIqColors.safeBg,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            draft.name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isEn
                ? '100% On-Device Deterministic Rules · Zero Cloud Delay'
                : 'Règles 100 % Déterministes Hors-Ligne · Zéro Latence',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFB8C7BF),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _passportMetric(
                  value: '$monitoredSubstances',
                  label: isEn ? 'Monitored Substances' : 'Substances Surveillées',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _passportMetric(
                  value: '$activeRules',
                  label: isEn ? 'Active Rule Groups' : 'Règles Actives',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _passportMetric({required String value, required String label}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF19322A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF284D40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFFC9D6CF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleGrid(List<RuleDefinition> rules, Set<String> selected) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: rules.map((RuleDefinition rule) {
        final bool isSelected = selected.contains(rule.id);
        return InkWell(
          onTap: () => _toggleId(selected, rule.id),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? LabelIqColors.botanical
                  : LabelIqColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? LabelIqColors.botanical
                    : LabelIqColors.border,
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
                  color: isSelected ? Colors.white : LabelIqColors.mutedInk,
                ),
                const SizedBox(width: 7),
                Text(
                  rule.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : LabelIqColors.forest,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _buildRuleList(List<RuleDefinition> rules, Set<String> selected) {
    return Column(
      children: rules.map((RuleDefinition rule) {
        final bool isSelected = selected.contains(rule.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => _toggleId(selected, rule.id),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected
                    ? LabelIqColors.safeBg
                    : LabelIqColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? LabelIqColors.botanical
                      : LabelIqColors.border,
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
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: LabelIqColors.forest,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          rule.shortDescription,
                          style: const TextStyle(
                            fontSize: 12,
                            color: LabelIqColors.mutedInk,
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
                    color: isSelected
                        ? LabelIqColors.botanical
                        : LabelIqColors.strongBorder,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _sectionEyebrow(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.9,
        color: LabelIqColors.subtleInk,
      ),
    );
  }

  Widget _buildBottomBar(bool isEn, HealthProfile draft) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: LabelIqColors.surface,
        border: Border(top: BorderSide(color: LabelIqColors.border)),
      ),
      child: Row(
        children: <Widget>[
          if (_step > 0) ...<Widget>[
            OutlinedButton(
              onPressed: () => setState(() => _step--),
              child: Text(isEn ? 'Back' : 'Retour'),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FilledButton(
              onPressed: () {
                if (_step < 2) {
                  setState(() => _step++);
                } else {
                  widget.onCompleteProfile(draft);
                }
              },
              child: Text(
                _step < 2
                    ? (isEn ? 'Continue' : 'Continuer')
                    : (isEn ? 'Activate Safety Shield' : 'Activer mon Bouclier'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
