import 'package:flutter/material.dart';

import '../core/l10n/app_l10n.dart';
import '../core/state/labeliq_controller.dart';
import '../core/theme/labeliq_theme.dart';
import '../models/labeliq_models.dart';

/// Immutable calendar-day telemetry bucket used by [WeeklySerenitySummary] and
/// [WeeklySerenityChartPainter].
@immutable
class DailySerenityBucket {
  const DailySerenityBucket({
    required this.day,
    required this.safeCount,
    required this.cautionCount,
    required this.dangerCount,
  });

  final DateTime day;
  final int safeCount;
  final int cautionCount;
  final int dangerCount;

  int get total => safeCount + cautionCount + dangerCount;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DailySerenityBucket &&
        other.day == day &&
        other.safeCount == safeCount &&
        other.cautionCount == cautionCount &&
        other.dangerCount == dangerCount;
  }

  @override
  int get hashCode => Object.hash(day, safeCount, cautionCount, dangerCount);
}

/// Aggregated 7-day telemetry summary computed deterministically from scan history.
@immutable
class WeeklySerenitySummary {
  const WeeklySerenitySummary({
    required this.buckets,
    required this.totalScans,
    required this.safeScans,
    required this.cautionScans,
    required this.dangerScans,
  });

  /// Aggregates [history] over the trailing 7 calendar days ending on
  /// [anchorDate] (defaults to `DateTime.now()`).
  ///
  /// Uses UTC calendar boundaries when [anchorDate] is in UTC, or local
  /// calendar boundaries otherwise.
  factory WeeklySerenitySummary.fromHistory(
    List<ScanResult> history, {
    DateTime? anchorDate,
  }) {
    final DateTime anchor = anchorDate ?? DateTime.now();
    final bool useUtc = anchor.isUtc;
    final DateTime today = useUtc
        ? DateTime.utc(anchor.year, anchor.month, anchor.day)
        : DateTime(anchor.year, anchor.month, anchor.day);

    final Map<DateTime, ({int safe, int caution, int danger})> countsByDay =
        <DateTime, ({int safe, int caution, int danger})>{};

    for (int offset = 6; offset >= 0; offset--) {
      final DateTime day = useUtc
          ? DateTime.utc(today.year, today.month, today.day - offset)
          : DateTime(today.year, today.month, today.day - offset);
      countsByDay[day] = (safe: 0, caution: 0, danger: 0);
    }

    for (final ScanResult scan in history) {
      final DateTime ts = useUtc ? scan.timestamp.toUtc() : scan.timestamp.toLocal();
      final DateTime dayKey = useUtc
          ? DateTime.utc(ts.year, ts.month, ts.day)
          : DateTime(ts.year, ts.month, ts.day);
      final ({int safe, int caution, int danger})? current = countsByDay[dayKey];
      if (current == null) {
        continue;
      }
      switch (scan.overallVerdict) {
        case VerdictLevel.safe:
          countsByDay[dayKey] = (
            safe: current.safe + 1,
            caution: current.caution,
            danger: current.danger,
          );
        case VerdictLevel.caution:
        case VerdictLevel.unverified:
          countsByDay[dayKey] = (
            safe: current.safe,
            caution: current.caution + 1,
            danger: current.danger,
          );
        case VerdictLevel.danger:
          countsByDay[dayKey] = (
            safe: current.safe,
            caution: current.caution,
            danger: current.danger + 1,
          );
      }
    }

    final List<DailySerenityBucket> buckets = <DailySerenityBucket>[];
    int totalSafe = 0;
    int totalCaution = 0;
    int totalDanger = 0;

    for (final MapEntry<DateTime, ({int safe, int caution, int danger})> entry
        in countsByDay.entries) {
      final ({int safe, int caution, int danger}) counts = entry.value;
      buckets.add(
        DailySerenityBucket(
          day: entry.key,
          safeCount: counts.safe,
          cautionCount: counts.caution,
          dangerCount: counts.danger,
        ),
      );
      totalSafe += counts.safe;
      totalCaution += counts.caution;
      totalDanger += counts.danger;
    }

    return WeeklySerenitySummary(
      buckets: List<DailySerenityBucket>.unmodifiable(buckets),
      totalScans: totalSafe + totalCaution + totalDanger,
      safeScans: totalSafe,
      cautionScans: totalCaution,
      dangerScans: totalDanger,
    );
  }

