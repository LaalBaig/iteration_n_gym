import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The weekly goal, shared live (see `Bodyweight` for why), with the weeks in
/// which it changed: a streak keeps the goals it was made with.
class WeeklyGoal {
  WeeklyGoal._();

  static const prefsKey = 'weeklyGoals';
  static final ValueNotifier<WeeklyGoals> goals = ValueNotifier(const WeeklyGoals());

  static void loadFrom(SharedPreferences prefs) {
    try {
      final saved = jsonDecode(prefs.getString(prefsKey) ?? '{}') as Map<String, dynamic>;
      goals.value = WeeklyGoals({
        for (final MapEntry(:key, :value) in saved.entries) DateTime.parse(key): (value as int).clamp(1, 7),
      });
    } catch (e) {
      debugPrint('Reading the weekly goal failed: $e');
      goals.value = const WeeklyGoals();
    }
  }

  /// [days] is the goal from the week of [now] on.
  static Future<void> set(int days, DateTime now) async {
    final changed = goals.value.from(now, days);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      prefsKey,
      jsonEncode({for (final MapEntry(:key, :value) in changed.byWeek.entries) _day(key): value}),
    );
    goals.value = changed;
  }

  static String _day(DateTime t) => t.toIso8601String().substring(0, 10);
}
