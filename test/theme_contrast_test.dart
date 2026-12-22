import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:labeliq/core/theme/labeliq_theme.dart';

double _contrastRatio(Color foreground, Color background) {
  final double l1 = foreground.computeLuminance();
  final double l2 = background.computeLuminance();
  final double lighter = math.max(l1, l2);
  final double darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void _assertPaletteMeetsWcag(String label, LabelIqPalette palette) {
  test('$label primary ink meets WCAG AAA (>= 7.0:1) on all surfaces', () {
    expect(
      _contrastRatio(palette.inkPrimary, palette.canvas),
      greaterThanOrEqualTo(7.0),
      reason: '$label inkPrimary vs canvas',
    );
    expect(
      _contrastRatio(palette.inkPrimary, palette.surface),
      greaterThanOrEqualTo(7.0),
      reason: '$label inkPrimary vs surface',
    );
    expect(
      _contrastRatio(palette.inkPrimary, palette.surfaceAlt),
      greaterThanOrEqualTo(7.0),
      reason: '$label inkPrimary vs surfaceAlt',
    );
  });

  test('$label secondary & subtle inks meet >= 6.0:1 on canvas and surface', () {
    expect(
      _contrastRatio(palette.inkSecondary, palette.canvas),
      greaterThanOrEqualTo(6.0),
      reason: '$label inkSecondary vs canvas',
    );
    expect(
      _contrastRatio(palette.inkSecondary, palette.surface),
      greaterThanOrEqualTo(6.0),
      reason: '$label inkSecondary vs surface',
    );
    expect(
      _contrastRatio(palette.inkSecondary, palette.surfaceAlt),
      greaterThanOrEqualTo(6.0),
      reason: '$label inkSecondary vs surfaceAlt',
    );
    expect(
      _contrastRatio(palette.inkSubtle, palette.canvas),
      greaterThanOrEqualTo(6.0),
      reason: '$label inkSubtle vs canvas',
    );
    expect(
      _contrastRatio(palette.inkSubtle, palette.surface),
      greaterThanOrEqualTo(6.0),
      reason: '$label inkSubtle vs surface',
    );
    expect(
      _contrastRatio(palette.inkSubtle, palette.surfaceAlt),
      greaterThanOrEqualTo(5.5),
      reason: '$label inkSubtle vs surfaceAlt',
    );
  });

  test('$label semantic verdict badges and CTA meet WCAG AA (>= 4.5:1)', () {
    expect(
      _contrastRatio(palette.safeInk, palette.safeBg),
      greaterThanOrEqualTo(4.5),
      reason: '$label safeInk vs safeBg',
    );
    expect(
      _contrastRatio(palette.amberInk, palette.amberBg),
      greaterThanOrEqualTo(4.5),
      reason: '$label amberInk vs amberBg',
    );
    expect(
      _contrastRatio(palette.dangerInk, palette.dangerBg),
      greaterThanOrEqualTo(4.5),
      reason: '$label dangerInk vs dangerBg',
    );
    expect(
      _contrastRatio(palette.onBrandPrimary, palette.brandPrimary),
      greaterThanOrEqualTo(4.5),
      reason: '$label onBrandPrimary vs brandPrimary',
    );
    expect(
      _contrastRatio(palette.brandPrimary, palette.canvas),
      greaterThanOrEqualTo(4.5),
      reason: '$label brandPrimary vs canvas',
    );
    expect(
      _contrastRatio(palette.brandPrimary, palette.surface),
      greaterThanOrEqualTo(4.5),
      reason: '$label brandPrimary vs surface',
    );
  });
}

void main() {
  group('LabelIqPalette WCAG 2.1 contrast invariants', () {
    _assertPaletteMeetsWcag('Porcelain Light', LabelIqPalette.light);
    _assertPaletteMeetsWcag('Obsidian Dark', LabelIqPalette.dark);
  });

  group('LabelIqPalette ThemeExtension behavior', () {
    test('copyWith and lerp behave deterministically', () {
      final LabelIqPalette custom = LabelIqPalette.light.copyWith(
        brandPrimary: const Color(0xFF0A2E1F),
      );
      expect(custom.brandPrimary, const Color(0xFF0A2E1F));
      expect(custom.canvas, LabelIqPalette.light.canvas);

      final LabelIqPalette atZero = LabelIqPalette.light.lerp(LabelIqPalette.dark, 0.0);
      expect(atZero.canvas, LabelIqPalette.light.canvas);

      final LabelIqPalette atOne = LabelIqPalette.light.lerp(LabelIqPalette.dark, 1.0);
      expect(atOne.canvas, LabelIqPalette.dark.canvas);

      final LabelIqPalette mid = LabelIqPalette.light.lerp(LabelIqPalette.dark, 0.5);
      expect(mid.canvas, Color.lerp(LabelIqPalette.light.canvas, LabelIqPalette.dark.canvas, 0.5));
      expect(LabelIqPalette.light.lerp(null, 0.5), LabelIqPalette.light);
    });

    test('ThemeData attaches extension and enforces >= 12px typography and 48dp buttons', () {
      final ThemeData light = buildLabelIqLightTheme();
      final ThemeData dark = buildLabelIqDarkTheme();

      expect(light.extension<LabelIqPalette>(), LabelIqPalette.light);
      expect(dark.extension<LabelIqPalette>(), LabelIqPalette.dark);
      expect(light.textTheme.labelSmall?.fontSize, greaterThanOrEqualTo(12));
      expect(dark.textTheme.labelSmall?.fontSize, greaterThanOrEqualTo(12));
      expect(
        light.filledButtonTheme.style?.minimumSize?.resolve(<WidgetState>{}),
        const Size(48, 48),
      );
    });

    testWidgets('context.liq resolves light and dark palettes from Theme',
        (WidgetTester tester) async {
      late LabelIqPalette resolvedLight;
      late LabelIqPalette resolvedDark;
      late LabelIqPalette resolvedFallback;

      await tester.pumpWidget(
        Column(
          children: <Widget>[
            Theme(
              data: buildLabelIqLightTheme(),
              child: Builder(
                builder: (BuildContext context) {
                  resolvedLight = context.liq;
                  return const SizedBox.shrink();
                },
              ),
            ),
            Theme(
              data: buildLabelIqDarkTheme(),
              child: Builder(
                builder: (BuildContext context) {
                  resolvedDark = context.liq;
                  return const SizedBox.shrink();
                },
              ),
            ),
            Theme(
              data: ThemeData.light(),
              child: Builder(
                builder: (BuildContext context) {
                  resolvedFallback = context.liq;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      );

      expect(resolvedLight, LabelIqPalette.light);
      expect(resolvedDark, LabelIqPalette.dark);
      expect(resolvedFallback, LabelIqPalette.light);
    });
  });
}
