import 'package:flutter/material.dart';

/// Editorial color system for LabelIQ (Aesop × Apple Health × Cal AI).
/// Warm porcelain canvas, botanical forest ink, and high-contrast semantic tokens.
abstract final class LabelIqColors {
  static const Color porcelain = Color(0xFFFAF9F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color linen = Color(0xFFF1EFEA);
  static const Color forest = Color(0xFF12231E);
  static const Color botanical = Color(0xFF1B4332);

  static const Color mutedInk = Color(0xFF5C6661);
  static const Color subtleInk = Color(0xFF838C87);
  static const Color border = Color(0xFFE4E0D8);
  static const Color strongBorder = Color(0xFFD0CAC0);

  // Colorblind-safe semantic verdict palettes (paired with distinct geometry/icons)
  static const Color safeBg = Color(0xFFE6F4EC);
  static const Color safeInk = Color(0xFF0F6A3B);
  static const Color safeBorder = Color(0xFFB5DFC7);

  static const Color amberBg = Color(0xFFFEF3DC);
  static const Color amberInk = Color(0xFF9A5500);
  static const Color amberBorder = Color(0xFFF3D190);

  static const Color dangerBg = Color(0xFFFDE8E8);
  static const Color dangerInk = Color(0xFFB91C1C);
  static const Color dangerBorder = Color(0xFFF5B8B8);
}

ThemeData buildLabelIqTheme() {
  const ColorScheme scheme = ColorScheme(
    brightness: Brightness.light,
    primary: LabelIqColors.botanical,
    onPrimary: Colors.white,
    primaryContainer: LabelIqColors.safeBg,
    onPrimaryContainer: LabelIqColors.forest,
    secondary: LabelIqColors.forest,
    onSecondary: Colors.white,
    secondaryContainer: LabelIqColors.linen,
    onSecondaryContainer: LabelIqColors.forest,
    tertiary: LabelIqColors.amberInk,
    onTertiary: Colors.white,
    error: LabelIqColors.dangerInk,
    onError: Colors.white,
    errorContainer: LabelIqColors.dangerBg,
    onErrorContainer: LabelIqColors.dangerInk,
    surface: LabelIqColors.surface,
    onSurface: LabelIqColors.forest,
    surfaceContainerHighest: LabelIqColors.linen,
    onSurfaceVariant: LabelIqColors.mutedInk,
    outline: LabelIqColors.border,
    outlineVariant: LabelIqColors.linen,
    shadow: Color(0x1412231E),
    scrim: Color(0x6612231E),
    inverseSurface: LabelIqColors.forest,
    onInverseSurface: LabelIqColors.porcelain,
    inversePrimary: LabelIqColors.safeBg,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: LabelIqColors.porcelain,
    canvasColor: LabelIqColors.porcelain,
    dividerColor: LabelIqColors.border,
    splashFactory: InkRipple.splashFactory,
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.12,
        color: LabelIqColors.forest,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.18,
        color: LabelIqColors.forest,
      ),
      headlineSmall: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.35,
        height: 1.24,
        color: LabelIqColors.forest,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 1.28,
        color: LabelIqColors.forest,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.32,
        color: LabelIqColors.forest,
      ),
      titleSmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.32,
        color: LabelIqColors.forest,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.48,
        color: LabelIqColors.forest,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.46,
        color: LabelIqColors.mutedInk,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: LabelIqColors.mutedInk,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.05,
        color: LabelIqColors.forest,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.25,
        color: LabelIqColors.mutedInk,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.55,
        color: LabelIqColors.subtleInk,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: LabelIqColors.porcelain,
      foregroundColor: LabelIqColors.forest,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: LabelIqColors.forest,
      ),
    ),
    cardTheme: CardThemeData(
      color: LabelIqColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: LabelIqColors.border, width: 1),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: LabelIqColors.border,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: LabelIqColors.botanical,
        foregroundColor: Colors.white,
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
        foregroundColor: LabelIqColors.forest,
        backgroundColor: LabelIqColors.surface,
        side: const BorderSide(color: LabelIqColors.border, width: 1),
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
        foregroundColor: LabelIqColors.botanical,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LabelIqColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(
        color: LabelIqColors.subtleInk,
        fontSize: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: LabelIqColors.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: LabelIqColors.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: LabelIqColors.botanical, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: LabelIqColors.surface,
      selectedColor: LabelIqColors.botanical,
      disabledColor: LabelIqColors.linen,
      side: const BorderSide(color: LabelIqColors.border, width: 1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: LabelIqColors.forest,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: LabelIqColors.surface,
      selectedItemColor: LabelIqColors.botanical,
      unselectedItemColor: LabelIqColors.subtleInk,
      selectedLabelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      unselectedLabelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.white;
        }
        return LabelIqColors.mutedInk;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LabelIqColors.botanical;
        }
        return LabelIqColors.linen;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return LabelIqColors.botanical;
        }
        return LabelIqColors.strongBorder;
      }),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: LabelIqColors.porcelain,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: LabelIqColors.border, width: 1),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: LabelIqColors.porcelain,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}
