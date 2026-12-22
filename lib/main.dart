import 'package:flutter/material.dart';

import 'data/sample_scans.dart';
import 'models/labeliq_models.dart';
import 'screens/family_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/verdict_sheet.dart';
import 'services/safety_engine.dart';
import 'theme/labeliq_theme.dart';

void main() {
  runApp(const LabelIqApp());
}

/// Root widget for LabelIQ (AllergenShield).
class LabelIqApp extends StatelessWidget {
  const LabelIqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LabelIQ — AllergenShield',
      debugShowCheckedModeBanner: false,
      theme: buildLabelIqTheme(),
      home: const _LabelIqShell(),
    );
  }
}

class _LabelIqShell extends StatefulWidget {
  const _LabelIqShell();

  @override
  State<_LabelIqShell> createState() => _LabelIqShellState();
}

class _LabelIqShellState extends State<_LabelIqShell> {
  bool _showOnboarding = true;
  int _tabIndex = 0;
  bool _isEn = false;
  bool _offlineMode = true;
  bool _trialActivated = false;

  late List<HealthProfile> _profiles;
  late List<ScanResult> _history;

  @override
  void initState() {
    super.initState();
    _profiles = List<HealthProfile>.of(defaultFamilyProfiles);
    _history = List<ScanResult>.of(sampleScans);
  }

  void _toggleLanguage() {
    setState(() => _isEn = !_isEn);
  }

  void _toggleOffline() {
    setState(() => _offlineMode = !_offlineMode);
  }

  void _completeOnboardingWithProfile(HealthProfile customProfile) {
    final List<HealthProfile> nextProfiles = <HealthProfile>[customProfile];
    setState(() {
      _profiles = nextProfiles;
      _history = buildSampleScans(nextProfiles);
      _showOnboarding = false;
      _tabIndex = 0;
    });
  }

  void _useFamilyDemo() {
    final List<HealthProfile> demoProfiles =
        List<HealthProfile>.of(defaultFamilyProfiles);
    setState(() {
      _profiles = demoProfiles;
      _history = buildSampleScans(demoProfiles);
      _showOnboarding = false;
      _tabIndex = 0;
    });
  }

  void _toggleProfile(String profileId) {
    setState(() {
      _profiles = _profiles
          .map(
            (HealthProfile p) =>
                p.id == profileId ? p.copyWith(active: !p.active) : p,
          )
          .toList(growable: false);
    });
  }

  void _addProfile(HealthProfile profile) {
    setState(() {
      _profiles = <HealthProfile>[..._profiles, profile];
    });
  }

  void _handleScanCompleted(ScanResult result) {
    setState(() {
      _history = <ScanResult>[
        result,
        ..._history.where((ScanResult item) => item.id != result.id),
      ];
    });
    showVerdictSheet(
      context,
      result,
      isEn: _isEn,
      onOpenAllergyCard: () => showAllergyCardDialog(context, _profiles),
    );
  }

  void _openExistingScan(ScanResult result) {
    showVerdictSheet(
      context,
      result,
      isEn: _isEn,
      onOpenAllergyCard: () => showAllergyCardDialog(context, _profiles),
    );
  }

