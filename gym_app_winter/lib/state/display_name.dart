import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's name, shared live (see `Bodyweight` for why). Null or empty
/// means none was given.
class DisplayName {
  DisplayName._();

  static const prefsKey = 'userName';
  static final ValueNotifier<String?> value = ValueNotifier<String?>(null);

  static void loadFrom(SharedPreferences prefs) => value.value = prefs.getString(prefsKey);

  static Future<void> set(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, name);
    value.value = name;
  }
}
