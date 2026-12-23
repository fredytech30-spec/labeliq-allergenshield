import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/labeliq_theme.dart';
import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import '../services/safety_engine.dart';

/// Triggers differentiated tactile feedback matching the clinical severity of
/// [level] (`heavyImpact` for DANGER, `mediumImpact` for CAUTION/UNVERIFIED/SAFE).
Future<void> triggerVerdictHaptic(VerdictLevel level) {
  switch (level) {
    case VerdictLevel.danger:
      return HapticFeedback.heavyImpact();
    case VerdictLevel.caution:
    case VerdictLevel.unverified:
    case VerdictLevel.safe:
      return HapticFeedback.mediumImpact();
  }
}

/// Displays the deterministic Fail-Safe verdict modal sheet for a [ScanResult].
Future<void> showVerdictSheet(
  BuildContext context,
  ScanResult result, {
  required bool isEn,
  required VoidCallback onOpenAllergyCard,
}) {
  final LabelIqPalette liq = context.liq;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: liq.canvas,
    builder: (BuildContext sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        expand: false,
        builder: (BuildContext context, ScrollController scrollController) {
          return VerdictSheetBody(
            result: result,
            isEn: isEn,
            scrollController: scrollController,
            onOpenAllergyCard: () {
              Navigator.of(sheetContext).pop();
              onOpenAllergyCard();
            },
          );
        },
      );
    },
  );
}

/// Animated, colorblind-safe verdict sheet content with differentiated
/// haptic feedback, geometric badge reveal, and [OcrConfidenceGauge].
class VerdictSheetBody extends StatefulWidget {
  const VerdictSheetBody({
    super.key,
    required this.result,
    required this.isEn,
    required this.scrollController,
    required this.onOpenAllergyCard,
  });

  final ScanResult result;
  final bool isEn;
  final ScrollController scrollController;
  final VoidCallback onOpenAllergyCard;

  @override
  State<VerdictSheetBody> createState() => _VerdictSheetBodyState();
}

