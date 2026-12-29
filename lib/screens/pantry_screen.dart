import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../models/labeliq_models.dart';
import '../services/safety_engine.dart';
import 'verdict_sheet.dart';

/// Verified Safe Pantry workspace displaying saved family-safe favorites,
/// dynamic re-evaluation alerts when household profiles change, and clipboard
/// sharing of safe items.
class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final LabelIqController ctrl = context.labelIq;
    final LabelIqController ctrlRead = context.labelIqRead;
    final AppL10n l10n = ctrl.l10n;
    final LabelIqPalette liq = context.liq;

    final List<PantryItem> items = ctrl.pantryItems;
    final List<PantryItem> safeItems = items
        .where((PantryItem item) => item.currentVerdict == VerdictLevel.safe)
        .toList(growable: false);
    final int alertCount = ctrl.pantryAlertCount;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.pantryTitle,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: liq.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.pantrySubtitle,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: liq.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (items.isNotEmpty) ...<Widget>[
              const SizedBox(width: 12),
              _PantryCountPill(
                safeCount: safeItems.length,
                totalCount: items.length,
                liq: liq,
              ),
            ],
          ],
        ),
        if (alertCount > 0) ...<Widget>[
          const SizedBox(height: 14),
          _buildReevaluationBanner(
            alertCount: alertCount,
            l10n: l10n,
            liq: liq,
          ),
        ],
        const SizedBox(height: 16),
        if (items.isEmpty)
          _buildEmptyState(
            context: context,
            ctrlRead: ctrlRead,
            l10n: l10n,
            liq: liq,
          )
        else ...<Widget>[
          if (safeItems.isNotEmpty) ...<Widget>[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  unawaited(HapticFeedback.mediumImpact());
                  unawaited(_shareSafeList(context, safeItems, l10n));
                },
                icon: const Icon(Icons.ios_share_rounded, size: 17),
                label: Text(
                  '${l10n.pantryShareCta} (${safeItems.length})',
                  style: const TextStyle(
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          ...items.map(
            (PantryItem item) => _buildPantryCard(
              context: context,
              item: item,
              ctrl: ctrl,
              ctrlRead: ctrlRead,
              l10n: l10n,
              liq: liq,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReevaluationBanner({
    required int alertCount,
    required AppL10n l10n,
    required LabelIqPalette liq,
  }) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: liq.dangerBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: liq.dangerBorder),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.sync_problem_rounded,
              size: 20,
              color: liq.dangerInk,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.pantryAlertSummary(alertCount),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: liq.dangerInk,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: liq.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: liq.dangerBorder),
              ),
              child: Text(
                l10n.pantryReevaluatedBadge,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: liq.dangerInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required BuildContext context,
    required LabelIqController ctrlRead,
    required AppL10n l10n,
    required LabelIqPalette liq,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      decoration: BoxDecoration(
        color: liq.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: liq.border),
      ),
      child: Column(
        children: <Widget>[
          PantryEmptyIllustration(liq: liq),
          const SizedBox(height: 18),
          Text(
            l10n.pantryEmptyTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: liq.inkPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.pantryEmptySubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: liq.inkSecondary,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () {
              unawaited(HapticFeedback.selectionClick());
              ctrlRead.setTabIndex(0);
            },
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
            label: Text(l10n.navScanner),
          ),
        ],
      ),
    );
  }

  Widget _buildPantryCard({
    required BuildContext context,
    required PantryItem item,
    required LabelIqController ctrl,
    required LabelIqController ctrlRead,
    required AppL10n l10n,
    required LabelIqPalette liq,
  }) {
    final _PantryStatusVisual visual =
        _statusVisualFor(item.currentVerdict, l10n, liq);
    final int ocrPct = (item.ocrConfidence.clamp(0.0, 1.0) * 100).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          final ScanResult liveEvaluation =
              LabelIqSafetyEngine.evaluateIngredients(
            id: item.id,
            timestamp: item.savedAt,
            mode: ScanMode.label,
            productName: item.productName,
            brand: item.brand,
            category: item.category,
            rawText: item.rawText,
            translatedText: item.translatedText,
            ocrConfidence: item.ocrConfidence,
            profiles: ctrl.profiles,
            source: item.source,
          );
          showVerdictSheet(context, liveEvaluation);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: liq.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.currentVerdict == VerdictLevel.safe
                  ? liq.border
                  : visual.border,
              width: item.currentVerdict == VerdictLevel.safe ? 1.0 : 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  VerdictGeometryBadge(
                    level: item.currentVerdict,
                    fillColor: visual.ink,
                    iconColor: liq.onBrandPrimary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.productName,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: liq.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.brand} · ${item.category}',
                          style: TextStyle(
                            fontSize: 12,
                            color: liq.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.pantryRemoveCta,
                    onPressed: () {
                      unawaited(HapticFeedback.selectionClick());
                      ctrlRead.removeFromPantry(item.id);
                    },
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: liq.inkSecondary,
                      size: 20,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: visual.bg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: visual.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(visual.icon, size: 14, color: visual.ink),
                        const SizedBox(width: 5),
                        Text(
                          visual.label.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: visual.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.hasVerdictChanged)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: liq.amberBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: liq.amberBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.sync_rounded,
                            size: 14,
                            color: liq.amberInk,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${l10n.pantryReevaluatedBadge} · ${item.initialVerdict.name.toUpperCase()} → ${item.currentVerdict.name.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: liq.amberInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: liq.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: liq.border),
                    ),
                    child: Text(
                      l10n.ocrConfidenceLabel(ocrPct),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: liq.inkSecondary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (item.note != null && item.note!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  item.note!,
                  style: TextStyle(
                    fontSize: 12,
                    color: liq.inkSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareSafeList(
    BuildContext context,
    List<PantryItem> safeItems,
    AppL10n l10n,
  ) async {
    final StringBuffer buffer = StringBuffer()
      ..writeln('LabelIQ — ${l10n.pantryTitle} (${safeItems.length})');
    for (final PantryItem item in safeItems) {
      buffer.writeln('- ${item.productName} (${item.brand})');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.pantryShareCopied),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }
}

class _PantryCountPill extends StatelessWidget {
  const _PantryCountPill({
    required this.safeCount,
    required this.totalCount,
    required this.liq,
  });

  final int safeCount;
  final int totalCount;
  final LabelIqPalette liq;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: liq.safeBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: liq.safeBorder),
      ),
      child: Text(
        '$safeCount / $totalCount',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: liq.safeInk,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Minimalist botanical shelf illustration (`CustomPaint`) for the empty Safe
/// Pantry state, bound exclusively to [LabelIqPalette] tokens.
class PantryEmptyIllustration extends StatelessWidget {
  const PantryEmptyIllustration({super.key, required this.liq});

  final LabelIqPalette liq;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 112,
        height: 84,
        child: CustomPaint(
          painter: PantryEmptyShelfPainter(liq: liq),
        ),
      ),
    );
  }
}

