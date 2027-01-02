import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/training_heatmap.dart';

/// The Workout tab's way into the history: 9 weeks of training beside the
/// best true thing about them. Zeros are never shown.
class HomeHistoryTile extends StatelessWidget {
  const HomeHistoryTile({
    super.key,
    required this.setsByDay,
    required this.workoutCount,
    required this.recordsThisMonth,
    this.goals = const WeeklyGoals(),
    this.isLoading = false,
    required this.now,
    required this.onTap,
  });

  final Map<DateTime, int> setsByDay;
  final int workoutCount;
  final int recordsThisMonth;
  final WeeklyGoals goals;

  /// Not known yet: only the squares, or the text for new users would flash by.
  final bool isLoading;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final heatmap = TrainingHeatmap(setsByDay: setsByDay, now: now);
    final p = context.palette;
    if (isLoading) return AppCard(child: Row(children: [heatmap]));
    if (setsByDay.isEmpty) {
      return AppCard(
        child: Row(
          children: [
            heatmap,
            const SizedBox(width: 20),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Your training days show here. ',
                  style: AppText.link,
                  children: [
                    TextSpan(
                      text: 'Finish a workout to fill today\'s square.',
                      style: TextStyle(fontWeight: FontWeight.w400, color: p.secondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final streak = weekStreak(setsByDay.keys, now, goals: goals);
    final thisWeek = daysTrainedIn(setsByDay.keys, now);
    final (number, label) = streak > 0
        ? (streak, 'week streak')
        : thisWeek > 0
            ? (thisWeek, thisWeek == 1 ? 'day this week' : 'days this week')
            : (workoutCount, workoutCount == 1 ? 'workout' : 'workouts');
    final records = recordsThisMonth == 1 ? '1 record this month' : '$recordsThisMonth records this month';

    return BouncingButton(
      onTap: onTap,
      semanticLabel: 'View history. $number $label${recordsThisMonth > 0 ? ', $records' : ''}.',
      child: AppCard(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: Alignment.topCenter, child: heatmap),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The digit's top, not its text box, lines up with the squares.
                    Transform.translate(
                      offset: const Offset(0, -6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: '$number',
                              style: AppText.number,
                              children: [TextSpan(text: ' $label', style: AppText.row)],
                            ),
                          ),
                          if (recordsThisMonth > 0) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.star_rounded, size: 16, color: p.gold),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    records,
                                    style: AppText.secondary.copyWith(fontWeight: FontWeight.w600, color: p.gold),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Flexible(child: Text('View history', style: AppText.link.copyWith(color: p.purple))),
                        Icon(Icons.chevron_right_rounded, size: 20, color: p.purple),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
