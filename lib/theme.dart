import 'package:flutter/material.dart';

/// Design tokens taken 1:1 from the approved Google Stitch design system
/// (~/workspace/siyar-wa-noor-design/html — tailwind config in every screen file),
/// combined with Ahmed's permanent iPhone-glass theme rules.
class AppColors {
  // Light (Stitch)
  static const lightPrimary = Color(0xFF004331);
  static const lightPrimaryContainer = Color(0xFF0D5C46);
  static const lightOnPrimaryContainer = Color(0xFF8CD2B6);
  static const lightSecondary = Color(0xFF7B5800);
  static const lightSecondaryContainer = Color(0xFFFFEFD7);
  static const lightBackground = Color(0xFFF9FAF7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceGrouped = Color(0xFFF2F2F7);
  static const lightSurfaceContainerLow = Color(0xFFF4F6F3);
  static const lightSurfaceContainer = Color(0xFFECEFEB);
  static const lightOnSurface = Color(0xFF191C1A);
  static const lightOnSurfaceVariant = Color(0xFF525C57);
  static const lightOutlineVariant = Color(0xFFDCE3DE);

  // Dark (Stitch)
  static const darkPrimary = Color(0xFF8ED5B9);
  static const darkPrimaryContainer = Color(0xFF0D5C46);
  static const darkOnPrimaryContainer = Color(0xFFBBFFE2);
  static const darkSecondary = Color(0xFFF7BD48);
  static const darkBackground = Color(0xFF0B1210);
  static const darkSurface = Color(0xFF1C1C1E);
  static const darkSurfaceGrouped = Color(0xFF141A18);
  static const darkSurfaceContainer = Color(0xFF1C2220);
  static const darkSurfaceContainerHigh = Color(0xFF272C2A);
  static const darkOnSurface = Color(0xFFF2F4F2);
  static const darkOnSurfaceVariant = Color(0xFFA8B3AD);
  static const darkOutlineVariant = Color(0xFF2C3531);

  // Shared accents (Stitch + permanent theme)
  static const iosBlue = Color(0xFF007AFF);
  static const goldAccent = Color(0xFFB8860B);
  static const goldSoft = Color(0xFFFBF5E6);
  static const emeraldGlow = Color(0xFF0D5C46);
}

class AppFonts {
  static const serif = 'Amiri'; // religious body text (Stitch: display/body)
  static const sans = 'IBMPlexSansArabic'; // UI labels (Stitch: headline/title/label)
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? AppColors.darkPrimary : AppColors.lightPrimary,
    onPrimary: dark ? const Color(0xFF003829) : Colors.white,
    primaryContainer:
        dark ? AppColors.darkPrimaryContainer : AppColors.lightPrimaryContainer,
    onPrimaryContainer:
        dark ? AppColors.darkOnPrimaryContainer : AppColors.lightOnPrimaryContainer,
    secondary: dark ? AppColors.darkSecondary : AppColors.lightSecondary,
    onSecondary: dark ? const Color(0xFF412D00) : Colors.white,
    secondaryContainer:
        dark ? const Color(0xFF3B2B08) : AppColors.lightSecondaryContainer,
    onSecondaryContainer: dark ? const Color(0xFFFFDEA6) : const Color(0xFF5D4200),
    tertiary: dark ? const Color(0xFF66A9FF) : const Color(0xFF005BC1),
    onTertiary: dark ? const Color(0xFF002E69) : Colors.white,
    error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
    onError: dark ? const Color(0xFF690005) : Colors.white,
    surface: dark ? AppColors.darkSurface : AppColors.lightSurface,
    onSurface: dark ? AppColors.darkOnSurface : AppColors.lightOnSurface,
    onSurfaceVariant:
        dark ? AppColors.darkOnSurfaceVariant : AppColors.lightOnSurfaceVariant,
    outline: dark ? const Color(0xFF89938D) : const Color(0xFF6F7974),
    outlineVariant:
        dark ? AppColors.darkOutlineVariant : AppColors.lightOutlineVariant,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        dark ? AppColors.darkBackground : AppColors.lightBackground,
    fontFamily: AppFonts.sans,
    // Permanent theme: no Material ripple anywhere — press feedback is scale 0.97.
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: const TextTheme(
      // Stitch type scale: large title 34, body 17.
      displayLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
      headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 17, height: 1.55),
      bodyMedium: TextStyle(fontSize: 15, height: 1.5),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? const Color(0xFF34C759)
            : (dark ? const Color(0xFF39393D) : const Color(0xFFE5E5EA)),
      ),
    ),
  );
}
