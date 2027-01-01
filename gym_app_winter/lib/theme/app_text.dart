import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';

/// The text styles of the design: these sizes and no others. They carry no
/// colour, so they take the theme's normal text colour.
class AppText {
  AppText._();

  static const fontFamily = 'DM Sans';

  /// As designed at 390 points wide and up, smaller on narrower phones. Sizes
  /// do not grow on large phones: those show more, like Apple's own apps.
  static double scaled(double size) => size * (ResponsiveHelper.screenWidth / 390).clamp(0.82, 1.0);

  static TextStyle _style(double size, double line, FontWeight weight, {double spacing = 0}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: scaled(size),
        height: line / size,
        fontWeight: weight,
        letterSpacing: spacing,
        leadingDistribution: TextLeadingDistribution.even,
      );

  static TextStyle get number => _style(40, 40, FontWeight.w700, spacing: -1);
  static TextStyle get largeNumber => _style(56, 56, FontWeight.w700, spacing: -2);
  static TextStyle get pageTitle => _style(34, 40, FontWeight.w700, spacing: -0.5);
  static TextStyle get section => _style(20, 26, FontWeight.w700);
  static TextStyle get row => _style(17, 22, FontWeight.w600);
  static TextStyle get button => _style(17, 22, FontWeight.w700);
  static TextStyle get link => _style(15, 20, FontWeight.w600);
  static TextStyle get secondary => _style(14, 20, FontWeight.w400);
  static TextStyle get label => _style(12, 16, FontWeight.w500);
}

/// Distances and corners of the design (`../design/DESIGN.md`).
class AppSize {
  AppSize._();

  /// Page margin, and the space inside a card.
  static const double margin = 16;
  static const double section = 24;
  static const double cardRadius = 24;
  static const double fieldRadius = 12;
  static const double sheetRadius = 32;
  static const double touch = 44;
  static const double row = 68;
  static const double mainButton = 56;
}
