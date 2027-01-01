import 'package:flutter/material.dart';

/// The colours of the design (`../design/DESIGN.md`, "Values").
///
/// Purple means progress and text links, gold only records, red only delete
/// and discard. [main] is the one solid button of a screen.
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.page,
    required this.card,
    required this.raised,
    required this.line,
    required this.text,
    required this.secondary,
    required this.purple,
    required this.onPurple,
    required this.main,
    required this.onMain,
    required this.gold,
    required this.red,
    required this.heat,
  });

  final Color page;
  final Color card;
  final Color raised;
  final Color line;
  final Color text;
  final Color secondary;
  final Color purple;
  final Color onPurple;
  final Color main;
  final Color onMain;
  final Color gold;
  final Color red;

  /// Heatmap steps: nothing, then weak to strong.
  final List<Color> heat;

  /// Quiet fields and blocks inside a card.
  Color get field => heat[0];

  static const dark = AppPalette(
    page: Color(0xFF000000),
    card: Color(0xFF242429),
    raised: Color(0xFF3A3A42),
    line: Color(0xFF4A4A54),
    text: Color(0xFFFFFFFF),
    secondary: Color(0xFFB9B9C3),
    purple: Color(0xFFA99CFF),
    onPurple: Color(0xFF0E0A2A),
    main: Color(0xFFFFFFFF),
    onMain: Color(0xFF0B0B0D),
    gold: Color(0xFFE6C47C),
    red: Color(0xFFFF8A80),
    heat: [Color(0xFF303037), Color(0xFF4B4390), Color(0xFF7A6DCB), Color(0xFFA99CFF)],
  );

  static const light = AppPalette(
    page: Color(0xFFF2F2F6),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFE7E7EE),
    line: Color(0xFFD9D9E1),
    text: Color(0xFF111114),
    secondary: Color(0xFF5A5A64),
    purple: Color(0xFF4C3BC9),
    onPurple: Color(0xFFFFFFFF),
    main: Color(0xFF111114),
    onMain: Color(0xFFFFFFFF),
    gold: Color(0xFF7A5B10),
    red: Color(0xFFB81F1F),
    heat: [Color(0xFFEDEDF3), Color(0xFFBDB4F0), Color(0xFF8072DC), Color(0xFF4C3BC9)],
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      page: mix(page, other.page),
      card: mix(card, other.card),
      raised: mix(raised, other.raised),
      line: mix(line, other.line),
      text: mix(text, other.text),
      secondary: mix(secondary, other.secondary),
      purple: mix(purple, other.purple),
      onPurple: mix(onPurple, other.onPurple),
      main: mix(main, other.main),
      onMain: mix(onMain, other.onMain),
      gold: mix(gold, other.gold),
      red: mix(red, other.red),
      heat: [for (var i = 0; i < heat.length; i++) mix(heat[i], other.heat[i])],
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// Falls back by brightness, so widget tests can use a plain `ThemeData`.
  AppPalette get palette {
    final theme = Theme.of(this);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark ? AppPalette.dark : AppPalette.light);
  }
}
