import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark, or like the phone.
class Appearance {
  Appearance._();

  static const prefsKey = 'isDarkTheme';
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);

  static void loadFrom(SharedPreferences prefs) => mode.value = switch (prefs.getBool(prefsKey)) {
        null => ThemeMode.system,
        true => ThemeMode.dark,
        false => ThemeMode.light,
      };

  static Future<void> set(ThemeMode value) async {
    mode.value = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == ThemeMode.system) {
      await prefs.remove(prefsKey);
    } else {
      await prefs.setBool(prefsKey, value == ThemeMode.dark);
    }
  }
}