  final List<DailySerenityBucket> buckets;
  final int totalScans;
  final int safeScans;
  final int cautionScans;
  final int dangerScans;

  int get alertScans => cautionScans + dangerScans;

  /// Percentage of safe scans over the trailing 7 days (`0..100`).
  int get serenityPercent =>
      totalScans == 0 ? 0 : ((safeScans / totalScans) * 100).round();
}

/// 7-day stacked telemetry bar chart card summarizing safe scans vs alerts.
class WeeklySerenityCard extends StatefulWidget {
  const WeeklySerenityCard({
    super.key,
    required this.history,
    this.anchorDate,
  });

  final List<ScanResult> history;
  final DateTime? anchorDate;

  @override
  State<WeeklySerenityCard> createState() => _WeeklySerenityCardState();
}

class _WeeklySerenityCardState extends State<WeeklySerenityCard>
    with SingleTickerProviderStateMixin {
  static const Duration _animDuration = Duration(milliseconds: 200);

  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _animDuration);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!_initialized) {
      _initialized = true;
      if (disableAnimations) {
        _controller.duration = Duration.zero;
        _controller.value = 1.0;
      } else {
        _controller.duration = _animDuration;
        _controller.forward(from: 0.0);
      }
    } else if (disableAnimations && _controller.value < 1.0) {
      _controller.duration = Duration.zero;
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = LabelIqScope.maybeOf(context)?.l10n ??
        AppL10n.fromFlutterLocale(Localizations.localeOf(context));
    final LabelIqPalette liq = context.liq;
    final WeeklySerenitySummary summary = WeeklySerenitySummary.fromHistory(
      widget.history,
      anchorDate: widget.anchorDate,
    );

    final List<String> dayLabels = summary.buckets
        .map((DailySerenityBucket b) => l10n.weekdayInitial(b.day.weekday))
        .toList(growable: false);

    final bool hasScans = summary.totalScans > 0;
    final bool serene = !hasScans || summary.serenityPercent >= 70;
    final Color pillBg = !hasScans
        ? liq.surfaceAlt
        : (serene ? liq.safeBg : liq.amberBg);
    final Color pillBorder = !hasScans
        ? liq.border
        : (serene ? liq.safeBorder : liq.amberBorder);
    final Color pillInk = !hasScans
        ? liq.inkSecondary
        : (serene ? liq.safeInk : liq.amberInk);
    final IconData pillIcon = !hasScans
        ? Icons.insights_rounded
        : (serene ? Icons.verified_user_rounded : Icons.warning_amber_rounded);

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.weeklySerenityTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: liq.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.weeklySerenitySubtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: liq.inkSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: pillBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(pillIcon, size: 15, color: pillInk),
                    const SizedBox(width: 5),
                    Text(
                      hasScans ? '${summary.serenityPercent}%' : '—',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: pillInk,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            label:
                '${l10n.weeklySerenityTitle}: ${summary.safeScans} ${l10n.filterSafe}, ${summary.cautionScans} ${l10n.filterCaution}, ${summary.dangerScans} ${l10n.filterDanger}',
            child: AnimatedBuilder(
              animation: _progress,
              builder: (BuildContext context, Widget? child) {
                return SizedBox(
                  width: double.infinity,
                  height: 112,
                  child: CustomPaint(
                    painter: WeeklySerenityChartPainter(
                      buckets: summary.buckets,
                      dayLabels: dayLabels,
                      progress: _progress.value,
                      palette: liq,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _legendPill(
                icon: Icons.shield_outlined,
                text: '${l10n.verdictSafeTag} · ${summary.safeScans}',
                ink: liq.safeInk,
                bg: liq.safeBg,
                border: liq.safeBorder,
              ),
              _legendPill(
                icon: Icons.warning_amber_rounded,
                text:
                    '${l10n.filterDanger} / ${l10n.filterCaution} · ${summary.alertScans}',
                ink: liq.amberInk,
                bg: liq.amberBg,
                border: liq.amberBorder,
              ),
              Text(
                l10n.weeklyScansTotalLabel(summary.totalScans),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: liq.inkSecondary,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendPill({
    required IconData icon,
    required String text,
    required Color ink,
    required Color bg,
    required Color border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: ink),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// CustomPainter rendering the 7-day stacked telemetry bars for [WeeklySerenityCard].
class WeeklySerenityChartPainter extends CustomPainter {
  WeeklySerenityChartPainter({
    required this.buckets,
    required this.dayLabels,
    required this.progress,
    required this.palette,
  });

  final List<DailySerenityBucket> buckets;
  final List<String> dayLabels;
  final double progress;
  final LabelIqPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const double labelAreaHeight = 22.0;
    const double topPadding = 6.0;
    final double chartHeight =
        (size.height - labelAreaHeight - topPadding).clamp(24.0, size.height);
    final double chartBottom = topPadding + chartHeight;

    final Paint baselinePaint = Paint()
      ..color = palette.border
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, chartBottom),
      Offset(size.width, chartBottom),
      baselinePaint,
    );
    canvas.drawLine(
      Offset(0, topPadding + chartHeight * 0.5),
      Offset(size.width, topPadding + chartHeight * 0.5),
      Paint()
        ..color = palette.border.withValues(alpha: 0.65)
        ..strokeWidth = 1.0,
    );

    int maxTotal = 1;
    for (final DailySerenityBucket bucket in buckets) {
      if (bucket.total > maxTotal) {
        maxTotal = bucket.total;
      }
    }

    final int count = buckets.length;
    final double slotWidth = size.width / count;
    final double barWidth = (slotWidth * 0.48).clamp(14.0, 28.0);
    final double clampedProgress = progress.clamp(0.0, 1.0);

    final Paint trackPaint = Paint()..color = palette.surfaceAlt;
    final Paint safePaint = Paint()..color = palette.safeInk;
    final Paint cautionPaint = Paint()..color = palette.amberInk;
    final Paint dangerPaint = Paint()..color = palette.dangerInk;

    for (int i = 0; i < count; i++) {
      final DailySerenityBucket bucket = buckets[i];
      final double centerX = slotWidth * i + slotWidth / 2;
      final double left = centerX - barWidth / 2;

      final RRect trackRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, topPadding, barWidth, chartHeight),
        const Radius.circular(7),
      );
      canvas.drawRRect(trackRect, trackPaint);

      if (bucket.total > 0 && clampedProgress > 0) {
        final List<({int count, Paint paint})> segments =
            <({int count, Paint paint})>[
          if (bucket.safeCount > 0)
            (count: bucket.safeCount, paint: safePaint),
          if (bucket.cautionCount > 0)
            (count: bucket.cautionCount, paint: cautionPaint),
          if (bucket.dangerCount > 0)
            (count: bucket.dangerCount, paint: dangerPaint),
        ];

        const double segmentGap = 2.0;
        final double totalGap = segmentGap * (segments.length - 1);
        final double usableChartHeight =
            (chartHeight - totalGap).clamp(8.0, chartHeight);
        final double targetBarHeight =
            ((bucket.total / maxTotal) * usableChartHeight * clampedProgress)
                .clamp(6.0, usableChartHeight);

        double cursorBottom = chartBottom;
        for (int s = 0; s < segments.length; s++) {
          final ({int count, Paint paint}) seg = segments[s];
          final double segHeight = (seg.count / bucket.total) * targetBarHeight;
          final double top =
              (cursorBottom - segHeight).clamp(topPadding, cursorBottom);
          final RRect segRect = RRect.fromRectAndRadius(
            Rect.fromLTRB(left, top, left + barWidth, cursorBottom),
            const Radius.circular(5),
          );
          canvas.drawRRect(segRect, seg.paint);
          cursorBottom = top - segmentGap;
        }
      }

      if (i < dayLabels.length) {
        final bool isToday = i == count - 1;
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: dayLabels[i],
            style: TextStyle(
              fontSize: 12,
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
              color: isToday ? palette.inkPrimary : palette.inkSecondary,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: slotWidth);

        tp.paint(
          canvas,
          Offset(centerX - tp.width / 2, chartBottom + 5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant WeeklySerenityChartPainter oldDelegate) {
    if (oldDelegate.progress != progress || oldDelegate.palette != palette) {
      return true;
    }
    if (oldDelegate.buckets.length != buckets.length ||
        oldDelegate.dayLabels.length != dayLabels.length) {
      return true;
    }
    for (int i = 0; i < buckets.length; i++) {
      if (oldDelegate.buckets[i] != buckets[i]) {
        return true;
      }
    }
    for (int i = 0; i < dayLabels.length; i++) {
      if (oldDelegate.dayLabels[i] != dayLabels[i]) {
        return true;
      }
    }
    return false;
  }
}
