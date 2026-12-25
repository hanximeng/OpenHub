import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// 按 simpleWhite 规范构建 ThemeData（浅色 / 深色共用一套令牌）。
class AppTheme {
  const AppTheme._();

  static ThemeData build({
    required Brightness brightness,
    Color accent = AppTokens.accentSeed,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final AppTokens tokens =
        isDark ? AppTokens.dark(accent) : AppTokens.light(accent);

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
      surface: tokens.background,
    ).copyWith(
      primary: accent,
      onPrimary: tokens.onAccent,
      surface: tokens.background,
      onSurface: tokens.textPrimary,
      outlineVariant: tokens.cardBorder,
      error: tokens.danger,
    );

    final TextTheme text = _textTheme(tokens);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.background,
      canvasColor: tokens.background,
      dividerColor: tokens.cardBorder,
      splashFactory: InkSparkle.splashFactory,
      textTheme: text,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        backgroundColor: tokens.background,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.1,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: tokens.cardFill,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(
            color: tokens.cardBorder,
            width: tokens.borderWidth,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.cardBorder,
        thickness: tokens.borderWidth,
        space: tokens.borderWidth,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: tokens.textSecondary,
        textColor: tokens.textPrimary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 14,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.fieldFill,
        isDense: true,
        hintStyle: TextStyle(color: tokens.textSecondary, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.fieldRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.fieldRadius),
          borderSide: BorderSide(
            color: tokens.fieldBorder,
            width: tokens.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.fieldRadius),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.chipFill,
        side: BorderSide(color: tokens.chipBorder, width: tokens.borderWidth),
        labelStyle: TextStyle(
          fontSize: 12,
          color: tokens.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.cardFill,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: tokens.textPrimary,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.cardFill,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.fieldRadius),
          side: BorderSide(color: tokens.cardBorder, width: tokens.borderWidth),
        ),
        textStyle: TextStyle(fontSize: 14, color: tokens.textPrimary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.sheetFill,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2A2A2A),
        contentTextStyle: const TextStyle(fontSize: 14, color: Colors.white),
        actionTextColor: accent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.fieldRadius),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: tokens.cardFill,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final bool on = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 14,
            fontWeight: on ? FontWeight.w600 : FontWeight.w400,
            color: on ? tokens.accent : tokens.textPrimary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final bool on = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: on ? tokens.accent : tokens.textSecondary,
          );
        }),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppTokens.navHeight,
        elevation: 0,
        backgroundColor: tokens.cardFill,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final bool on = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: on ? FontWeight.w600 : FontWeight.w400,
            color: on ? tokens.accent : tokens.navUnselected,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final bool on = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: on ? tokens.accent : tokens.navUnselected,
          );
        }),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.accent,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: tokens.accentSoft,
        circularTrackColor: tokens.accentSoft,
      ),
    );
  }

  static TextTheme _textTheme(AppTokens tokens) {
    return TextTheme(
      headlineMedium: TextStyle(
        fontSize: 26,
        height: 1.2,
        fontWeight: FontWeight.w800,
        color: tokens.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: tokens.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: tokens.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: tokens.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        height: 1.5,
        color: tokens.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.55,
        color: tokens.textPrimary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.5,
        color: tokens.textSecondary,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: tokens.textPrimary,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w500,
        color: tokens.textSecondary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        height: 1.4,
        fontWeight: FontWeight.w500,
        color: tokens.textTertiary,
        letterSpacing: 0.2,
      ),
    );
  }
}