/// CustomPainter drawing two apothecary pantry jars and a protective shield
/// emblem on a minimalist shelf.
class PantryEmptyShelfPainter extends CustomPainter {
  const PantryEmptyShelfPainter({required this.liq});

  final LabelIqPalette liq;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint shelfPaint = Paint()
      ..color = liq.strongBorder
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final Paint jarFill = Paint()
      ..color = liq.safeBg
      ..style = PaintingStyle.fill;

    final Paint jarStroke = Paint()
      ..color = liq.safeBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    final Paint lidPaint = Paint()
      ..color = liq.brandPrimary
      ..style = PaintingStyle.fill;

    final Paint accentJarFill = Paint()
      ..color = liq.surfaceAlt
      ..style = PaintingStyle.fill;

    final Paint accentJarStroke = Paint()
      ..color = liq.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    // Shelf line
    final double shelfY = size.height * 0.86;
    canvas.drawLine(
      Offset(size.width * 0.08, shelfY),
      Offset(size.width * 0.92, shelfY),
      shelfPaint,
    );

    // Left apothecary jar
    final RRect leftJar = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.18, size.height * 0.30, 26, 44),
      const Radius.circular(6),
    );
    canvas.drawRRect(leftJar, jarFill);
    canvas.drawRRect(leftJar, jarStroke);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.21, size.height * 0.20, 20, 8),
        const Radius.circular(3),
      ),
      lidPaint,
    );

    // Right tall jar
    final RRect rightJar = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.56, size.height * 0.24, 30, 50),
      const Radius.circular(7),
    );
    canvas.drawRRect(rightJar, accentJarFill);
    canvas.drawRRect(rightJar, accentJarStroke);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.60, size.height * 0.14, 22, 8),
        const Radius.circular(3),
      ),
      lidPaint,
    );

    // Minimalist check tick inside the left safe jar
    final Paint checkPaint = Paint()
      ..color = liq.safeInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Path checkPath = Path()
      ..moveTo(size.width * 0.24, size.height * 0.56)
      ..lineTo(size.width * 0.29, size.height * 0.62)
      ..lineTo(size.width * 0.36, size.height * 0.49);
    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant PantryEmptyShelfPainter oldDelegate) =>
      oldDelegate.liq != liq;
}

class _PantryStatusVisual {
  const _PantryStatusVisual({
    required this.bg,
    required this.ink,
    required this.border,
    required this.icon,
    required this.label,
  });

  final Color bg;
  final Color ink;
  final Color border;
  final IconData icon;
  final String label;
}

_PantryStatusVisual _statusVisualFor(
  VerdictLevel level,
  AppL10n l10n,
  LabelIqPalette liq,
) {
  switch (level) {
    case VerdictLevel.safe:
      return _PantryStatusVisual(
        bg: liq.safeBg,
        ink: liq.safeInk,
        border: liq.safeBorder,
        icon: Icons.verified_user_rounded,
        label: l10n.verdictSafeTag,
      );
    case VerdictLevel.caution:
      return _PantryStatusVisual(
        bg: liq.amberBg,
        ink: liq.amberInk,
        border: liq.amberBorder,
        icon: Icons.warning_amber_rounded,
        label: l10n.verdictCautionTag,
      );
    case VerdictLevel.danger:
      return _PantryStatusVisual(
        bg: liq.dangerBg,
        ink: liq.dangerInk,
        border: liq.dangerBorder,
        icon: Icons.dangerous_rounded,
        label: l10n.verdictDangerTag,
      );
    case VerdictLevel.unverified:
      return _PantryStatusVisual(
        bg: liq.amberBg,
        ink: liq.amberInk,
        border: liq.amberBorder,
        icon: Icons.help_outline_rounded,
        label: l10n.verdictUnverifiedTag,
      );
  }
}
