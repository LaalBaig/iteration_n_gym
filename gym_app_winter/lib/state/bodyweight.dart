import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's bodyweight (kg), shared live. Tabs stay mounted in an
/// IndexedStack, so screens that read the pref once in initState would keep
/// a stale value after it's changed in Profile; listen to [kg] instead.
class Bodyweight {
  Bodyweight._();

  static const prefsKey = 'userBodyweightKg';
  static final ValueNotifier<double?> kg = ValueNotifier<double?>(null);

  static void loadFrom(SharedPreferences prefs) => kg.value = prefs.getDouble(prefsKey);

  /// Saves (or clears, with null) and notifies listeners.
  static Future<void> set(double? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(prefsKey);
    } else {
      await prefs.setDouble(prefsKey, value);
    }
    kg.value = value;
  }
}
