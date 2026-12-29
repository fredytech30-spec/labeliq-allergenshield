import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/l10n/app_l10n.dart';
import 'core/state/labeliq_controller.dart';
import 'core/theme/labeliq_theme.dart';
import 'screens/family_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/pantry_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/verdict_sheet.dart';

void main() {
  runApp(const LabelIqApp());
}

/// Root widget for LabelIQ (AllergenShield).
///
/// Hosts [LabelIqScope] above [MaterialApp] so every screen, modal sheet, and
/// dialog subscribes reactively to [LabelIqController] and [LabelIqPalette].
class LabelIqApp extends StatefulWidget {
  const LabelIqApp({super.key, this.controller});

  /// Optional externally managed controller (primarily for deterministic tests).
  final LabelIqController? controller;

  @override
  State<LabelIqApp> createState() => _LabelIqAppState();
}

class _LabelIqAppState extends State<LabelIqApp> {
  LabelIqController? _ownedController;

  LabelIqController get _controller =>
      widget.controller ?? (_ownedController ??= LabelIqController());

  @override
  void didUpdateWidget(covariant LabelIqApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == null && widget.controller != null) {
      _ownedController?.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LabelIqController controller = _controller;

    return LabelIqScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, Widget? child) {
          return MaterialApp(
            title: 'LabelIQ — AllergenShield',
            debugShowCheckedModeBanner: false,
            locale: controller.locale.flutterLocale,
            theme: buildLabelIqLightTheme(),
            darkTheme: buildLabelIqDarkTheme(),
            themeMode: controller.themeMode,
            home: const _LabelIqShell(),
          );
        },
      ),
    );
  }
}

class _LabelIqShell extends StatelessWidget {
  const _LabelIqShell();

  Future<void> _showPaywallSheet(BuildContext context) async {
    final LabelIqController ctrl = context.labelIqRead;
    final AppL10n l10n = context.l10n;
    final LabelIqPalette liq = context.liq;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: liq.canvas,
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
                      color: liq.strongBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: liq.safeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: liq.safeBorder),
                  ),
                  child: Text(
                    l10n.paywallEyebrow,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: liq.safeInk,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.paywallHeadline,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    height: 1.18,
                    color: liq.inkPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                _trialTimelineRow(
                  liq: liq,
                  icon: Icons.lock_open_rounded,
                  title: l10n.paywallDay0Title,
                  subtitle: l10n.paywallDay0Subtitle,
                ),
                _trialTimelineRow(
                  liq: liq,
                  icon: Icons.notifications_active_outlined,
                  title: l10n.paywallDay5Title,
                  subtitle: l10n.paywallDay5Subtitle,
                ),
                _trialTimelineRow(
                  liq: liq,
                  icon: Icons.verified_outlined,
                  title: l10n.paywallDay7Title,
                  subtitle: l10n.paywallDay7Subtitle,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      ctrl.activateTrial();
                      Navigator.of(sheetContext).pop();
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(l10n.paywallTrialActivatedToast),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                    },
                    child: Text(
                      ctrl.trialActivated
                          ? l10n.paywallTrialActiveCta
                          : l10n.paywallStartTrialCta,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    l10n.paywallFootnote,
                    style: TextStyle(
                      fontSize: 12,
                      color: liq.inkSecondary,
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
    required LabelIqPalette liq,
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
              color: liq.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: liq.border),
            ),
            child: Icon(icon, size: 18, color: liq.brandPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: liq.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: liq.inkSecondary,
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
    final LabelIqController ctrl = context.labelIq;
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrl.l10n;
    final LabelIqPalette liq = context.liq;

    if (ctrl.showOnboarding) {
      return const OnboardingScreen();
    }

    final int activeTab = ctrl.tabIndex.clamp(0, LabelIqController.maxTabIndex);
    final int pantryAlerts = ctrl.pantryAlertCount;

    return Scaffold(
      backgroundColor: liq.canvas,
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: liq.brandPrimary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.shield_outlined,
                color: liq.onBrandPrimary,
                size: 17,
              ),
            ),
            const SizedBox(width: 9),
            Text(l10n.appTitle),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: ctrlRead.cycleLocale,
            style: TextButton.styleFrom(
              foregroundColor: liq.inkPrimary,
              minimumSize: const Size(48, 48),
            ),
            child: Text(
              ctrl.locale.upperCode,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton(
              onPressed: () => _showPaywallSheet(context),
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: const Size(52, 48),
                side: BorderSide(color: liq.brandPrimary),
              ),
              child: Text(
                ctrl.trialActivated ? l10n.proBadge : l10n.trialBadge,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: liq.brandPrimary,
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
        index: activeTab,
        children: <Widget>[
          const ScannerScreen(),
          const FamilyScreen(),
          const PantryScreen(),
          SettingsScreen(
            onOpenPaywall: () => _showPaywallSheet(context),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: liq.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: activeTab,
          onTap: (int index) {
            unawaited(HapticFeedback.selectionClick());
            ctrlRead.setTabIndex(index);
          },
          items: <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: l10n.navScanner,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.family_restroom_rounded),
              label: l10n.navFamily,
            ),
            BottomNavigationBarItem(
              icon: pantryAlerts > 0
                  ? Badge(
                      backgroundColor: liq.dangerInk,
                      textColor: liq.onBrandPrimary,
                      label: Text(
                        '$pantryAlerts',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      child: const Icon(Icons.verified_outlined),
                    )
                  : const Icon(Icons.verified_outlined),
              label: l10n.navPantry,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.tune_rounded),
              label: l10n.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.onOpenPaywall});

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
                onPressed: onOpenPaywall,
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
            ListTile(
              leading: Icon(Icons.language_rounded, color: liq.brandPrimary),
              title: Text(
                l10n.languageLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: liq.inkPrimary,
                ),
              ),
              subtitle: Text(
                '${ctrl.locale.nativeName} · ${l10n.languageSubtitle}',
                style: TextStyle(fontSize: 12, color: liq.inkSecondary),
              ),
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: liq.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: liq.border),
                ),
                child: Text(
                  ctrl.locale.upperCode,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: liq.inkPrimary,
                  ),
                ),
              ),
              onTap: ctrlRead.cycleLocale,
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
              onChanged: (bool dark) =>
                  ctrlRead.setThemeMode(dark ? ThemeMode.dark : ThemeMode.light),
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
              onChanged: ctrlRead.setOfflineMode,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _settingsCard(
          liq: liq,
          children: <Widget>[
            ListTile(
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
