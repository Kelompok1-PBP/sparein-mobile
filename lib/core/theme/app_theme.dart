import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/theme/app_colors.dart';

/// Tema global Sparein, nilainya ngikut frame template di Figma.
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.blue500,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.blue100,
    onPrimaryContainer: AppColors.blue700,
    secondary: AppColors.blue700,
    onSecondary: AppColors.white,
    secondaryContainer: AppColors.blue50,
    onSecondaryContainer: AppColors.blue900,
    error: AppColors.danger,
    onError: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.blue200,
    outlineVariant: AppColors.blue100,
  );

  final radius8 = BorderRadius.circular(8);
  const buttonSize = Size.fromHeight(44);
  // gaya teks komponen diturunkan dari tipografi Material biar fontnya ikut tema
  final base = Typography.material2021(platform: defaultTargetPlatform).black;
  final buttonText = base.labelLarge!.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.surface,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.46,
        color: AppColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 26 / 16, color: AppColors.ink),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        color: AppColors.ink,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        color: AppColors.muted,
      ),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
      centerTitle: false,
      titleTextStyle: base.titleLarge!.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      shape: const Border(bottom: BorderSide(color: AppColors.blue200)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 76,
      indicatorColor: AppColors.blue100,
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? base.labelMedium!.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.blue700,
              )
            : base.labelMedium!.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? AppColors.blue700
              : AppColors.muted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue500,
        foregroundColor: AppColors.white,
        minimumSize: buttonSize,
        textStyle: buttonText,
        shape: RoundedRectangleBorder(borderRadius: radius8),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.blue500,
        foregroundColor: AppColors.white,
        elevation: 0,
        minimumSize: buttonSize,
        textStyle: buttonText,
        shape: RoundedRectangleBorder(borderRadius: radius8),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.blue600,
        minimumSize: buttonSize,
        textStyle: buttonText,
        side: const BorderSide(color: AppColors.blue200),
        shape: RoundedRectangleBorder(borderRadius: radius8),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.blue600),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.blue500,
      foregroundColor: AppColors.white,
      elevation: 0,
      highlightElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.blue200),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.white,
      hintStyle: const TextStyle(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: radius8,
        borderSide: const BorderSide(color: AppColors.blue200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius8,
        borderSide: const BorderSide(color: AppColors.blue200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius8,
        borderSide: const BorderSide(color: AppColors.blue500, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius8,
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.blue100,
      labelStyle: base.labelMedium!.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.blue700,
      ),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.blue100),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
