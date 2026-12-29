import 'package:flutter/material.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../data/sample_scans.dart';
import '../models/labeliq_models.dart';
import '../widgets/recall_alert_banner.dart';
import 'verdict_sheet.dart';

/// Primary Scanner workspace with active family chip, offline indicator,
/// 3-mode switcher, manual/OCR ingredient analyzer, and 4 real-life scenario cards.
///
/// Consumes [LabelIqScope] and [LabelIqPalette] directly without prop-drilling.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  ScanMode _mode = ScanMode.label;
  final TextEditingController _productController = TextEditingController();
  final TextEditingController _ingredientsController = TextEditingController();
  bool _simulateLowOcr = false;

  @override
  void dispose() {
    _productController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  void _runCustomScan(BuildContext context) {
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrlRead.l10n;
    final String raw = _ingredientsController.text.trim();
    final String productName = _productController.text.trim().isEmpty
        ? _defaultProductName(l10n)
        : _productController.text.trim();

    final ScanResult result = ctrlRead.runScan(
      mode: _mode,
      productName: productName,
      brand: l10n.manualScanBrand,
      category: _modeLabel(_mode, l10n),
      detectedLang: 'AUTO → ${ctrlRead.locale.upperCode}',
      rawText: raw,
      ocrConfidence: _simulateLowOcr ? 0.68 : 0.96,
      source: ctrlRead.offlineMode ? l10n.sourceOffline : l10n.sourceHybrid,
    );

    showVerdictSheet(context, result);
  }

  String _defaultProductName(AppL10n l10n) {
    switch (_mode) {
      case ScanMode.barcode:
        return l10n.defaultProductBarcode;
      case ScanMode.label:
        return l10n.defaultProductLabel;
      case ScanMode.menu:
        return l10n.defaultProductMenu;
    }
  }

  String _modeLabel(ScanMode mode, AppL10n l10n) {
    switch (mode) {
      case ScanMode.barcode:
        return l10n.modeBarcode;
      case ScanMode.label:
        return l10n.modeLabel;
      case ScanMode.menu:
        return l10n.modeMenu;
    }
  }

  @override
  Widget build(BuildContext context) {
    final LabelIqController ctrl = context.labelIq;
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrl.l10n;
    final LabelIqPalette liq = context.liq;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);

    final List<HealthProfile> activeProfiles = ctrl.activeProfiles;
    final int monitoredCount = ctrl.monitoredSubstancesCount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: <Widget>[
        _buildStatusRow(
          ctrl: ctrl,
          ctrlRead: ctrlRead,
          l10n: l10n,
          liq: liq,
          activeProfiles: activeProfiles,
          monitoredCount: monitoredCount,
        ),
        if (ctrl.activeRecallAlerts.isNotEmpty) const SizedBox(height: 12),
        RecallAlertBanner(
          alerts: ctrl.activeRecallAlerts,
          profiles: ctrl.activeProfiles,
          onDismiss: ctrlRead.dismissRecallAlert,
        ),
        const SizedBox(height: 16),
        Text(
          l10n.scannerHeadline,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.55,
            height: 1.16,
            color: liq.inkPrimary,
          ),
        ),
        const SizedBox(height: 14),
        _buildModeSwitcher(l10n, liq, disableAnimations),
        const SizedBox(height: 16),
        _buildScannerComposerCard(context, l10n, liq),
        const SizedBox(height: 22),
        Row(
          children: <Widget>[
            Text(
              l10n.scenariosEyebrow,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: liq.inkSubtle,
              ),
            ),
            const Spacer(),
            Text(
              l10n.presetsCountLabel(sampleScanPresets.length),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: liq.inkSecondary,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...sampleScanPresets.map(
          (SampleScanPreset preset) =>
              _buildScenarioCard(context, preset, ctrl, ctrlRead, l10n, liq),
        ),
      ],
    );
  }

  Widget _buildStatusRow({
    required LabelIqController ctrl,
    required LabelIqController ctrlRead,
    required AppL10n l10n,
    required LabelIqPalette liq,
    required List<HealthProfile> activeProfiles,
    required int monitoredCount,
  }) {
    final String activeNames = activeProfiles.isEmpty
        ? l10n.noActiveProfile
        : activeProfiles.map((HealthProfile p) => p.name).join(' · ');

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        InkWell(
          onTap: () => ctrlRead.setTabIndex(1),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: liq.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: liq.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: liq.safeInk,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$activeNames ($monitoredCount)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: liq.inkPrimary,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: liq.inkSecondary,
                ),
              ],
            ),
          ),
        ),
        InkWell(
          onTap: ctrlRead.toggleOfflineMode,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: ctrl.offlineMode ? liq.safeBg : liq.surfaceAlt,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: ctrl.offlineMode ? liq.safeBorder : liq.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  ctrl.offlineMode
                      ? Icons.offline_bolt_rounded
                      : Icons.cloud_done_outlined,
                  size: 14,
                  color: ctrl.offlineMode ? liq.safeInk : liq.inkSecondary,
                ),
                const SizedBox(width: 5),
                Text(
                  ctrl.offlineMode ? l10n.offlineOn : l10n.offlineOff,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ctrl.offlineMode ? liq.safeInk : liq.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeSwitcher(
    AppL10n l10n,
    LabelIqPalette liq,
    bool disableAnimations,
  ) {
    const List<ScanMode> modes = <ScanMode>[
      ScanMode.barcode,
      ScanMode.label,
      ScanMode.menu,
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: liq.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.border),
      ),
      child: Row(
        children: modes.map((ScanMode mode) {
          final bool selected = mode == _mode;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _mode = mode),
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                constraints: const BoxConstraints(minHeight: 42),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? liq.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: selected ? Border.all(color: liq.border) : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      _modeIcon(mode),
                      size: 15,
                      color: selected ? liq.brandPrimary : liq.inkSecondary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _modeLabel(mode, l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? liq.inkPrimary : liq.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  IconData _modeIcon(ScanMode mode) {
    switch (mode) {
      case ScanMode.barcode:
        return Icons.qr_code_scanner_rounded;
      case ScanMode.label:
        return Icons.document_scanner_outlined;
      case ScanMode.menu:
        return Icons.translate_rounded;
    }
  }

  Widget _buildScannerComposerCard(
    BuildContext context,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    final String hint = switch (_mode) {
      ScanMode.barcode => l10n.hintBarcode,
      ScanMode.label => l10n.hintLabel,
      ScanMode.menu => l10n.hintMenu,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: liq.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(_modeIcon(_mode), size: 18, color: liq.brandPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.liveInspectorTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: liq.inkPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: liq.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: liq.border),
                ),
                child: Text(
                  l10n.failSafeBadge,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: liq.inkSecondary,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _productController,
            decoration: InputDecoration(
              hintText: l10n.productNameHint,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ingredientsController,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: hint,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: InkWell(
                  onTap: () =>
                      setState(() => _simulateLowOcr = !_simulateLowOcr),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          _simulateLowOcr
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: 18,
                          color: _simulateLowOcr
                              ? liq.amberInk
                              : liq.inkSubtle,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            l10n.testLowOcrLabel,
                            style: TextStyle(
                              fontSize: 12,
                              color: liq.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _runCustomScan(context),
                icon: const Icon(Icons.shield_outlined, size: 17),
                label: Text(l10n.analyzeCta),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioCard(
    BuildContext context,
    SampleScanPreset preset,
    LabelIqController ctrl,
    LabelIqController ctrlRead,
    AppL10n l10n,
    LabelIqPalette liq,
  ) {
    final ScanResult liveResult = preset.evaluateFor(ctrl.profiles);
    final Color badgeBg;
    final Color badgeInk;
    final String badgeLabel;
    switch (liveResult.overallVerdict) {
      case VerdictLevel.safe:
        badgeBg = liq.safeBg;
        badgeInk = liq.safeInk;
        badgeLabel = l10n.verdictSafeTag;
      case VerdictLevel.caution:
        badgeBg = liq.amberBg;
        badgeInk = liq.amberInk;
        badgeLabel = l10n.verdictCautionTag;
      case VerdictLevel.danger:
        badgeBg = liq.dangerBg;
        badgeInk = liq.dangerInk;
        badgeLabel = l10n.verdictDangerTag;
      case VerdictLevel.unverified:
        badgeBg = liq.amberBg;
        badgeInk = liq.amberInk;
        badgeLabel = l10n.verdictUnverifiedTag;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {
          ctrlRead.recordScanResult(liveResult);
          showVerdictSheet(context, liveResult);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: liq.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: liq.border),
          ),
          child: Row(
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
                  _modeIcon(preset.mode),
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
                      preset.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: liq.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preset.subtitle,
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
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: badgeInk,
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
