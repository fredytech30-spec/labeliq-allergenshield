import 'package:flutter/material.dart';

/// Semantic, colorblind-safe theme tokens for LabelIQ (Aesop × Apple Health).
///
/// Provides both [LabelIqPalette.light] (Porcelain Light) and
/// [LabelIqPalette.dark] (Obsidian Dark), engineered to satisfy WCAG 2.1 AAA
/// (`>= 7.0:1`) for primary ink, `>= 6.0:1` for secondary ink, and `>= 4.5:1`
/// for semantic status badges and interactive surfaces.
@immutable
class LabelIqPalette extends ThemeExtension<LabelIqPalette> {
  const LabelIqPalette({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkSubtle,
    required this.brandPrimary,
    required this.onBrandPrimary,
    required this.border,
    required this.strongBorder,
    required this.safeBg,
    required this.safeInk,
    required this.safeBorder,
    required this.amberBg,
    required this.amberInk,
    required this.amberBorder,
    required this.dangerBg,
    required this.dangerInk,
    required this.dangerBorder,
    required this.shadow,
    required this.scrim,
  });

  final Brightness brightness;
  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkSubtle;
  final Color brandPrimary;
  final Color onBrandPrimary;
  final Color border;
  final Color strongBorder;

  final Color safeBg;
  final Color safeInk;
  final Color safeBorder;

  final Color amberBg;
  final Color amberInk;
  final Color amberBorder;

  final Color dangerBg;
  final Color dangerInk;
  final Color dangerBorder;

  final Color shadow;
  final Color scrim;

  /// Porcelain Light palette (default editorial daytime canvas).
  static const LabelIqPalette light = LabelIqPalette(
    brightness: Brightness.light,
    canvas: LabelIqColors.porcelain,
    surface: LabelIqColors.surface,
    surfaceAlt: LabelIqColors.linen,
    inkPrimary: LabelIqColors.forest,
    inkSecondary: LabelIqColors.mutedInk,
    inkSubtle: LabelIqColors.subtleInk,
    brandPrimary: LabelIqColors.botanical,
    onBrandPrimary: Colors.white,
    border: LabelIqColors.border,
    strongBorder: LabelIqColors.strongBorder,
    safeBg: LabelIqColors.safeBg,
    safeInk: LabelIqColors.safeInk,
    safeBorder: LabelIqColors.safeBorder,
    amberBg: LabelIqColors.amberBg,
    amberInk: LabelIqColors.amberInk,
    amberBorder: LabelIqColors.amberBorder,
    dangerBg: LabelIqColors.dangerBg,
    dangerInk: LabelIqColors.dangerInk,
    dangerBorder: LabelIqColors.dangerBorder,
    shadow: Color(0x1412231E),
    scrim: Color(0x6612231E),
  );

