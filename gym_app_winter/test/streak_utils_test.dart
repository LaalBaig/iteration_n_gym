import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';

void main() {
  final now = DateTime(2026, 11, 4, 18); // a Wednesday; its week starts on 2 Nov

  /// [count] training days from the Monday [weeksAgo] weeks before [now].
  List<DateTime> week(int weeksAgo, int count) =>
      [for (var i = 0; i < count; i++) weekStart(now, -weeksAgo).add(Duration(days: i, hours: 7))];

  test('counts weeks in a row that reached the goal', () {
    expect(weekStreak([], now), 0);
    expect(weekStreak([...week(1, 3), ...week(2, 4), ...week(3, 2), ...week(4, 3)], now), 2);
  });

  test('the current week adds to the streak, but cannot break it yet', () {
    expect(weekStreak([...week(1, 3), ...week(0, 1)], now), 1);
    expect(weekStreak([...week(1, 3), ...week(0, 3)], now), 2);
    expect(weekStreak(week(0, 3), now), 1);
    expect(weekStreak(week(2, 3), now), 0, reason: 'last week was missed');
  });

  test('two workouts on one day are one training day', () {
    final days = [...week(1, 2), ...week(1, 2).map((d) => d.add(const Duration(hours: 9)))];
    expect(weekStreak(days, now), 0);
    expect(daysTrainedIn(days, weekStart(now, -1)), 2);
  });

  test('a new goal counts from its own week on', () {
    final days = [...week(3, 3), ...week(2, 3), ...week(1, 4), ...week(0, 1)];
    final raised = const WeeklyGoals().from(now, 5);
    expect(raised.of(week(1, 1).single), 3);
    expect(raised.of(now), 5);
    expect(weekStreak(days, now, goals: raised), 3, reason: 'a higher goal breaks nothing');
    final lowered = raised.from(now.add(const Duration(days: 2)), 1); // the same week: replaces it
    expect(lowered.byWeek, hasLength(1));
    expect(weekStreak(days, now, goals: lowered), 4);
    // Later weeks keep the last one.
    final earlier = const WeeklyGoals().from(week(2, 1).single, 4);
    expect(weekStreak(days, now, goals: earlier), 1);
  });

  test('weeks stay whole over a change of the clocks and the year', () {
    for (final at in [DateTime(2026, 3, 31), DateTime(2026, 10, 27), DateTime(2027, 1, 1)]) {
      final days = [for (var w = 0; w < 9; w++) for (var d = 0; d < 3; d++) DateTime(at.year, at.month, at.day - (at.weekday - 1) - 7 * w + d)];
      expect(weekStreak(days, at), 9, reason: '$at');
    }
  });
}
