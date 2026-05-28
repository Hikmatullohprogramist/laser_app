import 'package:flutter/material.dart';

/// Notion + 1C uslubi:
///  - Oq fon, juda yengil kulrang yuzalar
///  - Border bilan ajratish (shadow emas)
///  - 4px border radius
///  - Minimal rang: faqat asosiy action va error
abstract class AppColors {
  // Backgrounds
  static const bg = Color(0xFFFFFFFF);
  static const bgSubtle = Color(0xFFF9F9F7);
  static const bgMid = Color(0xFFF1F1EF);

  // Borders
  static const border = Color(0xFFE9E9E7);
  static const borderMed = Color(0xFFCECECA);

  // Text
  static const text = Color(0xFF1A1A1A);
  static const textSecondary = Color(0xFF787774);
  static const textTertiary = Color(0xFFACACA8);

  // Accent (Notion blue)
  static const accent = Color(0xFF0B6FCB);
  static const accentLight = Color(0xFFE8F1FD);
  static const accentHover = Color(0xFF0A5FB0);

  // Semantic
  static const error = Color(0xFFD44C47);
  static const errorLight = Color(0xFFFDF2F2);
  static const success = Color(0xFF448361);
  static const successLight = Color(0xFFF0F7F4);
  static const warning = Color(0xFFCB912F);
  static const warningLight = Color(0xFFFDF8EE);

  // Sidebar
  static const sidebar = Color(0xFFF7F7F5);
  static const sidebarActive = Color(0xFFEAEAE8);
  static const sidebarHover = Color(0xFFEFEFED);
}

class AppTheme {
  AppTheme._();

  static const _radius = Radius.circular(4);
  static const _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(_radius),
  );

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: const ColorScheme.light(
        primary: AppColors.accent,
        onPrimary: Colors.white,
        primaryContainer: AppColors.accentLight,
        onPrimaryContainer: AppColors.accent,
        secondary: AppColors.textSecondary,
        surface: AppColors.bg,
        surfaceContainerLowest: AppColors.bg,
        surfaceContainerLow: AppColors.bgSubtle,
        surfaceContainer: AppColors.bgMid,
        outline: AppColors.border,
        outlineVariant: AppColors.border,
        error: AppColors.error,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.textSecondary,
      ),
      scaffoldBackgroundColor: AppColors.bg,
      dividerColor: AppColors.border,
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),

      // AppBar — oq, border pastda
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.text,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        shape: Border(bottom: BorderSide(color: AppColors.border)),
        toolbarHeight: 48,
      ),

      // Card — flat, border bilan
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.bg,
        shape: _shape.copyWith(
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),

      // Input
      inputDecorationTheme: const InputDecorationTheme(
        filled: false,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(_radius),
          borderSide: BorderSide(color: AppColors.borderMed),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(_radius),
          borderSide: BorderSide(color: AppColors.borderMed),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(_radius),
          borderSide: BorderSide(color: AppColors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(_radius),
          borderSide: BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(_radius),
          borderSide: BorderSide(color: AppColors.error, width: 1.5),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        isDense: true,
        labelStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 13),
        floatingLabelStyle: TextStyle(color: AppColors.accent, fontSize: 12),
      ),

      // Buttons
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          shape: _shape,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          side: const BorderSide(color: AppColors.borderMed),
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          shape: _shape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          minimumSize: const Size(0, 32),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          shape: _shape,
        ),
      ),

      // DataTable — 1C uslubi: dense, border bilan
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(AppColors.bgSubtle),
        headingTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
        dataTextStyle: const TextStyle(
          color: AppColors.text,
          fontSize: 13,
        ),
        headingRowHeight: 38,
        dataRowMinHeight: 36,
        dataRowMaxHeight: 40,
        dividerThickness: 1,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.all(_radius),
        ),
        columnSpacing: 16,
        horizontalMargin: 16,
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.bgMid,
        labelStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        shape: _shape,
        side: BorderSide.none,
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.bg,
        elevation: 4,
        shape: _shape.copyWith(
          side: const BorderSide(color: AppColors.border),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.text,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),

      // Snackbar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1A1A1A),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        shape: _shape,
        behavior: SnackBarBehavior.floating,
        width: 400,
      ),

      // Segmented button
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: AppColors.bgSubtle,
          foregroundColor: AppColors.textSecondary,
          selectedBackgroundColor: AppColors.bg,
          selectedForegroundColor: AppColors.text,
          side: const BorderSide(color: AppColors.borderMed),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          minimumSize: const Size(0, 30),
          shape: _shape,
        ),
      ),

      // ListTile
      listTileTheme: const ListTileThemeData(
        dense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        minVerticalPadding: 4,
        style: ListTileStyle.list,
        titleTextStyle: TextStyle(fontSize: 13, color: AppColors.text),
        subtitleTextStyle:
            TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Colors.white : AppColors.borderMed),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.accent : AppColors.bgMid),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.borderMed),
      ),

      // PopupMenu
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.bg,
        elevation: 4,
        shape: _shape.copyWith(
          side: const BorderSide(color: AppColors.border),
        ),
        textStyle: const TextStyle(fontSize: 13, color: AppColors.text),
      ),

      // Checkbox
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.accent : Colors.transparent),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: const BorderSide(color: AppColors.borderMed, width: 1.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(3)),
        ),
      ),

      textTheme: const TextTheme(
        displayLarge: TextStyle(
            fontSize: 48, fontWeight: FontWeight.w700, color: AppColors.text),
        headlineMedium: TextStyle(
            fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.text),
        headlineSmall: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.text),
        titleLarge: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.text),
        titleMedium: TextStyle(
            fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.text),
        titleSmall: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text),
        bodyLarge: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.text),
        bodyMedium: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.text),
        bodySmall: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.textSecondary),
        labelLarge: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.text),
        labelSmall: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w500,
            color: AppColors.textSecondary, letterSpacing: 0.3),
      ),
    );
    return base;
  }
}
