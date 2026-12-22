import 'package:flutter/material.dart';

import '../data/sample_scans.dart';
import '../models/labeliq_models.dart';
import '../services/safety_engine.dart';
import '../theme/labeliq_theme.dart';

/// Primary Scanner workspace with active family chip, offline indicator,
/// 3-mode switcher, manual/OCR ingredient analyzer, and 4 real-life scenario cards.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.profiles,
    required this.isEn,
    required this.offlineMode,
    required this.onToggleOffline,
    required this.onOpenFamilyTab,
    required this.onScanCompleted,
  });

  final List<HealthProfile> profiles;
  final bool isEn;
  final bool offlineMode;
  final VoidCallback onToggleOffline;
  final VoidCallback onOpenFamilyTab;
  final ValueChanged<ScanResult> onScanCompleted;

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

  void _runCustomScan() {
    final String raw = _ingredientsController.text.trim();
    final String productName = _productController.text.trim().isEmpty
        ? _defaultProductName()
        : _productController.text.trim();

    final ScanResult result = LabelIqSafetyEngine.evaluateIngredients(
      mode: _mode,
      productName: productName,
      brand: widget.isEn ? 'Manual / OCR Scan' : 'Scan Manuel / OCR',
      category: _modeLabel(_mode, widget.isEn),
      detectedLang: widget.isEn ? 'AUTO → EN' : 'AUTO → FR',
      rawText: raw,
      ocrConfidence: _simulateLowOcr ? 0.68 : 0.96,
      profiles: widget.profiles,
      source: widget.offlineMode
          ? (widget.isEn
              ? 'On-Device Deterministic Engine (Offline)'
              : 'Moteur Déterministe Local (Hors-ligne)')
          : (widget.isEn
              ? 'LabelIQ Hybrid Verification'
              : 'Vérification Hybride LabelIQ'),
    );
    widget.onScanCompleted(result);
  }

  String _defaultProductName() {
    switch (_mode) {
      case ScanMode.barcode:
        return widget.isEn ? 'Scanned Barcode Item' : 'Produit Code-barres';
      case ScanMode.label:
        return widget.isEn ? 'Scanned Ingredient Label' : 'Étiquette Analysée';
      case ScanMode.menu:
        return widget.isEn ? 'Translated Menu Dish' : 'Plat de Menu Traduit';
    }
  }

  String _modeLabel(ScanMode mode, bool isEn) {
    switch (mode) {
      case ScanMode.barcode:
        return isEn ? 'Barcode' : 'Code-barres';
      case ScanMode.label:
        return isEn ? 'Label' : 'Étiquette';
      case ScanMode.menu:
        return 'Menu 40+';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEn = widget.isEn;
    final List<HealthProfile> activeProfiles =
        widget.profiles.where((HealthProfile p) => p.active).toList();
    final int monitoredCount =
        LabelIqSafetyEngine.countMonitoredSubstances(widget.profiles);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: <Widget>[
        _buildStatusRow(isEn, activeProfiles, monitoredCount),
        const SizedBox(height: 16),
        Text(
          isEn
              ? 'Instant safety verdict\nfor your whole table.'
              : 'Verdict de sécurité instantané\npour toute la famille.',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.55,
            height: 1.16,
            color: LabelIqColors.forest,
          ),
        ),
        const SizedBox(height: 14),
        _buildModeSwitcher(isEn),
        const SizedBox(height: 16),
        _buildScannerComposerCard(isEn),
        const SizedBox(height: 22),
        Row(
          children: <Widget>[
            Text(
              isEn ? 'REAL-LIFE SCENARIOS' : 'SCÉNARIOS RÉELS (1 CLIC)',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: LabelIqColors.subtleInk,
              ),
            ),
            const Spacer(),
            Text(
              '${sampleScans.length} ${isEn ? 'presets' : 'démos'}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: LabelIqColors.mutedInk,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...sampleScanPresets.map(
          (SampleScanPreset preset) => _buildScenarioCard(preset, isEn),
        ),
      ],
    );
  }

  Widget _buildStatusRow(
    bool isEn,
    List<HealthProfile> activeProfiles,
    int monitoredCount,
  ) {
    final String activeNames = activeProfiles.isEmpty
        ? (isEn ? 'No active profile' : 'Aucun profil actif')
        : activeProfiles.map((HealthProfile p) => p.name).join(' · ');

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        InkWell(
          onTap: widget.onOpenFamilyTab,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: LabelIqColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: LabelIqColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: LabelIqColors.safeInk,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$activeNames ($monitoredCount)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: LabelIqColors.forest,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: LabelIqColors.mutedInk,
                ),
              ],
            ),
          ),
        ),
        InkWell(
          onTap: widget.onToggleOffline,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: widget.offlineMode
                  ? LabelIqColors.safeBg
                  : LabelIqColors.linen,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: widget.offlineMode
                    ? LabelIqColors.safeBorder
                    : LabelIqColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  widget.offlineMode
                      ? Icons.offline_bolt_rounded
                      : Icons.cloud_done_outlined,
                  size: 14,
                  color: widget.offlineMode
                      ? LabelIqColors.safeInk
                      : LabelIqColors.mutedInk,
                ),
                const SizedBox(width: 5),
                Text(
                  widget.offlineMode
                      ? (isEn ? 'Offline On' : 'Hors-ligne')
                      : (isEn ? 'Online' : 'En ligne'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: widget.offlineMode
                        ? LabelIqColors.safeInk
                        : LabelIqColors.mutedInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeSwitcher(bool isEn) {
    const List<ScanMode> modes = <ScanMode>[
      ScanMode.barcode,
      ScanMode.label,
      ScanMode.menu,
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: LabelIqColors.linen,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LabelIqColors.border),
      ),
      child: Row(
        children: modes.map((ScanMode mode) {
          final bool selected = mode == _mode;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _mode = mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? LabelIqColors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: selected
                      ? Border.all(color: LabelIqColors.border)
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      _modeIcon(mode),
                      size: 15,
                      color: selected
                          ? LabelIqColors.botanical
                          : LabelIqColors.mutedInk,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _modeLabel(mode, isEn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? LabelIqColors.forest
                              : LabelIqColors.mutedInk,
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

  Widget _buildScannerComposerCard(bool isEn) {
    final String hint = switch (_mode) {
      ScanMode.barcode => isEn
          ? 'Paste barcode ingredients (e.g. Wheat flour, E1105, may contain peanuts...)'
          : 'Collez les ingrédients du produit (ex. Farine de blé, E1105, traces d’arachide…)',
      ScanMode.label => isEn
          ? 'Paste food or INCI label (e.g. Aqua, Retinyl Palmitate, Parfum, Linalool...)'
          : 'Collez une étiquette alimentaire ou INCI (ex. Aqua, Retinyl Palmitate, Parfum…)',
      ScanMode.menu => isEn
          ? 'Paste foreign menu text (e.g. Tempura udon, shrimp dashi, sesame oil...)'
          : 'Collez un menu étranger (ex. Tempura udon, dashi crevette, huile de sésame…)',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LabelIqColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LabelIqColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(_modeIcon(_mode), size: 18, color: LabelIqColors.botanical),
              const SizedBox(width: 8),
              Text(
                isEn ? 'Live Ingredient Inspector' : 'Analyseur d’Ingrédients',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: LabelIqColors.forest,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: LabelIqColors.linen,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Fail-Safe ≥85%',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: LabelIqColors.mutedInk,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _productController,
            decoration: InputDecoration(
              hintText: isEn
                  ? 'Product or dish name (optional)'
                  : 'Nom du produit ou plat (optionnel)',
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
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        _simulateLowOcr
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 18,
                        color: _simulateLowOcr
                            ? LabelIqColors.amberInk
                            : LabelIqColors.subtleInk,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          isEn
                              ? 'Test blurry OCR (68%)'
                              : 'Tester OCR flou (68 %)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: LabelIqColors.mutedInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: _runCustomScan,
                icon: const Icon(Icons.shield_outlined, size: 17),
                label: Text(isEn ? 'Analyze' : 'Analyser'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioCard(SampleScanPreset preset, bool isEn) {
    final ScanResult liveResult = preset.evaluateFor(widget.profiles);
    final Color badgeBg;
    final Color badgeInk;
    final String badgeLabel;
    switch (liveResult.overallVerdict) {
      case VerdictLevel.safe:
        badgeBg = LabelIqColors.safeBg;
        badgeInk = LabelIqColors.safeInk;
        badgeLabel = isEn ? 'SAFE' : 'SÛR';
      case VerdictLevel.caution:
        badgeBg = LabelIqColors.amberBg;
        badgeInk = LabelIqColors.amberInk;
        badgeLabel = isEn ? 'CAUTION' : 'PRUDENCE';
      case VerdictLevel.danger:
        badgeBg = LabelIqColors.dangerBg;
        badgeInk = LabelIqColors.dangerInk;
        badgeLabel = isEn ? 'DANGER' : 'DANGER';
      case VerdictLevel.unverified:
        badgeBg = LabelIqColors.amberBg;
        badgeInk = LabelIqColors.amberInk;
        badgeLabel = isEn ? 'CHECK' : 'INCERTAIN';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => widget.onScanCompleted(liveResult),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: LabelIqColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LabelIqColors.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: LabelIqColors.linen,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: LabelIqColors.border),
                ),
                child: Icon(
                  _modeIcon(preset.mode),
                  size: 20,
                  color: LabelIqColors.botanical,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      preset.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: LabelIqColors.forest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preset.subtitle,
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
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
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
