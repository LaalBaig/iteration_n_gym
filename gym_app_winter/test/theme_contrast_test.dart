import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/theme/app_palette.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  for (final (name, p) in [('dark', AppPalette.dark), ('light', AppPalette.light)]) {
    test('text colours are readable on every layer ($name)', () {
      final layers = {'page': p.page, 'card': p.card};
      final pairs = {
        for (final MapEntry(key: layer, value: color) in layers.entries) ...{
          'text on $layer': (p.text, color),
          'secondary on $layer': (p.secondary, color),
          'purple on $layer': (p.purple, color),
          'gold on $layer': (p.gold, color),
          'red on $layer': (p.red, color),
        },
        'text on raised': (p.text, p.raised),
        'secondary on raised': (p.secondary, p.raised),
        'purple on raised': (p.purple, p.raised),
        'red on raised': (p.red, p.raised),
        'main button': (p.onMain, p.main),
        'on purple': (p.onPurple, p.purple),
      };
      for (final MapEntry(:key, value: (a, b)) in pairs.entries) {
        expect(contrast(a, b), greaterThanOrEqualTo(4.5), reason: key);
      }
    });
  }
}
