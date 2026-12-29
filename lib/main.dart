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
