import 'package:flutter/foundation.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's bodyweight (kg), shared live. Tabs stay mounted in an
/// IndexedStack, so screens that read the pref once in initState would keep
/// a stale value after it's changed in Profile; listen to [kg] instead.
///
/// This is the *current* weight, for new workouts. Past volume uses the
/// weight stored on each workout (`Workouts.bodyweightKg`).
class Bodyweight {
  Bodyweight._();

  static const prefsKey = 'userBodyweightKg';
  static final ValueNotifier<double?> kg = ValueNotifier<double?>(null);

  static void loadFrom(SharedPreferences prefs) => kg.value = prefs.getDouble(prefsKey);

  /// Saves (or clears, with null) and notifies listeners. Applies to new
  /// workouts only: any past workout still without a weight is first given the
  /// old one, or [value] if this is the first weight ever entered.
  static Future<void> set(double? value) async {
    final forPast = kg.value ?? value;
    if (forPast != null) await DatabaseService().db.fillMissingBodyweight(forPast);
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(prefsKey);
    } else {
      await prefs.setDouble(prefsKey, value);
    }
    kg.value = value;
  }
}