  /// Obsidian Dark palette (AAA low-glare nighttime & OLED canvas).
  static const LabelIqPalette dark = LabelIqPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF0B110F),
    surface: Color(0xFF121A17),
    surfaceAlt: Color(0xFF1A2420),
    inkPrimary: Color(0xFFF2F7F4),
    inkSecondary: Color(0xFFB5C2BB),
    inkSubtle: Color(0xFF99A8A0),
    brandPrimary: Color(0xFF52C48A),
    onBrandPrimary: Color(0xFF081C13),
    border: Color(0xFF26332D),
    strongBorder: Color(0xFF394B43),
    safeBg: Color(0xFF0F2E1F),
    safeInk: Color(0xFF7AE2A8),
    safeBorder: Color(0xFF246344),
    amberBg: Color(0xFF33240B),
    amberInk: Color(0xFFFCD37D),
    amberBorder: Color(0xFF73531D),
    dangerBg: Color(0xFF3B1214),
    dangerInk: Color(0xFFFCA5A5),
    dangerBorder: Color(0xFF7F282B),
    shadow: Color(0x66000000),
    scrim: Color(0x99000000),
  );

  @override
  LabelIqPalette copyWith({
    Brightness? brightness,
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkSubtle,
    Color? brandPrimary,
    Color? onBrandPrimary,
    Color? border,
    Color? strongBorder,
    Color? safeBg,
    Color? safeInk,
    Color? safeBorder,
    Color? amberBg,
    Color? amberInk,
    Color? amberBorder,
    Color? dangerBg,
    Color? dangerInk,
    Color? dangerBorder,
    Color? shadow,
    Color? scrim,
  }) {
    return LabelIqPalette(
      brightness: brightness ?? this.brightness,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkSubtle: inkSubtle ?? this.inkSubtle,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      onBrandPrimary: onBrandPrimary ?? this.onBrandPrimary,
      border: border ?? this.border,
      strongBorder: strongBorder ?? this.strongBorder,
      safeBg: safeBg ?? this.safeBg,
      safeInk: safeInk ?? this.safeInk,
      safeBorder: safeBorder ?? this.safeBorder,
      amberBg: amberBg ?? this.amberBg,
      amberInk: amberInk ?? this.amberInk,
      amberBorder: amberBorder ?? this.amberBorder,
      dangerBg: dangerBg ?? this.dangerBg,
      dangerInk: dangerInk ?? this.dangerInk,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      shadow: shadow ?? this.shadow,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  LabelIqPalette lerp(ThemeExtension<LabelIqPalette>? other, double t) {
    if (other is! LabelIqPalette) {
      return this;
    }
    return LabelIqPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t) ?? surfaceAlt,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t) ?? inkPrimary,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t) ?? inkSecondary,
      inkSubtle: Color.lerp(inkSubtle, other.inkSubtle, t) ?? inkSubtle,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t) ?? brandPrimary,
      onBrandPrimary: Color.lerp(onBrandPrimary, other.onBrandPrimary, t) ?? onBrandPrimary,
      border: Color.lerp(border, other.border, t) ?? border,
      strongBorder: Color.lerp(strongBorder, other.strongBorder, t) ?? strongBorder,
      safeBg: Color.lerp(safeBg, other.safeBg, t) ?? safeBg,
      safeInk: Color.lerp(safeInk, other.safeInk, t) ?? safeInk,
      safeBorder: Color.lerp(safeBorder, other.safeBorder, t) ?? safeBorder,
      amberBg: Color.lerp(amberBg, other.amberBg, t) ?? amberBg,
      amberInk: Color.lerp(amberInk, other.amberInk, t) ?? amberInk,
      amberBorder: Color.lerp(amberBorder, other.amberBorder, t) ?? amberBorder,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t) ?? dangerBg,
      dangerInk: Color.lerp(dangerInk, other.dangerInk, t) ?? dangerInk,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t) ?? dangerBorder,
      shadow: Color.lerp(shadow, other.shadow, t) ?? shadow,
      scrim: Color.lerp(scrim, other.scrim, t) ?? scrim,
    );
  }
}

/// Convenient [BuildContext] accessor for [LabelIqPalette] without hardcoding colors.
extension LabelIqThemeContext on BuildContext {
  LabelIqPalette get liq =>
      Theme.of(this).extension<LabelIqPalette>() ?? LabelIqPalette.light;
}

