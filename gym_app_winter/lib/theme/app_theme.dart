import 'package:flutter/material.dart';
import 'package:gym_app_winter/palette/color_scheme.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';

class AppTheme {
  AppTheme._();

  /// Screens not redesigned yet read `colorScheme`, so it holds the same
  /// colours as the palette under Material's names.
  static ThemeData of(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final p = isDark ? AppPalette.dark : AppPalette.light;
    final base = ThemeData(useMaterial3: true, brightness: brightness, fontFamily: AppText.fontFamily);
    final purpleTint = isDark ? const Color(0xFF3C3489) : const Color(0xFFEEEDFE);
    final onPurpleTint = isDark ? Colors.white : const Color(0xFF3C3489);

    return base.copyWith(
      scaffoldBackgroundColor: p.page,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.purple,
        onPrimary: p.onPurple,
        primaryContainer: purpleTint,
        onPrimaryContainer: onPurpleTint,
        secondary: p.purple,
        onSecondary: p.onPurple,
        surface: p.card,
        onSurface: p.text,
        surfaceContainerHighest: p.raised,
        onSurfaceVariant: p.secondary,
        outline: p.line,
        outlineVariant: p.raised,
        error: p.red,
        onError: isDark ? p.onMain : Colors.white,
      ),
      textTheme: _textTheme(base.textTheme).apply(bodyColor: p.text, displayColor: p.text),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      extensions: [
        p,
        RestTimerTheme(
          buttonActiveBg: const Color(0xFF3C3489),
          buttonInactiveBg: p.purple,
          buttonActiveTextColor: Colors.white,
          buttonInactiveTextColor: p.onPurple,
          popupBg: p.card,
          popupTextColor: p.text,
          trackColor: isDark ? p.raised : purpleTint,
          arcColor: p.purple,
          adjustBtnBg: isDark ? p.raised : purpleTint,
          adjustBtnTextColor: isDark ? p.purple : onPurpleTint,
        ),
      ],
    );
  }

  static TextTheme _textTheme(TextTheme base) => base.copyWith(
        displayLarge: base.displayLarge?.copyWith(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        headlineMedium: base.headlineMedium?.copyWith(fontSize: 22, fontWeight: FontWeight.w600),
        bodyLarge: base.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
        bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
        labelSmall: base.labelSmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.4),
      );
}