class _VerdictSheetBodyState extends State<VerdictSheetBody>
    with SingleTickerProviderStateMixin {
  static const Duration _revealDuration = Duration(milliseconds: 210);

  late final AnimationController _revealController;
  late final Animation<double> _badgeScale;
  late final Animation<double> _contentOpacity;
  late final Animation<Offset> _contentSlide;
  bool _choreographyInitialized = false;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: _revealDuration,
    );
    _badgeScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: Curves.easeOutBack,
      ),
    );
    _contentOpacity = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.0, 0.78, curve: Curves.easeOut),
    );
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: Curves.easeOutCubic,
      ),
    );
    unawaited(triggerVerdictHaptic(widget.result.overallVerdict));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!_choreographyInitialized) {
      _choreographyInitialized = true;
      if (disableAnimations) {
        _revealController.duration = Duration.zero;
        _revealController.value = 1.0;
      } else {
        _revealController.duration = _revealDuration;
        _revealController.forward(from: 0.0);
      }
    } else if (disableAnimations && _revealController.value < 1.0) {
      _revealController.duration = Duration.zero;
      _revealController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant VerdictSheetBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.id != widget.result.id ||
        oldWidget.result.overallVerdict != widget.result.overallVerdict) {
      unawaited(triggerVerdictHaptic(widget.result.overallVerdict));
      if (MediaQuery.disableAnimationsOf(context)) {
        _revealController.duration = Duration.zero;
        _revealController.value = 1.0;
      } else {
        _revealController.duration = _revealDuration;
        _revealController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LabelIqPalette liq = context.liq;
    final ScanResult result = widget.result;
    final bool isEn = widget.isEn;
    final _VerdictPalette palette = _paletteFor(result.overallVerdict, isEn, liq);

    final List<({String member, TriggeredRule rule})> allTriggers =
        <({String member, TriggeredRule rule})>[];
    for (final ProfileVerdict pv in result.profileVerdicts) {
      for (final TriggeredRule rule in pv.triggers) {
        allTriggers.add((member: pv.profileName, rule: rule));
      }
    }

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
              _buildVerdictHero(context, palette, liq),
              const SizedBox(height: 16),
              FadeTransition(
                opacity: _contentOpacity,
                child: SlideTransition(
                  position: _contentSlide,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildProductMetaCard(liq),
                      const SizedBox(height: 16),
                      _buildFamilyBreakdown(liq),
                      if (allTriggers.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 18),
                        _sectionEyebrow(
                          isEn ? 'DETECTED TRIGGERS' : 'DÉCLENCHEURS DÉTECTÉS',
                          liq,
                        ),
                        const SizedBox(height: 10),
                        ...allTriggers.map(
                          (({String member, TriggeredRule rule}) entry) =>
                              _buildTriggerCard(entry, liq),
                        ),
                      ],
                      if (result.translatedText != null &&
                          result.translatedText!.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 18),
                        _buildTranslationCard(liq),
                      ],
                      if (result.alternatives.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 18),
                        _sectionEyebrow(
                          isEn
                              ? 'SAFER ALTERNATIVES'
                              : 'ALTERNATIVES PLUS SÛRES',
                          liq,
                        ),
                        const SizedBox(height: 10),
                        ...result.alternatives.map(
                          (SafeAlternative alt) =>
                              _buildAlternativeCard(alt, liq),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                unawaited(HapticFeedback.mediumImpact());
                                unawaited(_copyShareAlert(context));
                              },
                              icon: const Icon(Icons.ios_share_rounded, size: 17),
                              label: Text(
                                isEn ? 'Share Alert' : 'Partager Alerte',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                unawaited(HapticFeedback.selectionClick());
                                widget.onOpenAllergyCard();
                              },
                              icon: const Icon(Icons.translate_rounded, size: 17),
                              label: Text(
                                isEn ? 'Allergy Card' : 'Carte Allergies',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildDisclaimer(liq),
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

  Widget _buildVerdictHero(
    BuildContext context,
    _VerdictPalette palette,
    LabelIqPalette liq,
  ) {
    final ScanResult result = widget.result;
    final int confidencePct = (result.ocrConfidence.clamp(0.0, 1.0) * 100).round();
    final bool failSafeTriggered =
        result.ocrConfidence < LabelIqSafetyEngine.minSafeOcrConfidence;
    final Color gaugeAccent = failSafeTriggered ? liq.amberInk : palette.ink;

    return Semantics(
      liveRegion: true,
      label: '${palette.label}. OCR $confidencePct%. ${palette.subtitle}',
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.border, width: 1.2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            FadeTransition(
              opacity: _contentOpacity,
              child: ScaleTransition(
                scale: _badgeScale,
                child: VerdictGeometryBadge(
                  level: result.overallVerdict,
                  fillColor: palette.ink,
                  iconColor: liq.onBrandPrimary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    palette.label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: palette.ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    palette.subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: palette.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedBuilder(
              animation: _revealController,
              builder: (BuildContext context, Widget? child) {
                return OcrConfidenceGauge(
                  confidence: result.ocrConfidence,
                  progress: _revealController.value,
                  accentColor: gaugeAccent,
                  trackColor: palette.border,
                  surfaceColor: liq.surface,
                  inkColor: palette.ink,
                  isEn: widget.isEn,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductMetaCard(LabelIqPalette liq) {
    final ScanResult result = widget.result;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            result.productName,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: liq.inkPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${result.brand} · ${result.category} · ${result.detectedLang}',
            style: TextStyle(
              fontSize: 12,
              color: liq.inkSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Source : ${result.source}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: liq.inkSubtle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyBreakdown(LabelIqPalette liq) {
    final bool isEn = widget.isEn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionEyebrow(
          isEn ? 'FAMILY VERDICT BREAKDOWN' : 'VERDICT PAR MEMBRE',
          liq,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.result.profileVerdicts.map((ProfileVerdict pv) {
            final _VerdictPalette p = _paletteFor(pv.verdict, isEn, liq);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: p.bg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(p.smallIcon, size: 15, color: p.ink),
                  const SizedBox(width: 6),
                  Text(
                    '${pv.profileName} · ${p.shortTag}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
            );
          }).toList(growable: false),
        ),
      ],
    );
  }

  Widget _buildTriggerCard(
    ({String member, TriggeredRule rule}) entry,
    LabelIqPalette liq,
  ) {
    final bool isDanger = entry.rule.isDanger;
    final Color bg = isDanger ? liq.dangerBg : liq.amberBg;
    final Color ink = isDanger ? liq.dangerInk : liq.amberInk;
    final Color border = isDanger ? liq.dangerBorder : liq.amberBorder;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.member,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.rule.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: liq.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: liq.surfaceAlt,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${widget.isEn ? 'Matched' : 'Détecté'} : "${entry.rule.matchedIngredient}"',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: liq.inkPrimary,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            entry.rule.explanation,
            style: TextStyle(
              fontSize: 13,
              height: 1.42,
              color: liq.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranslationCard(LabelIqPalette liq) {
    final ScanResult result = widget.result;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liq.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionEyebrow(
            widget.isEn
                ? 'ORIGINAL & TRANSLATED TEXT'
                : 'TEXTE ORIGINAL & TRADUIT',
            liq,
          ),
          const SizedBox(height: 8),
          Text(
            result.rawText,
            style: TextStyle(
              fontSize: 12,
              color: liq.inkSecondary,
              height: 1.4,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(),
          ),
          Text(
            result.translatedText!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: liq.inkPrimary,
              height: 1.42,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlternativeCard(SafeAlternative alt, LabelIqPalette liq) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: liq.safeBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: liq.safeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.check_rounded,
              color: liq.safeInk,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  alt.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: liq.inkPrimary,
                  ),
                ),
                Text(
                  alt.brand,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: liq.safeInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alt.reason,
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

  Widget _buildDisclaimer(LabelIqPalette liq) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: liq.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: liq.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: liq.inkSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.isEn
                  ? 'Informational tool only — not a medical device. Always verify physical product packaging and consult a physician for severe allergies or prescriptions.'
                  : 'Outil d’aide informatif uniquement — ne constitue pas un dispositif médical. Vérifiez toujours l’emballage physique et consultez un médecin en cas d’allergie sévère.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: liq.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyShareAlert(BuildContext context) async {
    final ScanResult result = widget.result;
    final StringBuffer buffer = StringBuffer()
      ..writeln(
        'LabelIQ Safety Alert — ${result.productName} (${result.brand})',
      )
      ..writeln('Verdict: ${result.overallVerdict.name.toUpperCase()}');
    for (final ProfileVerdict pv in result.profileVerdicts) {
      final String detail = pv.triggers.isEmpty
          ? pv.verdict.name.toUpperCase()
          : pv.triggers
              .map((TriggeredRule t) => '${t.label} [${t.matchedIngredient}]')
              .join(', ');
      buffer.writeln('- ${pv.profileName}: $detail');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEn
                ? 'Family alert copied to clipboard.'
                : 'Alerte famille copiée dans le presse-papiers.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
}

/// Precision radial OCR confidence gauge (`CustomPainter`) displaying the
/// 85% Fail-Safe threshold tick and tabular percentage readout.
class OcrConfidenceGauge extends StatelessWidget {
  const OcrConfidenceGauge({
    super.key,
    required this.confidence,
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.surfaceColor,
    required this.inkColor,
    required this.isEn,
  });

  final double confidence;
  final double progress;
  final Color accentColor;
  final Color trackColor;
  final Color surfaceColor;
  final Color inkColor;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    final double clampedConfidence = confidence.clamp(0.0, 1.0);
    final double clampedProgress = progress.clamp(0.0, 1.0);
    final int confidencePct = (clampedConfidence * 100).round();
    final bool isFailSafe =
        clampedConfidence < LabelIqSafetyEngine.minSafeOcrConfidence;
    final String statusLabel = isFailSafe
        ? (isEn ? 'OCR <85%' : 'OCR <85%')
        : 'OCR';

    return Semantics(
      label: 'OCR $confidencePct%',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: trackColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 50,
              height: 50,
              child: CustomPaint(
                painter: OcrGaugePainter(
                  confidence: clampedConfidence,
                  progress: clampedProgress,
                  threshold: LabelIqSafetyEngine.minSafeOcrConfidence,
                  accentColor: accentColor,
                  trackColor: trackColor,
                ),
                child: Center(
                  child: Text(
                    '$confidencePct%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: inkColor,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              statusLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: inkColor,
                fontFeatures: const <FontFeature>[
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter rendering a 270-degree OCR confidence arc and the 85%
/// Fail-Safe threshold marker.
class OcrGaugePainter extends CustomPainter {
  const OcrGaugePainter({
    required this.confidence,
    required this.progress,
    required this.threshold,
    required this.accentColor,
    required this.trackColor,
  });

  final double confidence;
  final double progress;
  final double threshold;
  final Color accentColor;
  final Color trackColor;

  static const double _startAngle = 3 * math.pi / 4; // 135 deg
  static const double _totalSweep = 3 * math.pi / 2; // 270 deg

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    const double strokeWidth = 5.0;
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, _startAngle, _totalSweep, false, trackPaint);

    final double activeFraction = (confidence * progress).clamp(0.0, 1.0);
    if (activeFraction > 0) {
      final Paint valuePaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        arcRect,
        _startAngle,
        _totalSweep * activeFraction,
        false,
        valuePaint,
      );
    }

    // Fail-Safe threshold tick at 85%
    final double thresholdAngle =
        _startAngle + (_totalSweep * threshold.clamp(0.0, 1.0));
    final double innerR = radius - strokeWidth * 0.75;
    final double outerR = radius + strokeWidth * 0.75;
    final Offset tickStart = Offset(
      center.dx + innerR * math.cos(thresholdAngle),
      center.dy + innerR * math.sin(thresholdAngle),
    );
    final Offset tickEnd = Offset(
      center.dx + outerR * math.cos(thresholdAngle),
      center.dy + outerR * math.sin(thresholdAngle),
    );
    final Paint tickPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(tickStart, tickEnd, tickPaint);
  }

  @override
  bool shouldRepaint(covariant OcrGaugePainter oldDelegate) {
    return oldDelegate.confidence != confidence ||
        oldDelegate.progress != progress ||
        oldDelegate.threshold != threshold ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class _VerdictPalette {
  const _VerdictPalette({
    required this.bg,
    required this.ink,
    required this.border,
    required this.label,
    required this.shortTag,
    required this.subtitle,
    required this.smallIcon,
  });

  final Color bg;
  final Color ink;
  final Color border;
  final String label;
  final String shortTag;
  final String subtitle;
  final IconData smallIcon;
}

_VerdictPalette _paletteFor(
  VerdictLevel level,
  bool isEn,
  LabelIqPalette liq,
) {
  switch (level) {
    case VerdictLevel.safe:
      return _VerdictPalette(
        bg: liq.safeBg,
        ink: liq.safeInk,
        border: liq.safeBorder,
        label: isEn ? 'SAFE FOR FAMILY' : 'SÛR POUR LA FAMILLE',
        shortTag: isEn ? 'Safe' : 'Sûr',
        subtitle: isEn
            ? 'No monitored allergens, INCI triggers, or drug interactions found.'
            : 'Aucun allergène, irritant INCI ou interaction détecté.',
        smallIcon: Icons.verified_user_rounded,
      );
    case VerdictLevel.caution:
      return _VerdictPalette(
        bg: liq.amberBg,
        ink: liq.amberInk,
        border: liq.amberBorder,
        label: isEn ? 'CAUTION ADVISED' : 'PRUDENCE REQUISE',
        shortTag: isEn ? 'Caution' : 'Prudence',
        subtitle: isEn
            ? 'Contains potential sensitizers, traces, or moderate watch ingredients.'
            : 'Contient des traces, sensibilisants ou ingrédients à surveiller.',
        smallIcon: Icons.warning_amber_rounded,
      );
    case VerdictLevel.danger:
      return _VerdictPalette(
        bg: liq.dangerBg,
        ink: liq.dangerInk,
        border: liq.dangerBorder,
        label: isEn ? 'DO NOT USE / AVOID' : 'DANGER — À ÉVITER',
        shortTag: isEn ? 'Avoid' : 'Danger',
        subtitle: isEn
            ? 'Direct allergen, strict trace, pregnancy, or medication conflict detected.'
            : 'Allergène direct, trace stricte, risque grossesse ou interaction détectée.',
        smallIcon: Icons.dangerous_rounded,
      );
    case VerdictLevel.unverified:
      return _VerdictPalette(
        bg: liq.amberBg,
        ink: liq.amberInk,
        border: liq.amberBorder,
        label: isEn ? 'UNVERIFIED — CHECK LABEL' : 'NON VÉRIFIÉ — CONTRÔLER',
        shortTag: isEn ? 'Unverified' : 'Incertain',
        subtitle: isEn
            ? 'Fail-Safe active: OCR confidence below 85% or ingredients incomplete.'
            : 'Fail-Safe actif : confiance OCR < 85 % ou liste d’ingrédients incomplète.',
        smallIcon: Icons.help_outline_rounded,
      );
  }
}

/// Colorblind-safe geometric emblem paired with verdict semantics:
/// Green Shield (safe), Amber Triangle (caution/unverified), Red Octagon (danger).
class VerdictGeometryBadge extends StatelessWidget {
  const VerdictGeometryBadge({
    super.key,
    required this.level,
    required this.fillColor,
    required this.iconColor,
  });

  final VerdictLevel level;
  final Color fillColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final CustomPainter painter;
    final IconData icon;
    switch (level) {
      case VerdictLevel.safe:
        painter = ShieldBadgePainter(color: fillColor);
        icon = Icons.check_rounded;
      case VerdictLevel.caution:
        painter = TriangleBadgePainter(color: fillColor);
        icon = Icons.priority_high_rounded;
      case VerdictLevel.unverified:
        painter = TriangleBadgePainter(color: fillColor);
        icon = Icons.question_mark_rounded;
      case VerdictLevel.danger:
        painter = OctagonBadgePainter(color: fillColor);
        icon = Icons.close_rounded;
    }

    return SizedBox(
      width: 48,
      height: 48,
      child: CustomPaint(
        painter: painter,
        child: Center(
          child: Padding(
            padding: level == VerdictLevel.caution ||
                    level == VerdictLevel.unverified
                ? const EdgeInsets.only(top: 8)
                : EdgeInsets.zero,
            child: Icon(
              icon,
              color: iconColor,
              size: level == VerdictLevel.caution ||
                      level == VerdictLevel.unverified
                  ? 21
                  : 24,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shield silhouette painter for [VerdictLevel.safe].
class ShieldBadgePainter extends CustomPainter {
  const ShieldBadgePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final double w = size.width;
    final double h = size.height;
    final Path path = Path()
      ..moveTo(w * 0.50, h * 0.04)
      ..lineTo(w * 0.90, h * 0.20)
      ..lineTo(w * 0.90, h * 0.50)
      ..cubicTo(w * 0.90, h * 0.74, w * 0.68, h * 0.89, w * 0.50, h * 0.96)
      ..cubicTo(w * 0.32, h * 0.89, w * 0.10, h * 0.74, w * 0.10, h * 0.50)
      ..lineTo(w * 0.10, h * 0.20)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ShieldBadgePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Rounded warning triangle painter for [VerdictLevel.caution] and
/// [VerdictLevel.unverified].
class TriangleBadgePainter extends CustomPainter {
  const TriangleBadgePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final Paint joinPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;
    final Path path = Path()
      ..moveTo(w * 0.50, h * 0.12)
      ..lineTo(w * 0.90, h * 0.84)
      ..lineTo(w * 0.10, h * 0.84)
      ..close();

    canvas.drawPath(path, joinPaint);
    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant TriangleBadgePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Octagon stop-sign painter for [VerdictLevel.danger].
class OctagonBadgePainter extends CustomPainter {
  const OctagonBadgePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final Path path = Path();
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    final double r = math.min(cx, cy);
    for (int i = 0; i < 8; i++) {
      final double angle = (math.pi / 8) + (i * math.pi / 4);
      final double x = cx + r * math.cos(angle);
      final double y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant OctagonBadgePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 5-language translatable restaurant waiter allergy card (`FR`, `EN`, `JA`, `ES`, `DE`).
Future<void> showAllergyCardDialog(
  BuildContext context,
  List<HealthProfile> profiles,
) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _AllergyCardDialog(profiles: profiles);
    },
  );
}

class _AllergyCardDialog extends StatefulWidget {
  const _AllergyCardDialog({required this.profiles});

  final List<HealthProfile> profiles;

  @override
  State<_AllergyCardDialog> createState() => _AllergyCardDialogState();
}

class _AllergyCardDialogState extends State<_AllergyCardDialog> {
  static const List<String> _langs = <String>['FR', 'EN', 'JA', 'ES', 'DE'];
  String _lang = 'JA';

  static const Map<String, Map<String, String>> _copy =
      <String, Map<String, String>>{
    'FR': <String, String>{
      'title': 'CARTE ALLERGIES RESTAURANT',
      'headline':
          'Bonjour, un membre de notre table souffre d’allergies sévères.',
      'body':
          'Merci de vérifier que nos plats ne contiennent AUCUN de ces ingrédients ni huile/bouillon dérivé :',
      'strict':
          'Attention : même des traces ou ustensiles partagés peuvent provoquer une réaction.',
      'thanks': 'Merci beaucoup pour votre vigilance.',
    },
    'EN': <String, String>{
      'title': 'RESTAURANT ALLERGY CARD',
      'headline': 'Hello, someone at our table has severe food allergies.',
      'body':
          'Please confirm our dishes contain NONE of these ingredients, oils, or broths:',
      'strict':
          'Strict note: cross-contamination or shared fryers/utensils can trigger a reaction.',
      'thanks': 'Thank you very much for keeping us safe.',
    },
    'JA': <String, String>{
      'title': 'アレルギー対応カード',
      'headline': 'こんにちは。重い食物アレルギーがあります。',
      'body': '以下の食材・出汁（だし）・油を含まない料理か確認していただけますか：',
      'strict': 'ご注意：微量の混入や同じ調理器具・揚げ油でも症状が出ることがあります。',
      'thanks': 'ご配慮いただきありがとうございます。',
    },
    'ES': <String, String>{
      'title': 'TARJETA DE ALERGIAS',
      'headline': 'Hola, una persona en nuestra mesa tiene alergias graves.',
      'body':
          'Por favor confirme que los platos no contienen NINGUNO de estos ingredientes ni aceites:',
      'strict':
          'Importante: las trazas o utensilios compartidos también pueden causar una reacción.',
      'thanks': 'Muchas gracias por su ayuda.',
    },
    'DE': <String, String>{
      'title': 'ALLERGIE-KARTE FÜR RESTAURANTS',
      'headline': 'Hallo, an unserem Tisch bestehen schwere Allergien.',
      'body':
          'Bitte prüfen Sie, dass unsere Gerichte KEINE der folgenden Zutaten oder Öle enthalten:',
      'strict':
          'Wichtig: Auch Spuren oder gemeinsam genutzte Kochutensilien können eine Reaktion auslösen.',
      'thanks': 'Vielen Dank für Ihre Sorgfalt.',
    },
  };

  static const Map<String, Map<String, String>> _allergenNames =
      <String, Map<String, String>>{
    'peanut': <String, String>{
      'FR': 'Arachides / Cacahuètes',
      'EN': 'Peanuts',
      'JA': '落花生（ピーナッツ）',
      'ES': 'Cacahuetes / Maní',
      'DE': 'Erdnüsse',
    },
    'milk': <String, String>{
      'FR': 'Lait / Produits laitiers',
      'EN': 'Milk / Dairy',
      'JA': '乳・乳製品',
      'ES': 'Leche / Lácteos',
      'DE': 'Milch / Milchprodukte',
    },
    'egg': <String, String>{
      'FR': 'Œufs',
      'EN': 'Eggs',
      'JA': '卵（たまご）',
      'ES': 'Huevos',
      'DE': 'Eier',
    },
    'soy': <String, String>{
      'FR': 'Soja',
      'EN': 'Soy',
      'JA': '大豆（醤油・味噌）',
      'ES': 'Soja',
      'DE': 'Soja',
    },
    'gluten': <String, String>{
      'FR': 'Gluten / Blé',
      'EN': 'Gluten / Wheat',
      'JA': '小麦・グルテン',
      'ES': 'Gluten / Trigo',
      'DE': 'Gluten / Weizen',
    },
    'tree_nuts': <String, String>{
      'FR': 'Fruits à coque',
      'EN': 'Tree Nuts',
      'JA': 'ナッツ類',
      'ES': 'Frutos secos',
      'DE': 'Schalenfrüchte / Nüsse',
    },
    'crustaceans': <String, String>{
      'FR': 'Crustacés / Crevettes',
      'EN': 'Shellfish / Shrimp',
      'JA': '甲殻類（えび・かに）',
      'ES': 'Mariscos / Crustáceos',
      'DE': 'Krebstiere / Garnelen',
    },
    'sesame': <String, String>{
      'FR': 'Sésame',
      'EN': 'Sesame',
      'JA': 'ごま（胡麻）',
      'ES': 'Sésamo',
      'DE': 'Sesam',
    },
  };

  @override
  Widget build(BuildContext context) {
    final LabelIqPalette liq = context.liq;
    final List<HealthProfile> active =
        widget.profiles.where((HealthProfile p) => p.active).toList();
    final Set<String> activeAllergens = <String>{
      for (final HealthProfile p in active) ...p.allergens,
    };
    final bool hasStrictTraces = active.any((HealthProfile p) => p.strictTraces);
    final Map<String, String> t = _copy[_lang]!;

    final List<String> translatedAllergens = activeAllergens.isEmpty
        ? <String>[
            _allergenNames['peanut']![_lang]!,
            _allergenNames['egg']![_lang]!,
          ]
        : activeAllergens.map((String id) {
            return _allergenNames[id]?[_lang] ??
                ruleDefinitionById[id]?.label ??
                id;
          }).toList(growable: false);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      t['title']!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: liq.dangerInk,
                      ),
                    ),
                  ),
                  IconButton(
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
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _langs.map((String code) {
                  final bool selected = code == _lang;
                  return ChoiceChip(
                    label: Text(code),
                    selected: selected,
                    onSelected: (_) {
                      unawaited(HapticFeedback.selectionClick());
                      setState(() => _lang = code);
                    },
                    selectedColor: liq.brandPrimary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? liq.onBrandPrimary : liq.inkPrimary,
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: liq.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: liq.dangerBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t['headline']!,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: liq.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t['body']!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: liq.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: translatedAllergens.map((String item) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: liq.dangerBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: liq.dangerBorder,
                            ),
                          ),
                          child: Text(
                            item,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: liq.dangerInk,
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                    if (hasStrictTraces) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: liq.amberBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: liq.amberBorder),
                        ),
                        child: Text(
                          t['strict']!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: liq.amberInk,
                            height: 1.38,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      t['thanks']!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: liq.brandPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    unawaited(HapticFeedback.mediumImpact());
                    final String text =
                        '${t['headline']!}\n${t['body']!}\n- ${translatedAllergens.join('\n- ')}\n${t['thanks']!}';
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Allergy card ($_lang) copied.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text('Copy ($_lang)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
