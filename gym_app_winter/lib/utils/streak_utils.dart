/// Training days in a week that keep the streak, until the user can set one.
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

/// Weeks in a row in which the weekly goal was reached. Rest days don't break
/// it, and neither does the current week until it is over.
int weekStreak(Iterable<DateTime> days, DateTime now, {int goal = defaultWeeklyGoal}) {
  final perWeek = <DateTime, int>{};
  for (final d in {for (final d in days) dayOf(d)}) {
    perWeek.update(weekStart(d), (n) => n + 1, ifAbsent: () => 1);
  }
  bool reached(int weeksAgo) => (perWeek[weekStart(now, -weeksAgo)] ?? 0) >= goal;
  var ago = reached(0) ? 0 : 1;
  final first = ago;
  while (reached(ago)) {
    ago++;
  }
  return ago - first;
}
