import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';

/// Old names, for screens not redesigned yet. New code uses `context.palette`.
extension AppColorExtension on BuildContext {
  AppColors get colors => AppColors(this);
}

class AppColors {
  final BuildContext context;
  AppColors(this.context);

  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;

  // Brand Colors
  Color get brandPrimary => const Color.fromARGB(255, 0, 0, 0); // Black / Dark Gray primary accent
  Color get brandAccent => const Color(0xFF424242); // Dark Gray secondary accent
  
  // Professional Neutrals
  Color get parchment => const Color(0xFFFFFFFF); // Main Background (reverted to plain white)
  Color get ivory => const Color(0xFFF5F5F5);     // Card Background (light grey)
  Color get nearBlack => const Color(0xFF111111); // Main Text
  Color get oliveGray => context.palette.secondary;
  Color get stoneGray => context.palette.secondary;
  Color get borderCream => const Color.fromARGB(255, 232, 232, 232); // Standard Border (light grey)
  Color get warmSand => const Color(0xFFEEEEEE);   // Secondary Surfaces (light grey)

  // Mappings to existing names to minimize breakage
  Color get primaryBlue => brandPrimary;
  Color get backgroundGrey => context.palette.page;
  Color get surfaceWhite => context.palette.card;
  Color get textBlack => isDarkMode ? const Color(0xFFFFFFFF) : nearBlack;
  Color get textWhite => isDarkMode ? const Color(0xFF111111) : ivory;
  Color get emptyText => oliveGray;
}