/// Static Porcelain Light token constants retained for const contexts and
/// incremental screen migration to `context.liq.*`.
abstract final class LabelIqColors {
  static const Color porcelain = Color(0xFFFAF9F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color linen = Color(0xFFF1EFEA);
  static const Color forest = Color(0xFF12231E);
  static const Color botanical = Color(0xFF1B4332);

  static const Color mutedInk = Color(0xFF434D48);
  static const Color subtleInk = Color(0xFF525C57);
  static const Color border = Color(0xFFE4E0D8);
  static const Color strongBorder = Color(0xFFD0CAC0);

  // Colorblind-safe semantic verdict palettes (paired with distinct geometry/icons)
  static const Color safeBg = Color(0xFFE6F4EC);
  static const Color safeInk = Color(0xFF0F6A3B);
  static const Color safeBorder = Color(0xFFB5DFC7);

  static const Color amberBg = Color(0xFFFEF3DC);
  static const Color amberInk = Color(0xFF8C4B00);
  static const Color amberBorder = Color(0xFFF3D190);

  static const Color dangerBg = Color(0xFFFDE8E8);
  static const Color dangerInk = Color(0xFFB91C1C);
  static const Color dangerBorder = Color(0xFFF5B8B8);
}

/// Builds a [ThemeData] configured with [LabelIqPalette.light] or
/// [LabelIqPalette.dark], enforcing WCAG AAA contrast, 48×48dp touch targets,
/// tabular numeric alignment on metrics, and >= 12px typography.
ThemeData buildLabelIqTheme({Brightness brightness = Brightness.light}) {
  final LabelIqPalette palette =
      brightness == Brightness.dark ? LabelIqPalette.dark : LabelIqPalette.light;

  final ColorScheme scheme = ColorScheme(
    brightness: brightness,
    primary: palette.brandPrimary,
    onPrimary: palette.onBrandPrimary,
    primaryContainer: palette.safeBg,
    onPrimaryContainer: palette.inkPrimary,
    secondary: palette.inkPrimary,
    onSecondary: palette.canvas,
    secondaryContainer: palette.surfaceAlt,
    onSecondaryContainer: palette.inkPrimary,
    tertiary: palette.amberInk,
    onTertiary: palette.brightness == Brightness.dark
        ? palette.onBrandPrimary
        : Colors.white,
    error: palette.dangerInk,
    onError: palette.brightness == Brightness.dark
        ? palette.onBrandPrimary
        : Colors.white,
    errorContainer: palette.dangerBg,
    onErrorContainer: palette.dangerInk,
    surface: palette.surface,
    onSurface: palette.inkPrimary,
    surfaceContainerHighest: palette.surfaceAlt,
    onSurfaceVariant: palette.inkSecondary,
    outline: palette.border,
    outlineVariant: palette.surfaceAlt,
    shadow: palette.shadow,
    scrim: palette.scrim,
    inverseSurface: palette.inkPrimary,
    onInverseSurface: palette.canvas,
    inversePrimary: palette.safeBg,
  );

  const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.canvas,
    canvasColor: palette.canvas,
    dividerColor: palette.border,
    splashFactory: InkRipple.splashFactory,
    extensions: <ThemeExtension<dynamic>>[palette],
    textTheme: TextTheme(
      displaySmall: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.12,
        color: palette.inkPrimary,
        fontFeatures: tabularFeatures,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.18,
        color: palette.inkPrimary,
        fontFeatures: tabularFeatures,
      ),
      headlineSmall: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.35,
        height: 1.24,
        color: palette.inkPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 1.28,
        color: palette.inkPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.32,
        color: palette.inkPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.32,
        color: palette.inkPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.48,
        color: palette.inkPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.46,
        color: palette.inkSecondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: palette.inkSecondary,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.05,
        color: palette.inkPrimary,
        fontFeatures: tabularFeatures,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.25,
        color: palette.inkSecondary,
        fontFeatures: tabularFeatures,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.45,
        color: palette.inkSubtle,
        fontFeatures: tabularFeatures,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.canvas,
      foregroundColor: palette.inkPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: palette.inkPrimary,
      ),
    ),
    cardTheme: CardThemeData(
      color: palette.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border, width: 1),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: palette.border,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.brandPrimary,
        foregroundColor: palette.onBrandPrimary,
        minimumSize: const Size(48, 48),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.inkPrimary,
        backgroundColor: palette.surface,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: palette.border, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.brandPrimary,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(
        color: palette.inkSubtle,
        fontSize: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: palette.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: palette.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: palette.brandPrimary, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: palette.surface,
      selectedColor: palette.brandPrimary,
      disabledColor: palette.surfaceAlt,
      side: BorderSide(color: palette.border, width: 1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: palette.inkPrimary,
      ),
      secondaryLabelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: palette.onBrandPrimary,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: palette.surface,
      selectedItemColor: palette.brandPrimary,
      unselectedItemColor: palette.inkSubtle,
      selectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      unselectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.selected)) {
          return palette.onBrandPrimary;
        }
        return palette.inkSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.selected)) {
          return palette.brandPrimary;
        }
        return palette.surfaceAlt;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.selected)) {
          return palette.brandPrimary;
        }
        return palette.strongBorder;
      }),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.canvas,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.border, width: 1),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}

/// Convenience builder for the Porcelain Light [ThemeData].
ThemeData buildLabelIqLightTheme() =>
    buildLabelIqTheme(brightness: Brightness.light);

/// Convenience builder for the Obsidian Dark [ThemeData].
ThemeData buildLabelIqDarkTheme() =>
    buildLabelIqTheme(brightness: Brightness.dark);
