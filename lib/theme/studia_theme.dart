import 'package:flutter/material.dart';

abstract final class StudiaColors {
  static const primary = Color(0xFF0B1F3B), accent = Color(0xFF2563EB), selectedNav = Color(0xFF60A5FA);
  static const background = Color(0xFFF9FAFB), surface = Color(0xFFFFFFFF), paleBlue = Color(0xFFEAF2FF);
  static const border = Color(0xFFE2E8F0), conceptBorder = Color(0xFFBFDBFE);
  static const textPrimary = Color(0xFF111827), textSecondary = Color(0xFF64748B), textBody = Color(0xFF334155);
  static const success = Color(0xFF15803D), successBg = Color(0xFFDCFCE7);
  static const warning = Color(0xFFC2410C), warningBg = Color(0xFFFFEDD5);
  static const error = Color(0xFFB91C1C), errorBg = Color(0xFFFEE2E2);
  static const disabled = Color(0xFF94A3B8), disabledBg = Color(0xFFF1F5F9);
}

abstract final class StudiaSpacing {
  static const pagePadding = 16.0, sectionGap = 24.0, cardGap = 16.0, cardPadding = 16.0, itemGap = 12.0, textGap = 6.0;
  static const cardRadius = 16.0, buttonRadius = 14.0, inputRadius = 12.0;
  static const appBarHeight = 56.0, buttonHeight = 52.0, minTouchSize = 48.0;
}

ThemeData buildStudiaTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light, colorScheme: const ColorScheme.light(
    primary: StudiaColors.primary, onPrimary: Colors.white, secondary: StudiaColors.accent, onSecondary: Colors.white,
    primaryContainer: StudiaColors.paleBlue, onPrimaryContainer: StudiaColors.primary,
    surface: StudiaColors.surface, onSurface: StudiaColors.textPrimary, onSurfaceVariant: StudiaColors.textSecondary,
    outline: StudiaColors.border, outlineVariant: StudiaColors.border, error: StudiaColors.error, onError: Colors.white));
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(StudiaSpacing.buttonRadius));
  OutlineInputBorder inputBorder(Color color, [double width = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(StudiaSpacing.inputRadius), borderSide: BorderSide(color: color, width: width));
  return base.copyWith(
    scaffoldBackgroundColor: StudiaColors.background, dividerColor: StudiaColors.border,
    textTheme: base.textTheme.copyWith(
      headlineSmall: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: StudiaColors.textPrimary),
      titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: StudiaColors.textPrimary),
      titleMedium: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: StudiaColors.textPrimary),
      titleSmall: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: StudiaColors.textPrimary),
      bodyLarge: const TextStyle(fontSize: 15, height: 1.65, color: StudiaColors.textBody),
      bodyMedium: const TextStyle(fontSize: 14, height: 1.5, color: StudiaColors.textBody),
      bodySmall: const TextStyle(fontSize: 13, height: 1.4, color: StudiaColors.textSecondary)),
    appBarTheme: const AppBarTheme(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white, surfaceTintColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, centerTitle: false, toolbarHeight: StudiaSpacing.appBarHeight, titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white, disabledBackgroundColor: StudiaColors.disabledBg, disabledForegroundColor: StudiaColors.disabled, minimumSize: const Size(48, 52), elevation: 0, shape: buttonShape, textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white, disabledBackgroundColor: StudiaColors.disabledBg, disabledForegroundColor: StudiaColors.disabled, minimumSize: const Size(48, 52), elevation: 0, shape: buttonShape)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: StudiaColors.accent, minimumSize: const Size(48, 48), side: const BorderSide(color: StudiaColors.accent), shape: buttonShape)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: StudiaColors.accent, minimumSize: const Size(48, 48))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: StudiaColors.surface, contentPadding: const EdgeInsets.all(14), border: inputBorder(StudiaColors.border), enabledBorder: inputBorder(StudiaColors.border), focusedBorder: inputBorder(StudiaColors.accent, 2), errorBorder: inputBorder(StudiaColors.error), focusedErrorBorder: inputBorder(StudiaColors.error, 2)),
    cardTheme: CardThemeData(color: StudiaColors.surface, surfaceTintColor: Colors.transparent, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StudiaSpacing.cardRadius), side: const BorderSide(color: StudiaColors.border))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white, elevation: 0, shape: buttonShape),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: StudiaColors.accent, linearTrackColor: StudiaColors.border));
}