  Future<void> _showPaywallSheet() async {
    final bool isEn = _isEn;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: LabelIqColors.porcelain,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: LabelIqColors.strongBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: LabelIqColors.safeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: LabelIqColors.safeBorder),
                  ),
                  child: Text(
                    isEn ? 'LABELIQ FAMILY PRO' : 'LABELIQ FAMILLE PRO',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: LabelIqColors.safeInk,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isEn
                      ? 'Start your 7-day free trial.\nZero surprise billing.'
                      : 'Démarrez votre essai gratuit\nde 7 jours. Sans surprise.',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    height: 1.18,
                    color: LabelIqColors.forest,
                  ),
                ),
                const SizedBox(height: 16),
                _trialTimelineRow(
                  icon: Icons.lock_open_rounded,
                  title: isEn ? 'Today — Full Access' : 'Aujourd’hui — Accès Complet',
                  subtitle: isEn
                      ? 'Unlimited family profiles, Menu 40+ OCR & INCI cosmetics.'
                      : 'Profils famille illimités, Menu 40+ OCR & cosmétiques INCI.',
                ),
                _trialTimelineRow(
                  icon: Icons.notifications_active_outlined,
                  title: isEn ? 'Day 5 — Friendly Reminder' : 'Jour 5 — Rappel Transparent',
                  subtitle: isEn
                      ? 'We notify you 48h before your trial ends.'
                      : 'Notification envoyée 48 h avant la fin de l’essai.',
                ),
                _trialTimelineRow(
                  icon: Icons.verified_outlined,
                  title: isEn ? 'Day 7 — Annual Plan' : 'Jour 7 — Abonnement Annuel',
                  subtitle: isEn
                      ? '€39.99/year (€3.33/mo). Cancel anytime in one tap.'
                      : '39,99 €/an (3,33 €/mois). Annulable en un clic.',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      setState(() => _trialActivated = true);
                      Navigator.of(sheetContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEn
                                ? '7-day LabelIQ Pro trial activated (demo).'
                                : 'Essai gratuit 7 jours LabelIQ Pro activé (démo).',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Text(
                      _trialActivated
                          ? (isEn ? 'Trial Active' : 'Essai Déjà Actif')
                          : (isEn
                              ? 'Try Free for 7 Days'
                              : 'Essayer Gratuitement 7 Jours'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    isEn
                        ? '0 € due today · Cancel anytime'
                        : '0 € facturé aujourd’hui · Annulation à tout moment',
                    style: const TextStyle(
                      fontSize: 12,
                      color: LabelIqColors.mutedInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _trialTimelineRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: LabelIqColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: LabelIqColors.border),
            ),
            child: Icon(icon, size: 18, color: LabelIqColors.botanical),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LabelIqColors.forest,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: LabelIqColors.mutedInk,
                    height: 1.38,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_showOnboarding) {
      return OnboardingScreen(
        isEn: _isEn,
        onToggleLanguage: _toggleLanguage,
        onCompleteProfile: _completeOnboardingWithProfile,
        onUseFamilyDemo: _useFamilyDemo,
      );
    }

    return Scaffold(
      backgroundColor: LabelIqColors.porcelain,
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: LabelIqColors.botanical,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: Colors.white,
                size: 17,
              ),
            ),
            const SizedBox(width: 9),
            const Text('LabelIQ'),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _toggleLanguage,
            style: TextButton.styleFrom(
              foregroundColor: LabelIqColors.forest,
              minimumSize: const Size(44, 36),
            ),
            child: Text(
              _isEn ? 'EN' : 'FR',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton(
              onPressed: _showPaywallSheet,
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                minimumSize: const Size(52, 34),
                side: const BorderSide(color: LabelIqColors.botanical),
              ),
              child: Text(
                _trialActivated ? 'PRO' : (_isEn ? '7d Free' : 'Essai 7j'),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: LabelIqColors.botanical,
                ),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: <Widget>[
          ScannerScreen(
            profiles: _profiles,
            isEn: _isEn,
            offlineMode: _offlineMode,
            onToggleOffline: _toggleOffline,
            onOpenFamilyTab: () => setState(() => _tabIndex = 1),
            onScanCompleted: _handleScanCompleted,
          ),
          FamilyScreen(
            profiles: _profiles,
            history: _history,
            isEn: _isEn,
            onToggleProfile: _toggleProfile,
            onAddProfile: _addProfile,
            onOpenAllergyCard: () => showAllergyCardDialog(context, _profiles),
            onSelectScan: _openExistingScan,
          ),
          _buildSettingsTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: LabelIqColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tabIndex,
          onTap: (int idx) => setState(() => _tabIndex = idx),
          items: <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: 'Scanner',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.family_restroom_rounded),
              label: _isEn ? 'Family' : 'Famille',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.tune_rounded),
              label: _isEn ? 'Settings & Pro' : 'Réglages & Pro',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab() {
    final bool isEn = _isEn;
    final int monitored =
        LabelIqSafetyEngine.countMonitoredSubstances(_profiles);
    final int rules = LabelIqSafetyEngine.countActiveRules(_profiles);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: <Widget>[
        Text(
          isEn ? 'Settings & Pro' : 'Réglages & Pro',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: LabelIqColors.forest,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: LabelIqColors.forest,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _trialActivated
                    ? (isEn
                        ? 'LabelIQ Pro Trial Active'
                        : 'Essai LabelIQ Pro Actif')
                    : (isEn
                        ? 'Unlock LabelIQ Family Pro'
                        : 'Passez à LabelIQ Famille Pro'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isEn
                    ? 'Unlimited family profiles, 40+ restaurant menu OCR, and offline INCI safety.'
                    : 'Profils famille illimités, OCR menus 40+ langues et sécurité cosmétique INCI hors-ligne.',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFFC2D1C9),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _showPaywallSheet,
                style: FilledButton.styleFrom(
                  backgroundColor: LabelIqColors.safeBg,
                  foregroundColor: LabelIqColors.forest,
                ),
                child: Text(
                  isEn ? 'View 7-Day Free Trial' : 'Voir l’Essai Gratuit 7 Jours',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _settingsCard(
          children: <Widget>[
            SwitchListTile(
              title: Text(
                isEn ? 'English Interface (FR / EN)' : 'Interface Anglaise (FR / EN)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: LabelIqColors.forest,
                ),
              ),
              subtitle: Text(
                isEn
                    ? 'Switch live between French and English.'
                    : 'Basculer instantanément entre Français et Anglais.',
                style: const TextStyle(fontSize: 12),
              ),
              value: _isEn,
              onChanged: (_) => _toggleLanguage(),
            ),
            const Divider(),
            SwitchListTile(
              title: Text(
                isEn ? 'Offline-First Mode' : 'Mode Hors-Ligne Prioritaire',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: LabelIqColors.forest,
                ),
              ),
              subtitle: Text(
                isEn
                    ? 'Run 100% deterministic allergen rules locally on device.'
                    : 'Exécuter 100 % des règles allergènes en local sur l’appareil.',
                style: const TextStyle(fontSize: 12),
              ),
              value: _offlineMode,
              onChanged: (_) => _toggleOffline(),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _settingsCard(
          children: <Widget>[
            ListTile(
              leading: const Icon(
                Icons.translate_rounded,
                color: LabelIqColors.botanical,
              ),
              title: Text(
                isEn ? 'Restaurant Allergy Card' : 'Carte Allergies Restaurant',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text('FR · EN · JA · ES · DE'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showAllergyCardDialog(context, _profiles),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(
                Icons.restart_alt_rounded,
                color: LabelIqColors.botanical,
              ),
              title: Text(
                isEn ? 'Re-run Onboarding Wizard' : 'Relancer l’Assistant Profil',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                isEn
                    ? '$monitored monitored substances · $rules active rule groups'
                    : '$monitored substances surveillées · $rules groupes actifs',
                style: const TextStyle(
                  fontSize: 12,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => setState(() => _showOnboarding = true),
            ),
          ],
        ),
      ],
    );
  }

  Widget _settingsCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: LabelIqColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LabelIqColors.border),
      ),
      child: Column(children: children),
    );
  }
}
