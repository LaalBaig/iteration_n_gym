/// Training days in a week that keep the streak, until the user sets a goal.
const defaultWeeklyGoal = 3;

DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

/// The Monday of [t]'s week, [weeks] later (or earlier, when negative).
DateTime weekStart(DateTime t, [int weeks = 0]) =>
    DateTime(t.year, t.month, t.day - (t.weekday - 1) + 7 * weeks);

/// Different days of [week] (any time in it) in [days].
int daysTrainedIn(Iterable<DateTime> days, DateTime week) {
  final start = weekStart(week);
  return {for (final d in days) if (weekStart(d) == start) dayOf(d)}.length;
}

/// The goal of each week. [byWeek] has the Mondays on which a new goal began;
/// before the first one it was [defaultWeeklyGoal].
class WeeklyGoals {
  const WeeklyGoals([this.byWeek = const {}]);

  final Map<DateTime, int> byWeek;

  /// The goal in the week of [t].
  int of(DateTime t) {
    final week = weekStart(t);
    DateTime? latest;
    for (final start in byWeek.keys) {
      if (!start.isAfter(week) && (latest == null || start.isAfter(latest))) latest = start;
    }
    return latest == null ? defaultWeeklyGoal : byWeek[latest]!;
  }

  /// With [days] as the goal from the week of [t] on. Earlier weeks keep theirs.
  WeeklyGoals from(DateTime t, int days) => WeeklyGoals({...byWeek, weekStart(t): days});
}

/// Weeks in a row in which the weekly goal was reached. Rest days don't break
/// it, and neither does the current week until it is over.
int weekStreak(Iterable<DateTime> days, DateTime now, {WeeklyGoals goals = const WeeklyGoals()}) {
  final perWeek = <DateTime, int>{};
  for (final d in {for (final d in days) dayOf(d)}) {
    perWeek.update(weekStart(d), (n) => n + 1, ifAbsent: () => 1);
  }
  bool reached(int weeksAgo) {
    final week = weekStart(now, -weeksAgo);
    return (perWeek[week] ?? 0) >= goals.of(week);
  }
  var ago = reached(0) ? 0 : 1;
  final first = ago;
  while (reached(ago)) {
    ago++;
  }
  return ago - first;
}
